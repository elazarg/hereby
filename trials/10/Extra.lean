import Law.Framework

open Law.Framework Law.Rel
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def read (s : String) := IO.FS.readFile ("trials/10/" ++ s)
def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

#print axioms Law.Framework.unanimous_iff

def main : IO Unit := do
  let src ← read "quay.rules"
  let input ← read "shared.fields"
  let spec := (← read "quay.window") ++ "\n" ++ (← read "roll.txt")
  let doc ← get (pack src input spec)
  let some d := doc.source.decision | throw (IO.userError "missing decision")
  let rs ← get (doc.run 9 9)
  let [yes,no] := rs | throw (IO.userError "expected two readings")
  let values := fun (row : Law.Register.Report) name =>
    ((row.results.getD []).filter (·.label == name)).map Hit.conclusion
  expect (d.answer rs == some "Hold" && d.answer [yes] == some "Refuse" && d.answer [no] == some "Pay") "roll"
  expect (rs.all (fun r => (values r "Lead").length == 2)) "lead"
  expect ((values yes "Silence").isEmpty && (values no "Silence").length == 2) "shared flash"
  expect ((values no "Earn").length == 2 && (values no "Earn").eraseDups == [d.target]) "duplicate stipend"
  let bad := src.replace "\"entry\" precedes \"flare\""
    "\"entry\" differs from \"flare\"\n  \"entry\" is no later than \"flare\""
  let mutDoc ← get (pack bad input spec)
  let wrong ← get (mutDoc.run 9 9)
  expect (wrong.all (fun r => (values r "Lead").isEmpty) && d.answer wrong == some "Refuse") "ties"
  IO.println "Two flares at 7. A single flash at 9 answers both. At 7 it answers neither."
  IO.println "Two witnesses support one stipend. Hold across readings. Breaking distinct ties yields Refuse."
