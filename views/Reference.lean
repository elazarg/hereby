import Law.Text
import Lean.Data.Json

/-! Independent oracle for check-explore.cjs. Use the ordinary specialized
    compiler and evaluator on the source printed in the reader. -/
open Law
open Lean (Json toJson)

private def reference (source : String) : Except String Json := do
  let m ← (← Text.read source).build
  let ports := m.outputs.map Wire.cell ++ m.grounds.map Wire.ground
  let ps := (m.focus ports).parameters
  if ps.length > 12 then throw "test book too large to exhaust"
  let mut rows := #[]
  for on in Decision.settings ps do
    let w := Decision.overlay ps on.contains (Options.base {})
    if m.admissible.eval w then
      let run := m.run w
      rows := rows.push (toJson (ports.map run.read))
    else
      rows := rows.push Json.null
  let cells := m.outputs.map fun a => (a.name,a.args)
  let grounds := m.grounds.map fun g => (g.head.name,g.head.args,g.label,g.witnesses)
  return Json.mkObj [("params", toJson (ps.map toString)), ("rows",Json.arr rows),
                     ("cells",toJson cells), ("grounds",toJson grounds)]

def main (args : List String) : IO Unit := do
  for file in args do
    match reference (← IO.FS.readFile file) with
    | .error reason => throw (IO.userError s!"{file}: {reason}")
    | .ok result => IO.println result.compress
