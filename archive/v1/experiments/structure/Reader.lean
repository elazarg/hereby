import Law.AuditReport
import Lean.Data.Json

/-! Render only the three single-stage test books. All witnesses, conflicts,
    signatures and both source projections come from the checked book. -/
open Law.Book Law.Rel
open Lean (Json toJson)

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def report (name : String) : IO Json := do
  let d ← get (Surface.read (← IO.FS.readFile s!"experiments/structure/{name}.book"))
  let t ← get d.run
  let audit ← get d.conflicts
  let reports := t.reports.map fun r => toJson <| (r.results.getD []).map fun h =>
    Json.mkObj [("label",toJson h.label), ("values",toJson h.binding)]
  let defs := d.source.dependencies.flatMap fun dep =>
    (dep.definitions.flatMap Definition.expand).map fun defn => (defn.head.name,dep.request.relation)
  let rules := d.plan.program.rules.map fun r =>
    Json.mkObj [("label",toJson r.label),("name",toJson r.result.name),
      ("args",toJson r.result.args),("uses",toJson (r.tests.filterMap fun g => g.read?.map (·.2.name)))]
  let actions ← (d.source.facts.map Fact.sig ++ d.plan.program.outputs).filterMapM fun sig => do
    let some a := Action.ofAtom? sig | return none
    return some (Json.mkObj [("key",toJson sig.name),("verb",toJson a.verb),
      ("op",toJson (← get (Hebrew.convert true a.status.word))),
      ("signature",toJson (← get (Hebrew.convert true a.text)))])
  let facts ← d.source.facts.mapM fun f => do
    return (f.sig.name,← get (Hebrew.convert true f.text))
  return Json.mkObj [
    ("short",toJson (← get (Surface.print d .he)).text),
    ("full",toJson (← get (Surface.print d .he true)).text),
    ("actions",toJson actions), ("facts",toJson facts), ("imports",toJson defs), ("rules",toJson rules),
    ("roles",toJson d.source.roles), ("reports",toJson reports),
    ("conflicts",toJson (audit.map (fun r => r.clashes.map List.length))),
    ("trace",toJson (Surface.explain .he t d))]

def main (args : List String) : IO Unit := do
  let [out] := args | throw (IO.userError "expected output HTML path")
  let template ← IO.FS.readFile "experiments/structure/reader.html"
  let baseline ← IO.FS.readFile "examples/il/penal/penal.ruleset"
  let mut excerpts := []
  let mut head := ""
  for line in baseline.splitOn "\n" do
    if line.startsWith "  \"" then head := line
    if ["2(א) · 3", "15(א) · 1", "15(א) · 2", "15(ב) · 7", "37(ג) · 1"].any
      fun label => line.contains (Law.Draft.quote label) then
      excerpts := excerpts ++ [head ++ "\n" ++ line]
  unless excerpts.length == 5 do throw (IO.userError "revisit the baseline excerpts")
  let books ← ["limits","status","send"].mapM fun name => do return (name,← report name)
  let data := Json.mkObj <| [("keywords",toJson Hebrew.phrases),("baseline",toJson excerpts)] ++ books
  IO.FS.writeFile out (template.replace "/*DATA*/" (data.compress.replace "<" "\\u003c"))
