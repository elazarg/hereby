import Law.Hebrew
import Lean.Data.Json
open Law.Book Lean


private def score (source : String) : Except String Json := do
  let doc ← Surface.read source
  let [row] := (← doc.run).reports | throw "expected one reading"
  let some hits := row.results | throw "unsettled"
  let tuples := fun name => hits.filterMap fun h =>
    if h.conclusion.name == name then some h.conclusion.args else none
  return Json.mkObj [("balances",toJson (tuples "closing units")),
    ("accepted",toJson (tuples "executed")),("rejected",toJson (tuples "overdrawn"))]

def main (args : List String) : IO Unit := do
  let rules ← IO.FS.readFile "examples/shares.ruleset"
  for path in args do
    let input ← IO.FS.readFile path
    let result := match score (rules ++ "\n" ++ input) with
      | .ok value => value
      | .error msg => Json.mkObj [("error",toJson msg)]
    IO.println result.compress
