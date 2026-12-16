import Law.AuditReport
import Lean.Data.Json

/-! Treat each reading as a separate record. Enumerate all one-cell
    interventions over its declared domains, including the fixed background.
    The driver never sees the expected answers or the analyst's coding. -/
open Law.Book Law.Rel Lean

private def atom (a : Atom) := a.name :: a.args

private def tuplesFor (p : Plan) (sig : Atom) : Except String (List Atom) := do
  let slots ← sig.args.mapM fun x => do
    let some values := p.base.frame.domains.lookup (← p.program.domain x)
      | throw "missing domain"
    return (x,values)
  return (product slots).map fun env => ⟨sig.name,env.map Prod.snd⟩

private structure Change where
  remove : Option Atom
  add : Option Atom

private def edits (r : Record) (f : Fact) (items : List Atom) : Except String (List Change) := do
  let mut changes := #[]
  for a in items do
    let yes ← r.lookup [] a
    if let some x := f.single then
      if yes then continue
      let i := f.sig.args.idxOf x
      let [old] := r.fixed.filterMap fun (b,on) =>
        if on && a.name == b.name && a.args.eraseIdx i == b.args.eraseIdx i then some b else none
        | throw "expected a unique value"
      changes := changes.push ⟨some old,some a⟩
    else
      changes := changes.push (if yes then ⟨some a,none⟩ else ⟨none,some a⟩)
  return changes.toList

private def evaluate (d : Checked) (r : Record) (edit : Change) : Except String (List Hit) := do
  let keep := r.fixed.filter fun (a,_) => edit.remove != some a && edit.add != some a
  let r := {r with fixed := keep ++ edit.add.toList.map (·,true)}
  let p := {d.plan.program with inputs := d.source.inputs}
  r.check p
  for f in d.source.facts do
    if let some role := f.single then
      Law.Columns.Single.check ⟨role,f.sig.name,f.sig.args.erase role⟩ p r
  return (← d.plan.initial r).1

private def missing (policy : Coverage.Policy) (targets : List Atom) (hs : List Hit) :=
  targets.filterMap fun a =>
    match Answer.classify policy a hs with
    | .uncovered keys => some (atom a, keys.map (·.map atom))
    | _ => none

private def sweep (d : Checked) : Except String Json := do
  let p := d.plan
  unless p.middle.isNone && p.last.isNone && d.source.fund.isNone &&
      d.source.evidence.fields.isEmpty && d.source.readings.length == p.rows.length &&
      d.source.inputs.all (fun a => p.base.closed.contains a.name) do
    throw "outside single-stage closed-input protocol"
  let targets ← (p.coverage.map (·.subject)).eraseDups.mapM (tuplesFor p)
  let tables ← d.source.facts.mapM fun f => do return (f,← tuplesFor p f.sig)
  let trace ← d.run
  let mut results := #[]
  for ((row,reading),report) in (p.rows.zip d.source.readings).zip trace.reports do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let some hs := report.results | throw "unfinished row"
    let orig := Law.Layers.tuples hs
    let openBefore := missing p.coverage targets.flatten hs
    let mut changes := #[]
    for (f,items) in tables do
      for edit in ← edits r f items do
        let delta := match evaluate d r edit with
          | .error msg => toJson msg
          | .ok after =>
            let out := Law.Layers.tuples after
            let lost := orig.filter (!out.contains ·)
            let gained := out.filter (!orig.contains ·)
            let gaps := missing p.coverage targets.flatten after
            let different := (hs.filter (!after.contains ·) ++ after.filter (!hs.contains ·)).map (fun h : Hit => h.conclusion.name)
            Json.arr #[toJson (lost.map atom),toJson (gained.map atom),toJson different.eraseDups,
              if gaps == openBefore then Json.null else toJson gaps]
        changes := changes.push (Json.arr #[toJson (edit.remove.map atom),toJson (edit.add.map atom),delta])
    results := results.push (Json.mkObj [
      ("reading",toJson reading.name),("facts",toJson (r.fixed.filterMap fun (a,y) => if y then some (atom a) else none)),
      ("outputs",toJson (orig.map atom)),("gaps",toJson openBefore),("changes",Json.arr changes)])
  let rules := p.program.rules.map fun rule =>
    Json.mkObj [("label",toJson rule.label),("head",toJson (atom rule.result)),
      ("tests",toJson (rule.tests.map fun g => (g.text,g.read?.map (·.2.name))))]
  return Json.mkObj [
    ("inputs",toJson (tables.map fun (f,xs) => Json.arr #[toJson (atom f.sig),toJson f.varies,toJson f.single,toJson xs.length])),
    ("roles",toJson d.source.roles),("rules",toJson rules),("rows",Json.arr results),
    ("computed",toJson (d.source.dependencies.flatMap fun dep => dep.computed.map fun a =>
      (atom a, (dep.findings.map (·.sig.name) ++ dep.provided.map (·.name)))))]

def main (paths : List String) : IO Unit := do
  for path in paths do
    match Surface.read (← IO.FS.readFile path) >>= sweep with
    | .error e => throw (IO.userError (path ++ " — " ++ e))
    | .ok results => IO.println results.compress
