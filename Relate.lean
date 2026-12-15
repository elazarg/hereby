import Law.Alternatives

open Law.Rel

private def get (v : Except String α) : IO α :=
  match v with
  | .ok x => pure x
  | .error s => throw (IO.userError s)

private def review (text record : String) (policy : Policy) (action : String) : IO Unit := do
  let d ← get (load text policy)
  let r ← get (readRecord record)
  let c := if action == "independent" then {r with limits := []} else r
  -- Check the original data even if the comparison would drop its restrictions.
  get (Record.check d.body r)
  if action == "trace" then
    for row in ← get (evaluate d c) do
      IO.println ("Record " ++ assignment row.answers)
      for h in row.hits do
        IO.println s!"  {h.label} — {h.conclusion.text}"
        IO.println ("    " ++ String.intercalate ", " (h.binding.map fun (k,v) => k ++ " = " ++ v))
  else IO.println (← get (describe d c))

def main (args : List String) : IO Unit := do
  let policy := if args.head? == some "--sorts" then Policy.sorts else Policy.roles
  let rest := if policy == .sorts then args.drop 1 else args
  match rest with
  | ["record",file,path] =>
    let d ← get (load (← IO.FS.readFile file) policy)
    let src ← IO.FS.readFile path
    let r ← get (readRecord src)
    get (r.check d.body)
    if r.text != (src.dropSuffix "\n").toString then IO.eprintln "Normalized record category order."
    IO.println r.text
  | ["lint",file] =>
    let d ← get (load (← IO.FS.readFile file) policy)
    for r in d.body.rules do
      IO.println r.scopeReport
  | ["check",file] => IO.println (← get (load (← IO.FS.readFile file) policy)).body.render
  | [action,file,record] =>
    unless ["review","independent","trace"].contains action do throw (IO.userError "unknown action")
    review (← IO.FS.readFile file) (← IO.FS.readFile record) policy action
  | _ => throw (IO.userError "relate [--sorts] check|lint RULES | record RULES RECORD | review|independent|trace RULES RECORD")
