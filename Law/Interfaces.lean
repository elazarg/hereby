import Law.Clauses

namespace Law.Book
open Law.Rel Law.Draft

structure Fact where
  sig : Atom
  varies : Bool
  single : Option String := none
  deriving Repr, DecidableEq

def Fact.text (f : Fact) :=
  (if f.varies then "  varying " else "  fixed ") ++ f.sig.text ++
    (f.single.map (fun x => " with one " ++ quote x)).getD ""

def fact (s : String) : Except String Fact := do
  let varies := s.startsWith "  varying "
  let raw := (s.dropPrefix (if varies then "  varying " else "  fixed ")).toString
  let (key,one) ← match split raw " with one " with
    | [x] => pure (x,none)
    | [x,y] => pure (x,some (← name y))
    | _ => throw "expected one role for a single-valued finding"
  return ⟨← needSome ("invalid finding " ++ s) (atom? key),varies,one⟩

/-- A shared vocabulary. It declares the evidence a provider must supply. -/
structure Interface where
  key : String
  roles : Env
  exports : List Fact

structure Dependency where
  request : Call
  findings : List Fact
  deriving Repr, DecidableEq

def dependency (catalog : List Interface) (roles : Env) (line : String) :
    Except String Dependency := do
  let .test true c ← condition (line.dropPrefix "  import ").toString
    | throw "expected an interface name and role bindings"
  unless c.scope.isNone do throw "an import cannot select readings"
  let [i] := catalog.filter (·.key == c.relation)
    | throw ("unknown or ambiguous interface " ++ c.relation)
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
  return ⟨c,findings⟩

end Law.Book
