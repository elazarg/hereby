import Law.Query

/-! Diagnostic replay of the per-reading rules. A failed guard describes one
    particular assignment. It is neither a repair nor a new source of law. -/
namespace Law.Book.Explanation
open Law.Rel

inductive Origin where
  | supplied (explicitValue : Option Bool)
  | filtered
  | derived (answer : Answer)
  deriving Repr, DecidableEq

structure Test where
  guard : Guard
  passed : Bool
  /-- Effective column size for a count. A count has no single ground premise. -/
  count : Option Nat := none
  premise : Option (Atom × Origin) := none
  deriving Repr, DecidableEq

structure Attempt where
  hit : Hit
  tests : List Test
  deriving Repr, DecidableEq

def Attempt.passed (a : Attempt) := a.tests.all Test.passed

structure Reading where
  hits : List Hit
  attempts : List Attempt
  deriving Repr, DecidableEq

private def test (p : Plan) (r : Record) (hits : List Hit) (ask : Lookup)
    (env : Env) (g : Guard) : Except String Test := do
  let passed ← checkGuard p.program r.frame ask env g
  match g with
  | .ask _ a =>
    let item ← ground env a
    let origin ← if p.program.outputs.any (·.name == a.name) ||
        p.step.any (fun s => s.outputs.any (·.name == a.name)) then
      pure (Origin.derived (Answer.classify p.coverage item hits))
    else do
      let raw ← r.lookup [] item
      let actual ← ask item
      if raw && !actual then pure Origin.filtered
      else pure (Origin.supplied (r.fixed.lookup item))
    return {guard := g, passed, premise := some (item,origin)}
  | .exactly _ k a =>
    let unit ← p.program.domain k
    let some xs := r.frame.domains.lookup unit | throw ("missing domain " ++ unit)
    return {guard := g, passed, count := some (← countColumn ask xs env k a)}
  | _ => return {guard := g, passed}

/-- Replay over the settled extension, including recursive edges. Cycles
    may explain other matches only after the normal evaluator found support.
    Keep the evaluator's original order and multiplicity authoritative. -/
private def replay (p : Plan) (row : Fields.Reading) : Except String Reading := do
  let r := {p.base with fixed := p.base.fixed ++ row.facts}
  let (hits,base) ← p.initial r
  let ask := viewed p.program r.frame fun a =>
    if p.program.outputs.any (·.name == a.name) then pure (hits.any (·.conclusion == a))
    else base a
  let mut attempts := #[]
  let mut remaining := hits.filter fun h => p.program.outputs.any (·.name == h.conclusion.name)
  for rule in p.program.rules do
    for env in ← bind p.program r.frame rule do
      let hit : Hit := ⟨rule.label,env,← ground env rule.result⟩
      let labels ← rule.tests.mapM (test p r hits ask env)
      let attempt := Attempt.mk hit labels
      if attempt.passed then
        unless remaining.contains hit do throw ("unexpected diagnostic support under " ++ rule.label)
        remaining := remaining.erase hit
      attempts := attempts.push attempt
  unless remaining.isEmpty do throw "diagnostic replay missed a matching assignment"
  return ⟨hits,attempts.toList⟩

/-- Only the initial stage. Later register, vote and fund outcomes are outside
    this diagnostic query. Use Certified.run for the entire decision. -/
def initial {catalog} (d : Certified catalog) : Except String (List Reading) :=
  d.plan.rows.mapM (replay d.plan)

end Law.Book.Explanation
