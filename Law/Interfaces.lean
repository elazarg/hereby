import Law.Clauses

namespace Law.Book
open Law.Rel Law.Draft

structure Fact where
  sig : Atom
  varies : Bool
  single : Option String := none
  deriving Repr, DecidableEq

def Fact.text (f : Fact) :=
  (if f.varies then "  varying " else "  fixed ") ++ signatureText f.sig ++
    (f.single.map (fun x => " with one " ++ quote x)).getD ""

def fact (s : String) : Except String Fact := do
  let varies := s.startsWith "  varying "
  let raw := (s.dropPrefix (if varies then "  varying " else "  fixed ")).toString
  let (key,one) ← match split raw " with one " with
    | [x] => pure (x,none)
    | [x,y] => pure (x,some (← name y))
    | _ => throw "expected one role for a single-valued finding"
  return ⟨← needSome ("invalid finding " ++ s) (signature? key),varies,one⟩

/-- An article form for an undated action on the shared topic.
    The lexical key stays the same when the surface verb changes tense. -/
structure ActionForm where
  status : Status
  verb : String
  actor : String
  target : Option String
  phrase : String
  preposition : String
  language : String := "en"
  elide : String := ""
  deriving Repr, DecidableEq

def ActionForm.action (f : ActionForm) (topic : String) : Action :=
  ⟨f.status,f.actor,f.verb,f.target,topic,none⟩

def ActionForm.sentence (f : ActionForm) :=
  f.actor ++ " " ++ f.phrase ++ (f.target.map fun t =>
    " " ++ f.preposition ++ (t.dropPrefix f.elide).toString).getD ""

/-- A shared vocabulary. It declares the evidence a provider must supply. -/
structure Interface where
  key : String
  roles : Env
  exports : List Fact
  /-- Optional per-reading definitions in ordinary clause syntax. -/
  rules : String := ""
  computed : List Atom := []
  forms : List ActionForm := []
  /-- Pairs of derived relations and the positive guards licensing negation. -/
  coverage : List (String × String) := []
  deriving DecidableEq

/-- A named individual is a derived unary relation over a typed domain.
    The literal remains data under role renaming. No evidence can redefine it. -/
def Interface.identity (key role domain predicate value : String) : Interface where
  key := key
  roles := [(role,domain)]
  exports := []
  rules := "  " ++ quote predicate ++ " for " ++ quote role ++ "\n    under " ++
    quote key ++ " if " ++ quote role ++ " has value " ++ quote value

structure Dependency where
  request : Call
  findings : List Fact
  definitions : Block
  provided : List Atom
  computed : List Atom
  forms : List ActionForm := []
  coverage : List (String × String) := []
  deriving Repr, DecidableEq

def Dependency.text (d : Dependency) :=
  "  import " ++ d.request.text ++
  (if d.provided.isEmpty then "" else " providing " ++ namesText (d.provided.map Atom.name))

private def rebindCall (f : String → String) (c : Call) : Call :=
  let action := c.action.map fun a =>
    {a with actor := f a.actor, target := a.target.map f, matter := f a.matter, time := a.time.map f}
  {c with action, alreadyBy := c.alreadyBy.map f, changes := c.changes.map fun (x,y) => (f x,f y)}

/-- Rename only role positions. Labels, literals and relation names are data. -/
private def rebind (f : String → String) : Condition → Condition
  | .test b c => .test b (rebindCall f c)
  | .exactly n k c => .exactly n (f k) (rebindCall f c)
  | .compare (.literal x v) => .compare (.literal (f x) v)
  | .compare (.same b x y) => .compare (.same b (f x) (f y))
  | .compare (.bound b x n d) => .compare (.bound b (f x) n d)
  | .compare (.less x y) => .compare (.less (f x) (f y))
  | .compare (.before b x y) => .compare (.before b (f x) (f y))
  | .compare (.within n x y) => .compare (.within n (f x) (f y))
  | .compare (.ask b a) => .compare (.ask b {a with args := a.args.map f})
  | .compare (.exactly n k a) => .compare (.exactly n (f k) {a with args := a.args.map f})

private def instantiate (i : Interface) (f : String → String) : Except String Block := do
  if i.rules.isEmpty then return []
  let ds ← parseBlock ((← unflow i.rules).splitOn "\n")
  -- Validate in isolation so an accidental reference cannot capture a client finding.
  let p ← lower i.roles (i.exports.map Fact.sig) (ds.flatMap Definition.expand)
  discard <| Layers.check .sorts p (allowSteps := true)
  let rename := fun (c : Clause) =>
    {c with witnesses := c.witnesses.map f, tests := c.tests.map (rebind f)}
  return ds.map fun d =>
    { head := {d.head with args := d.head.args.map f}
      clauses := d.clauses.map rename
      gate := d.gate.map (rebindCall f)
      performance := d.performance.map fun p => {p with routes := p.routes.map rename} }

def dependency (catalog : List Interface) (roles : Env) (line : String)
    (validate : Interface → Except String Unit := fun _ => pure ()) : Except String Dependency := do
  let (request,provided) ← match split (line.dropPrefix "  import ").toString " providing " with
    | [x] => pure (x,[])
    | [x,ns] => pure (x,← needSome "expected provided names" (names? ns))
    | _ => throw "expected one list of provided definitions"
  let .test true c ← condition request
    | throw "expected an interface name and role bindings"
  unless c.scope.isNone && c.action.isNone do throw "an import cannot select readings"
  let [i] := catalog.filter (·.key == c.relation)
    | throw ("unknown or ambiguous interface " ++ c.relation)
  validate i
  let mapped ← c.bind ⟨i.key,i.roles.map Prod.fst⟩
  unless unique mapped.args do throw "import aliases distinct roles"
  for (actual,(_,domain)) in mapped.args.zip i.roles do
    unless roles.lookup actual == some domain do
      throw s!"{i.key} requires {actual} from {domain}"
  let bindRole := fun x => (c.changes.lookup x).getD x
  let findings ← i.exports.mapM fun f => do
    unless f.sig.args.all (fun x => (i.roles.lookup x).isSome) do
      throw ("undeclared interface role in " ++ i.key)
    return {f with sig := {f.sig with args := f.sig.args.map bindRole},
                   single := f.single.map bindRole}
  unless unique provided do throw "duplicate provided definition"
  let supplied ← provided.mapM fun n => do
    let some input := findings.find? (·.sig.name == n) | throw ("unknown imported input " ++ n)
    unless (!i.rules.isEmpty || !i.computed.isEmpty) && input.varies && input.single.isNone do
      throw ("expected an unconstrained varying rule input " ++ n)
    return input.sig
  let forms ← i.forms.mapM fun form => do
    unless (form.actor :: form.target.toList).all (fun x => (i.roles.lookup x).isSome) do
      throw ("undeclared participant in " ++ i.key)
    return {form with actor := bindRole form.actor, target := form.target.map bindRole}
  return ⟨c,findings.filter (fun a => !provided.contains a.sig.name),← instantiate i bindRole,supplied,
    i.computed.map (fun a => {a with args := a.args.map bindRole}), forms, i.coverage⟩

end Law.Book
