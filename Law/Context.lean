import Law.Book
import Law.Instantiate

/-! A contextual book describes one case. Carry its key through each
    local call, including calls inside assumptions, aggregates and guards.
    A separately declared relation stays shared across cases. -/
namespace Law

/-- A change of case normally changes every input. A change of question
    about one case normally changes only the listed assessments. Resolve
    both policies against local names, before qualification or binding. -/
inductive ContextInputs where
  | sharing (names : List String)
  | varying (names : List String)

def ContextInputs.suffix : ContextInputs → String
  | .sharing [] => ""
  | .sharing xs => " sharing " ++ String.intercalate " " xs
  | .varying xs => " varying " ++ String.intercalate " " xs

def ContextInputs.shared (policy : ContextInputs) (inputs : List Input) : Except String (List String) := do
  let (kind,selected) := match policy with
    | .sharing xs => ("shared",xs)
    | .varying xs => ("varying",xs)
  unless selected.Nodup do throw s!"repeated {kind} input"
  let names := inputs.map Input.name
  for x in selected do
    unless names.contains x do throw s!"unknown {kind} input {x}"
  match policy with
  | .sharing xs => return xs
  | .varying xs => return names.filter (!xs.contains ·)

/-- Elaboration happens before assembly, so a supplied definition receives
    the same context as the input it replaces. Evidence is always supplied
    with explicit keys in the outer record. A contract can also refer to
    keyed ports of its own instance without redeclaring their signatures. -/
def Book.inContext (b : Book) (key : Binding) (shared : List String := [])
    (ports : List String := []) : Except String Book := do
  discard <| (ContextInputs.sharing shared).shared b.inputs
  if key.isEmpty then return b
  unless b.evidence.isEmpty do throw "move evidence to a record with explicit context arguments"
  unless (key.map Prod.fst).Nodup do throw "duplicate context role"
  let names := (b.inputs.map Input.name).filter (!shared.contains ·) ++ b.relations.map Relation.name ++ ports
  let args := key.map fun (x,_) => Term.role x
  -- A key may supply new arguments, never bind a free occurrence in
  -- the original fragment. Local binders must also be fresh as usual.
  let fresh : Term → Except String Unit := fun t => do
    if let .role x := t then
      if (key.lookup x).isSome then throw s!"context would capture role {x}"
  let extend : Call → Except String Call := fun a =>
    pure (if names.contains a.name then {a with args := args ++ a.args} else a)
  let inputs ← b.inputs.mapM fun i => do
    if shared.contains i.name then return i
    let entry := {i with roles := key ++ i.roles}
    entry.checkRoles
    return entry
  let relations ← b.relations.mapM fun r => do
    let roles := key ++ r.roles
    unless (roles.map Prod.fst).Nodup do throw s!"duplicate role in {r.name} after adding context"
    let clauses ← r.clauses.mapM fun c => do
      let body ← (c.body.mapCallsM extend fresh).mapError fun e => s!"{r.name} under {c.label} — {e}"
      return {c with body}
    let coverage ← r.coverage.mapM fun a => do
      a.args.forM fresh
      extend a
    return {r with roles,clauses,coverage}
  let assumptions ← b.assumptions.mapM fun p => do
    return key.foldr (fun (x,s) q => Formula.quantify true x s q) (← p.mapCallsM extend fresh)
  return {b with inputs,relations,assumptions}

end Law
