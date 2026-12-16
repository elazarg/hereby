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
  /-- Only these formal domains may be inferred from a client's role declarations. -/
  parameters : Names := []
  /-- Each determinant names columns of an input or defined relation. -/
  keys : List Atom := []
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
  qualifier : Option String := none
  keys : List Atom := []
  deriving Repr, DecidableEq

def Dependency.text (d : Dependency) :=
  "  import " ++ d.request.text ++
  (d.qualifier.map (fun n => " named " ++ quote n)).getD "" ++
  (if d.provided.isEmpty then "" else " providing " ++ namesText (d.provided.map Atom.name))

/-- An instance gives the public symbols and grounds a common name.
    Role substitution is a separate operation. Literals, domain names and
    evidence values never pass through either map. -/
def qualify (scope : Option String) (key : String) : String :=
  match scope with
  | none => key
  | some n => n ++ "." ++ key

/-- Metadata and evaluator callbacks may refer to an action by its encoded
    key without carrying a full signature. Preserve the status header. -/
def qualifyKey (scope : Option String) (key : String) : String :=
  if Action.reserved key then
    let header := (key.splitOn "] ").headD "" ++ "] "
    header ++ qualify scope (key.dropPrefix header).toString
  else qualify scope key

private structure Binding where
  role : String → String
  symbol : String → String
  domain : String → String

private def Binding.action (b : Binding) (a : Action) : Action :=
  {a with verb := b.symbol a.verb, actor := b.role a.actor, target := a.target.map b.role,
          matter := b.role a.matter, time := a.time.map b.role}

private def Binding.signature (b : Binding) (a : Atom) : Atom :=
  match Action.ofAtom? a with
  | some act => (b.action act).atom
  | none => ⟨b.symbol a.name,a.args.map b.role⟩

private def Binding.call (b : Binding) (c : Call) : Call :=
  let action := c.action.map b.action
  {c with action, relation := (action.map (·.atom.name)).getD (b.symbol c.relation),
          alreadyBy := c.alreadyBy.map b.role,
          changes := c.changes.map fun (x,y) => (b.role x,b.role y)}

private def Binding.test (b : Binding) : Condition → Condition
  | .test sign c => .test sign (b.call c)
  | .exactly n k c => .exactly n (b.role k) (b.call c)
  | .compare (.literal x v) => .compare (.literal (b.role x) v)
  | .compare (.same sign x y) => .compare (.same sign (b.role x) (b.role y))
  | .compare (.bound op x n d) => .compare (.bound op (b.role x) n (b.domain d))
  | .compare (.less x y) => .compare (.less (b.role x) (b.role y))
  | .compare (.before sign x y) => .compare (.before sign (b.role x) (b.role y))
  | .compare (.within n x y) => .compare (.within n (b.role x) (b.role y))
  | .compare (.ask sign a) => .compare (.ask sign (b.signature a))
  | .compare (.exactly n k a) => .compare (.exactly n (b.role k) (b.signature a))

private def instantiate (i : Interface) (b : Binding) : Except String Block := do
  if i.rules.isEmpty then return []
  let ds ← parseBlock ((← unflow i.rules).splitOn "\n")
  -- Validate in isolation so an accidental reference cannot capture a client finding.
  let p ← lower i.roles (i.exports.map Fact.sig) (ds.flatMap Definition.expand)
  discard <| Layers.check .sorts p (allowSteps := true)
  let rename := fun (c : Clause) =>
    {label := b.symbol c.label, witnesses := c.witnesses.map b.role, tests := c.tests.map b.test : Clause}
  return ds.map fun d =>
    { head := b.signature d.head
      clauses := d.clauses.map rename
      gate := d.gate.map b.call
      performance := d.performance.map fun p => ⟨b.symbol p.result,p.routes.map rename⟩ }

/-- Instantiate each parameter consistently. Do not let two distinct
    interface sorts collapse, including a parameter and a fixed sort. -/
private def inferDomains (i : Interface) (roles : Env) (args : Names) : Except String Env := do
  unless unique i.parameters && i.parameters.all (i.roles.map Prod.snd).contains do
    throw ("invalid domain parameters for " ++ i.key)
  let mut mapping : Env := []
  for (actual,(_,formal)) in args.zip i.roles do
    let some domain := roles.lookup actual | throw s!"{i.key} requires {actual} from {formal}"
    let expected := (mapping.lookup formal).getD formal
    if (!i.parameters.contains formal || (mapping.lookup formal).isSome) && domain != expected then
      throw s!"{i.key} requires {actual} from {expected}"
    if mapping.any (fun (k,v) => k != formal && v == domain) then
      throw s!"{i.key} aliases distinct domains at {domain}"
    mapping := (formal,domain) :: mapping
  return mapping

def dependency (catalog : List Interface) (roles : Env) (line : String)
    (validate : Interface → Except String Unit := fun _ => pure ()) : Except String Dependency := do
  let (request,provided) ← match split (line.dropPrefix "  import ").toString " providing " with
    | [x] => pure (x,[])
    | [x,ns] => pure (x,← needSome "expected provided names" (names? ns))
    | _ => throw "expected one list of provided definitions"
  let (request,scope) ← match split request " named " with
    | [x] => pure (x,none)
    | [x,y] => do
      let n ← name y
      if n.contains '.' || Action.reserved n then throw "invalid import qualifier"
      pure (x,some n)
    | _ => throw "expected one import qualifier"
  let .test true c ← condition request
    | throw "expected an interface name and role bindings"
  unless c.scope.isNone && c.action.isNone do throw "an import cannot select readings"
  let [i] := catalog.filter (·.key == c.relation)
    | throw ("unknown or ambiguous interface " ++ c.relation)
  validate i
  let mapped ← c.bind ⟨i.key,i.roles.map Prod.fst⟩
  unless unique mapped.args do throw "import aliases distinct roles"
  let domains ← inferDomains i roles mapped.args
  let bindRole := fun x => (c.changes.lookup x).getD x
  let b : Binding := ⟨bindRole, qualify scope, fun x => (domains.lookup x).getD x⟩
  let findings ← i.exports.mapM fun f => do
    unless f.sig.args.all (fun x => (i.roles.lookup x).isSome) do
      throw ("undeclared interface role in " ++ i.key)
    return {f with sig := b.signature f.sig,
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
    return {form with actor := bindRole form.actor, target := form.target.map bindRole,
                      verb := b.symbol form.verb, phrase := b.symbol form.phrase}
  let definitions ← instantiate i b
  let computed := i.computed.map b.signature
  let signatures := findings.map Fact.sig ++ computed ++ (definitions.flatMap Definition.expand).map Definition.head
  let keys ← i.keys.mapM fun k => do
    -- A misspelt role must not become valid by colliding with a client role.
    unless k.args.all (fun x => (i.roles.lookup x).isSome) do throw ("undeclared key role in " ++ i.key)
    let spec : Atom := ⟨qualifyKey scope k.name,k.args.map bindRole⟩
    discard <| Columns.Key.resolve signatures spec
    return spec
  return ⟨c,findings.filter (fun a => !provided.contains a.sig.name),definitions,supplied,
    computed, forms, i.coverage.map (fun (x,y) => (qualifyKey scope x,qualifyKey scope y)), scope, keys⟩

end Law.Book
