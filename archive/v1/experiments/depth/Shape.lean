import Law.AuditReport
import Lean.Data.Json

/-! Structural properties of compiled rules. No parsing of labels or identifiers. -/
open Law.Book Law.Rel Lean

private def inspect (d : Checked) : Json := Id.run do
  let p := d.plan.program
  let mut entries := #[]
  for sig in p.outputs do
    let rules := p.rules.filter (·.result == sig)
    let copy := match rules with
      | [rule] => match rule.tests with
        | [.ask true a] =>
          if a.args == sig.args && d.source.inputs.any (·.name == a.name) then some a.name else none
        | _ => none
      | _ => none
    let mut ops := #[]
    for r in rules do
      if !r.projected.isEmpty then ops := ops.push "witness"
      for g in r.tests do
        match g with
        | .ask .. => pure ()
        | .aggregate (.count ..) _ => ops := ops.push "count"
        | .aggregate (.total ..) _ => ops := ops.push "total"
        | .before .. | .within .. => ops := ops.push "clock"
        | .numeric .. => ops := ops.push "quantity"
        | .same .. | .literal .. => ops := ops.push "equality"
    entries := entries.push (sig.name,Json.mkObj [("copy",toJson copy),("ops",toJson ops.toList.eraseDups)])
  return Json.mkObj entries.toList

def main (files : List String) : IO Unit := do
  for path in files do
    match Surface.read (← IO.FS.readFile path) with
    | .error msg => throw (IO.userError msg)
    | .ok d => IO.println (inspect d).compress
