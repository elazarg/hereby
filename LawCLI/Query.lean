import LawCLI.Args
import LawCLI.Load
import LawCLI.Render

/-! The same question determines which roots to link and what to ask
    of the linked model. Admission stays in scope for every question. -/
namespace Law.CLI

private def ModelQuery.build (q : ModelQuery) (b : Book) : Except String Model :=
  match q with
  | .check | .run => b.build
  | .possible _ => b.buildFor []
  | .why a .. => b.buildFor [a]
  | .ask a .. => b.buildFor [a] (explain := false)
  | .contrast questions .. => b.buildFor questions (explain := false)
  | .plan action names | .inquire action names _ | .reports action names _ =>
    b.buildRelations (action :: names)

private def decision (d : Decision Parameter) (json : Bool) : Except String (List String) := do
  if json then return [← Serialization.text (Output.decisionJson d)]
  return [d.render]

private def ModelQuery.execute (q : ModelQuery) (m : Model) : Except String (List String) := do
  match q with
  | .check => return [s!"{m.outputs.length} tuples, {m.grounds.length} clause applications"]
  | .run => m.outputs.mapM fun a => do return s!"{a}  {(← m.ask a).render}"
  | .possible json => decision (← m.possible) json
  | .ask a flags format =>
    let o ← options flags
    match format with
    | .full => return [← Serialization.text (Output.answerJson (← m.answer a o))]
    | .compact => decision (← m.ask a o) true
    | .text => decision (← m.ask a o) false
  | .contrast questions flags json =>
    let report ← Evaluation.text (Contrast.run m questions (← options flags))
    Render.contrast report json
  | .why a flags json =>
    let o ← options flags
    requireGroundOptions o
    Render.grounds (← m.answer a o) (← m.why a o) json
  | .plan action names => return Render.plan (← Choice.prepare m action names) names
  | .inquire action names json =>
    let p ← Choice.prepare m action names
    Render.inquiry (← p.inquire) json
  | .reports action names json =>
    let p ← Choice.prepare m action names
    let d ← p.disclosures names
    if json then return [← Serialization.text (Output.tree (fun k => ("report",Lean.toJson k)) d)]
    return [d.render]

def modelQuery (read : Reader) (file : String) (args : List String) : IO Unit := do
  let b := (← loadSource read file).book
  let q ← IO.ofExcept (ModelQuery.parse file args)
  let m ← IO.ofExcept (inBook file (q.build b))
  for line in ← IO.ofExcept (q.execute m) do IO.println line

end Law.CLI
