import Combine
import Law.Draft

open Law

private def metrics (s : String) : Nat × Nat :=
  let lines := s.splitOn "\n"
  (lines.length, lines.foldl (fun n line =>
    max n (line.length - line.trimAsciiStart.toString.length)) 0)

def main : IO Unit := do
  let .ok d := Draft.load (← IO.FS.readFile "examples/grounds.law")
    | throw (IO.userError "could not read named restriction")
  for e in Combined.fixtures do
    let w : World := {
      judge := fun name => some (e.facts.any (fun x => Combined.phrase x == name))
      day := fun name =>
        if name == "conviction" then some e.convictionDay
        else if name == "detention" then some e.detentionDay else none }
    let .ok rs := support d.book w | throw (IO.userError "missing input")
    let .ok old := Combined.outsideConditions e | throw (IO.userError "bad control")
    unless (!rs.isEmpty) == old do throw (IO.userError "article 5 disagreement")
  let (oldLines, oldIndent) := metrics (English.render Combined.restriction)
  let (newLines, newIndent) := metrics (Draft.printLines d.lines)
  IO.println s!"Agreement on {Combined.fixtures.length} ECHR checks. Old {oldLines} lines, {oldIndent} spaces. New {newLines} lines, {newIndent} spaces."
  unless 2 * newIndent < oldIndent do throw (IO.userError "missed indentation target")
