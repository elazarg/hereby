import Law.Evidence

/-! Diagnostic replay of the per-reading rules. A failed guard describes one
    particular assignment. It is neither a repair nor a new source of law. -/
namespace Law.Book.Explanation
open Law.Rel

structure Test where
  guard : Guard
  passed : Bool
  /-- Effective column size for a count. A count has no single ground premise. -/
  count : Option Nat := none
  premise : Option (Atom × Origin) := none
  /-- Exact numeric totals on both sides, including failed comparisons. -/
  totals : Option (Nat × Nat) := none
  contributors : List Atom := []
  deriving Repr, DecidableEq

structure Attempt where
  hit : Hit
  tests : List Test
  deriving Repr, DecidableEq

def Attempt.passed (a : Attempt) := a.tests.all Test.passed

structure Reading where
  hits : List Hit
  attempts : List Attempt
  contributions : List (Atom × List Atom)
  deriving Repr, DecidableEq

/- Diagnostic replay lists individual rows. Check their sum against the
   evaluator's grouped counts before exposing any of them as evidence. -/
private def contributors (p : Program) (f : Frame) (ask : Lookup) (env : Env)
    (m : Reduction) (a : Atom) (n : Nat) : Except String (List Atom) := do
  let columns ← m.columns.mapM fun k => do
    let d ← p.domain k
    let xs ← needSome ("missing column domain " ++ d) (f.domains.lookup d)
    return (k,xs.eraseDups)
  let mut rows := #[]
  let mut sum := 0
  for binding in product columns do
    let row ← ground (binding ++ env) a
    if ← ask row then
      rows := rows.push row
      match m with
      | .count .. => sum := sum + 1
      | .total w _ => sum := sum + (← quantity (← value binding w))
  unless sum == n do throw ("aggregate replay disagrees on " ++ a.name)
  return rows.toList

private def aggregate (p : Program) (f : Frame) (ask : Lookup) (env : Env)
    (m : Measure) (a : Atom) : Except String Test := do
  let n ← m.observe p f ask env a
  let rows ← contributors p f ask env m.reduction a n
  let result : Test := {guard := .aggregate m a, passed := ← m.test env n, contributors := rows}
  match m with
  | .count .. => return {result with count := some n}
  | .total lhs .. => return {result with totals := some (← sumTerms env lhs,n)}

private def test (index : EvidenceIndex) (p : Plan) (r : Record) (hits : List Hit) (ask : Lookup)
    (env : Env) (g : Guard) : Except String Test := do
  if let .aggregate m a := g then return ← aggregate p.program r.frame ask env m a
  let passed ← checkGuard p.program r.frame ask env g
  match g with
  | .ask _ a =>
    let item ← ground env a
    let origin ← if p.program.outputs.any (·.name == a.name) ||
        (index.calculators.lookup a.name).isSome then
      pure (index.result item (Answer.classify p.coverage item hits))
    else do
      let entry := index.input p r item
      unless entry.value? == some (← ask item) do throw ("input replay disagrees on " ++ item.name)
      pure (Origin.input entry)
    return {guard := g, passed, premise := some (item,origin)}
  | .numeric c => return {guard := g, passed, totals := some (← c.totals env)}
  | _ => return {guard := g, passed}

private structure Context where
  record : Record
  hits : List Hit
  ask : Lookup

private def prepare (p : Plan) (row : Fields.Reading) : Except String Context := do
  let r := {p.base with fixed := p.base.fixed ++ row.facts}
  let (hits,base) ← p.initial r
  let ask := viewed p.program r.frame fun a =>
    if p.program.outputs.any (·.name == a.name) then pure (hits.any (·.conclusion == a))
    else base a
  return ⟨r,hits,ask⟩

private def explain (index : EvidenceIndex) (p : Plan) (c : Context) (rule : Rel.Rule) (env : Env) :
    Except String Attempt := do
  let hit := Hit.mk rule.label env (← ground env rule.result)
  return ⟨hit,← rule.tests.mapM (test index p c.record c.hits c.ask env)⟩

/-- Diagnostic attempts only. No answer can be inferred from a partial page. -/
structure Page where
  total : Nat
  attempts : List Attempt
  nextOffset : Option Nat
  deriving Repr, DecidableEq

def Page.truncated (page : Page) := page.nextOffset.isSome

/-- One-based reading, zero-based offset into the rule's reference product.
    The last role changes fastest. Jump straight to any page without materializing
    the product or walking earlier failed assignments. -/
def page {catalog} (d : Certified catalog) (reading : Nat) (label : String)
    (offset limit : Nat) : Except String Page := do
  let p := d.plan
  unless reading > 0 && limit > 0 && limit ≤ 65536 do throw "invalid reading or page size"
  let some row := p.rows[reading-1]? | throw "unknown reading"
  let some rule := p.program.rules.find? (·.label == label) | throw ("unknown rule " ++ label)
  let c ← prepare p row
  let index ← d.evidenceIndex
  let mut columns := []
  let mut total := 1
  for x in rule.vars do
    let unit ← p.program.domain x
    let some xs := c.record.frame.domains.lookup unit | throw ("missing domain " ++ unit)
    columns := (x,xs.toArray) :: columns
    total := total * xs.length
  if offset > total then throw "offset outside assignments"
  let stop := min (offset+limit) total
  let mut attempts := #[]
  for i in [offset:stop] do
    let mut n := i
    let mut env := []
    for (x,xs) in columns do
      let some v := xs[n % xs.size]? | throw "empty domain"
      env := (x,v) :: env
      n := n / xs.size
    attempts := attempts.push (← explain index p c rule env)
  return ⟨total,attempts.toList,if stop < total then some stop else none⟩

/-- Replay over the settled extension, including recursive edges. Cycles
    may explain other matches only after the normal evaluator found support.
    Keep the evaluator's original order and multiplicity authoritative. -/
private def replay (index : EvidenceIndex) (p : Plan) (calculations : List Computation)
    (row : Fields.Reading) : Except String Reading := do
  let c ← prepare p row
  let mut attempts := #[]
  let mut remaining := c.hits.filter fun h => p.program.outputs.any (·.name == h.conclusion.name)
  for rule in p.program.rules do
    for env in ← bind p.program c.record.frame rule do
      let attempt ← explain index p c rule env
      let hit := attempt.hit
      if attempt.passed then
        unless remaining.contains hit do throw ("unexpected diagnostic support under " ++ rule.label)
        remaining := remaining.erase hit
      attempts := attempts.push attempt
  unless remaining.isEmpty do throw "diagnostic replay missed a matching assignment"
  let mut sums := #[]
  for computation in calculations do
    let .number m source := computation.formula | continue
    let some a := (p.program.inputs ++ p.program.outputs).find? (·.name == source)
      | throw "missing reduction source"
    for h in c.hits.filter (·.conclusion.name == computation.head.name) do
      let some x := h.conclusion.args.getLast? | throw "missing computed quantity"
      let rows ← contributors p.program c.record.frame c.ask h.binding m a (← quantity x)
      sums := sums.push (h.conclusion,rows)
  return ⟨c.hits,attempts.toList,sums.toList⟩

/-- Only the initial stage. Later register, vote and fund outcomes are outside
    this diagnostic query. Use Certified.run for the entire decision. -/
def initial {catalog} (d : Certified catalog) : Except String (List Reading) := do
  d.plan.rows.mapM (replay (← d.evidenceIndex) d.plan d.source.calculations)

end Law.Book.Explanation
