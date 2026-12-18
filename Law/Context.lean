import Law.Book
import Law.Instantiate

/-! A contextual book describes one case. Carry its key through each
    local call, including calls inside assumptions, aggregates and guards.
    A separately declared relation stays shared across cases. -/
namespace Law

/-- Elaboration happens before assembly, so a supplied definition receives
    the same context as the input it replaces. Evidence is always supplied
    with explicit keys in the outer record. A contract can also refer to
    ports of its own instance without redeclaring their signatures. -/
def Book.inContext (b : Book) (key : Binding) (shared : List String := [])
    (ports : List String := []) : Except String Book := do
  unless shared.Nodup do throw "repeated shared input"
  for name in shared do
    unless b.inputs.any (·.name == name) do throw s!"unknown shared input {name}"
  if key.isEmpty then return b
  unless b.evidence.isEmpty do throw "move evidence to a record with explicit context arguments"
  unless (key.map Prod.fst).Nodup do throw "duplicate context role"
  let names := (b.inputs.map Input.name).filter (!shared.contains ·) ++ b.relations.map Relation.name ++ ports
  let args := key.map fun (x,_) => Term.role x
  let extend := fun (a : Call) =>
    if names.contains a.name then {a with args := args ++ a.args} else a
  let inputs ← b.inputs.mapM fun i => do
    if shared.contains i.name then return i
    let entry := {i with roles := key ++ i.roles}
    entry.checkRoles
    return entry
  let relations ← b.relations.mapM fun r => do
    let roles := key ++ r.roles
    unless (roles.map Prod.fst).Nodup do throw s!"duplicate role in {r.name} after adding context"
    let clauses := r.clauses.map fun c => {c with body := c.body.mapCalls extend}
    return {r with roles,clauses,coverage := r.coverage.map extend}
  let assumptions := b.assumptions.map fun p =>
    key.foldr (fun (x,s) q => Formula.quantify true x s q) (p.mapCalls extend)
  return {b with inputs,relations,assumptions}

end Law
