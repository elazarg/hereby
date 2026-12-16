import Law.Query
import Law.Relations.Bindings

/-! A separate question contract. Reuse the ordinary evaluator on a closed
    set of assignments. Certification still checks the entire source. -/
namespace Law.Book
open Law.Rel

namespace Focus

private structure Demand where
  whole : Names := []
  cells : List Atom := []

private def Demand.needs (d : Demand) (name : String) :=
  d.whole.contains name || d.cells.any (·.name == name)

/-- Compile the demanded heads into restrictions on the product. Each
    checked head fixes all result roles. Only the projected witnesses
    vary for a given head. Both passes keep their reference order. -/
private def Demand.assign (d : Demand) : Assignments := fun p frame rule => do
  let head := rule.result
  if d.whole.contains head.name then return ← Law.Rel.bind p frame rule
  let choices := d.cells.filterMap fun cell =>
    if cell.name == head.name then some (head.args.zip cell.args) else none
  let mut size := choices.length
  let mut columns := #[]
  for k in rule.vars do
    let domain ← p.domain k
    let some xs := frame.domains.lookup domain | throw s!"missing domain {domain}"
    if !head.args.contains k then size := size * xs.length
    if size > 65536 then throw s!"too many assignments in {rule.label}"
    columns := columns.push (k,xs)
  return Bindings.restrict columns.toList choices

/-- A negative premise reads the same cell as a positive one. A reduction
    needs the complete column for this group, even when the threshold is zero. -/
private def premises (p : Program) (frame : Frame) (env : Env) (g : Guard) :
    Except String (List Atom) := do
  let some (_,a) := g.read? | return []
  if let .aggregate m _ := g then
    let columns ← bindRoles p frame m.columns a.name
    return ← columns.mapM fun xs => ground (xs ++ env) a
  return [← ground env a]

/-- Read the checked dependency order backwards. Induction, output-key
    checks and calculators are atomic. A calculator can inspect more than
    one group and emit several relations in one invocation. -/
private def select (p : Plan) (target : Atom) : Except String Layers.Selection := do
  let outputs := p.program.outputs ++ p.boundaries.flatMap (·.calculation.outputs)
  let some sig := outputs.find? (·.name == target.name)
    | throw "focus requires a per-reading result before the register"
  p.checkTarget sig target
  let guards := (Coverage.required p.coverage target).filterMap id
  let mut d : Demand := {cells := (target :: guards).eraseDups}
  for (name,reads) in p.dependencies.reverse do
    unless d.needs name do continue
    let atomic := reads.contains name || p.resultKeys.any (·.spec.name == name) ||
      !p.program.outputs.any (·.name == name)
    if atomic || d.whole.contains name then
      d := {d with whole := (name :: reads ++ d.whole).eraseDups}
    else
      for rule in p.program.rules.filter (·.result.name == name) do
        for env in ← d.assign p.program p.base.frame rule do
          for g in rule.tests do
            let some (_,a) := g.read? | continue
            -- Keep the full raw record for lookups, including earliest views.
            unless outputs.any (·.name == a.name) do continue
            for cell in ← premises p.program p.base.frame env g do
              d := {d with cells := d.cells.insert cell}
  return ⟨d.needs,d.assign⟩

end Focus

/-- A focused answer says nothing about the validity of skipped assignments.
    No missing finding in a selected assignment can become a negative fact. -/
def Certified.focus {catalog} (d : Certified catalog) (target : Atom) :
    Except String (List (Option Nat × Answer)) := do
  let p := d.plan
  let selection ← Focus.select p target
  p.rows.zipIdx.mapM fun (row,i) => do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    match p.initialWith r (some selection) with
    | .error msg => throw s!"Reading {i+1} — {msg}"
    | .ok (hits,_) => return (some (i+1), Answer.classify p.coverage target hits)

end Law.Book
