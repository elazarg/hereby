import Law.Archive
open Law.Testimony
def main (args : List String) : IO Unit := do
  let [rules,record,ledger,x,y] := args |
    throw (IO.userError "history-law RULES RECORD ARCHIVE EFFECTIVE_DAY KNOWN_BY")
  let some d := x.toNat? | throw (IO.userError "expected effective day")
  let some k := y.toNat? | throw (IO.userError "expected registration cutoff")
  match Law.Archive.prepare (← IO.FS.readFile rules) (← IO.FS.readFile record) (← IO.FS.readFile ledger) with
  | .error msg => throw (IO.userError msg)
  | .ok study =>
    IO.println s!"Day {d} as known by day {k}"
    match study.atTime d k with
    | .error msg => throw (IO.userError msg)
    | .ok r => for line in describe r do IO.println line
