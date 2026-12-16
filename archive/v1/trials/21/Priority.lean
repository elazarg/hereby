import Law.BookRun
import Law.Library.Priority

open Law.Book

private def doc := r#"Roles
  "question" from "questions"
  "position" from "positions"
  "other position" from "positions"
  "rank" from "ranks"
  "higher rank" from "ranks"

Findings
  import "Priority — highest rank"

In each reading
  "selected" for "question", "position"
    under "keep all tied positions" for some "rank" if "prevailing candidate"

Evidence
Domain "questions" contains "A", "B"
Domain "positions" contains "x", "y"
Domain "ranks" contains "0", "2", "10"
Complete "candidate"

Reading "no eligible candidate"

Reading "default alone"
Yes "candidate" for "A", "x", "0"

Reading "default displaced"
Yes "candidate" for "A", "x", "0"
Yes "candidate" for "A", "y", "2"

Reading "tie above default"
Yes "candidate" for "A", "x", "0"
Yes "candidate" for "A", "x", "2"
Yes "candidate" for "A", "y", "2"

Reading "independent questions"
Yes "candidate" for "A", "x", "0"
Yes "candidate" for "B", "x", "2"
Yes "candidate" for "B", "y", "10""#

private def run (input : String) : Except String (List (List (List String))) := do
  let d ← loadWith [Library.Priority.highest] input
  let t ← d.run
  return t.reports.map fun r => (r.results.getD []).filterMap fun h =>
    if h.conclusion.name == "prevailing candidate" then some h.conclusion.args else none

def main : IO Unit := do
  let expected := [[],[["A","x","0"]],[["A","y","2"]],
    [["A","x","2"],["A","y","2"]],[["A","x","0"],["B","y","10"]]]
  let derived := doc.replace "  import \"Priority — highest rank\""
      "  import \"Priority — highest rank\" providing \"candidate\"\n  varying \"eligible\" for \"question\", \"position\", \"rank\""
    |>.replace "In each reading" "In each reading\n  \"candidate\" for \"question\", \"position\", \"rank\"\n    under \"admit\" if \"eligible\""
    |>.replace "Complete \"candidate\"" "Complete \"eligible\""
    |>.replace "Yes \"candidate\"" "Yes \"eligible\""
  for input in [doc,derived] do
    match run input with
    | .error e => throw (IO.userError e)
    | .ok actual => unless actual == expected do throw (IO.userError s!"unexpected priority result {actual}")
  for bad in ["-1","02"] do
    if let .ok _ := run (doc.replace "\"2\"" ("\"" ++ bad ++ "\"")) then
      throw (IO.userError s!"accepted invalid rank {bad}")
  IO.println "Priority preserved ties and isolated questions for supplied and derived candidates."
