import Law.Book

/-! A contextual book describes one case. Carry its key through each
    local call, including calls inside assumptions, aggregates and guards.
    A separately declared relation stays shared across cases. -/
namespace Law

mutual
private def Formula.mapCalls (f : Call → Call) : Formula → Formula
  | .call a => .call (f a)
  | .applies label a => .applies label (f a)
  | .across all sources p reports =>
    .across all (sources.map (·.map f)) (p.mapCalls f) (reports.map (Prod.map f f))
  | .equal x y => .equal x y
  | .neg p => .neg (p.mapCalls f)
  | .and p q => .and (p.mapCalls f) (q.mapCalls f)
  | .or p q => .or (p.mapCalls f) (q.mapCalls f)
  | .quantify all x s p => .quantify all x s (p.mapCalls f)
  | .compare op x y => .compare op (x.mapCalls f) (y.mapCalls f)

private def Quantity.mapCalls (f : Call → Call) : Quantity → Quantity
  | .scalar x => .scalar x
  | .size s => .size s
  | .measured n t => .measured n t
  | .sub x y => .sub (x.mapCalls f) (y.mapCalls f)
  | .count x s p => .count x s (p.mapCalls f)
  | .sumOver indices x u p => .sumOver indices x u (p.mapCalls f)
  | .mul x y => .mul (x.mapCalls f) (y.mapCalls f)
  | .add x y => .add (x.mapCalls f) (y.mapCalls f)
end

/-- Elaboration happens before assembly, so a supplied definition receives
    the same context as the input it replaces. Evidence is always supplied
    with explicit keys in the outer record. -/
def Book.inContext (b : Book) (key : Binding) (shared : List String := []) : Except String Book := do
  unless shared.Nodup do throw "repeated shared input"
  for name in shared do
    unless b.inputs.any (·.name == name) do throw s!"unknown shared input {name}"
  if key.isEmpty then return b
  unless b.evidence.isEmpty do throw "move evidence to a record with explicit context arguments"
  unless (key.map Prod.fst).Nodup do throw "duplicate context role"
  let names := (b.inputs.map Input.name).filter (!shared.contains ·) ++ b.relations.map Relation.name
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
