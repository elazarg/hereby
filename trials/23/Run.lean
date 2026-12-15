import Law.Hebrew
import Lean.Data.Json

/-! Batch reader. This process only sees the books. The expected tuples
    are read by a separate process after evaluation. -/
open Law.Book Lean

private def recover (d : Checked) (t : Trace) : Except String Unit := do
  let expanded ← Surface.print d .he true
  let back ← Surface.read expanded.text
  unless back.source == d.source && (← back.run) == t do throw "expanded Hebrew changed the model or trace"
  let compact ← Surface.print back .en
  let again ← Surface.read compact.text
  unless again.source == d.source && (← again.run) == t do throw "compact English changed the model or trace"

private def failure (stage msg : String) : Json :=
  Json.mkObj [("stage",toJson stage),("error",toJson msg)]

private def report (d : Checked) (t : Trace) : Json := Id.run do
  if t.reports.length != d.source.readings.length || t.reports.any (!·.complete) then
    return failure "execution" "expected a settled report for each named reading"
  let rows := (t.reports.zip d.source.readings).map fun (r,row) =>
    (row.name,toJson ((r.results.getD []).map fun h => h.label :: h.conclusion.name :: h.conclusion.args))
  let recovery := match recover d t with
    | .error msg => toJson msg
    | .ok _ => Json.null
  return Json.mkObj [
    ("rows", Json.mkObj rows),
    ("outputs", toJson (d.plan.program.outputs.map fun a => a.name :: a.args)),
    ("clauses", toJson (d.plan.program.rules.map (·.label))),
    ("recovery", recovery)]

private def inspectBook (src : String) : Json :=
  match Surface.read src with
  | .error msg => failure "build" msg
  | .ok d =>
    match d.run with
    | .error msg => failure "execution" msg
    | .ok t => report d t

def main (files : List String) : IO Unit := do
  for file in files do
    IO.println (inspectBook (← IO.FS.readFile file)).compress
