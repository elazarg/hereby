import Law.Statements
open Law.Testimony
def main (args : List String) : IO Unit := do
  let [rules,record,ledger,x,y] := args |
    throw (IO.userError "evidence RULES RECORD STATEMENTS EFFECTIVE_DAY KNOWN_BY")
  let some d := x.toNat? | throw (IO.userError "expected effective day")
  let some k := y.toNat? | throw (IO.userError "expected registration cutoff")
  match prepare (← IO.FS.readFile rules) (← IO.FS.readFile record) (← IO.FS.readFile ledger) with
  | .error msg => throw (IO.userError msg)
  | .ok study =>
    IO.println s!"Day {d} as known by day {k}"
    for line in describe (study.atTime d k) do IO.println line
