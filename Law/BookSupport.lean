import Law.BookRun
import Law.Support.Ordered

/-! Optional provenance for complete, positive local books. The ordinary
    interpreter remains the source of hits. Each successful certificate
    links those exact hits to finite derivations from the grounded book. -/
namespace Law.Book.Positive
open Law.Rel Law.Support

/-- A raw leaf is identified by its input tuple. A clause instance has
    its label, full binding (including hidden roles) and output tuple. -/
abbrev Entry := Ground Atom (Option Hit)

/-- Keep the single forward pass for ordered instances. A recursive layer
    can need a premise produced later in the list, even by the same clause. -/
def supportedEntries (rules : List Entry) :=
  if ordered rules then forward [] rules else (derive rules).reverse

theorem supportedEntries_iff (rules : List Entry) (r : Entry) :
    r ∈ supportedEntries rules ↔ r ∈ derive rules := by
  unfold supportedEntries
  split
  next h => exact forward_iff _ h _
  next => exact List.mem_reverse

structure Certificate where
  reading : Law.Fields.Reading
  rules : List Entry
  hits : List Hit
  replay : (supportedEntries rules).filterMap Ground.source = hits

theorem Certificate.hit_iff (c : Certificate) (h : Hit) :
    h ∈ c.hits ↔ ∃ r ∈ c.rules, r.source = some h ∧
      ∀ x ∈ r.needs, Supported c.rules x := by
  rw [← c.replay,List.mem_filterMap]
  simp only [supportedEntries_iff,exact_ground]
  grind

private def groundRules {catalog} (d : Certified catalog) : Except String (List Entry) := do
  let p := d.plan.program
  unless p.views.isEmpty && d.plan.boundaries.isEmpty && d.plan.middle.isNone &&
      d.plan.last.isNone && p.inputs.all (d.plan.base.closed.contains ·.name) do
    throw "positive support requires complete inputs and ordinary local rules only"
  let mut entries := #[]
  for rule in p.rules do
    for env in ← bind p d.plan.base.frame rule do
      let needs ← rule.tests.mapM fun t => do
        let .ask true a := t | throw ("outside positive fragment under " ++ rule.label)
        ground env a
      let head ← ground env rule.result
      entries := entries.push ⟨some ⟨rule.label,env,head⟩,needs,head⟩
  return entries.toList

def certify {catalog} (d : Certified catalog) : Except String (List Certificate) := do
  let instances ← groundRules d
  let trace ← d.run
  trace.reports.mapM fun r => do
    let some hits := r.results | throw "unsettled reading"
    let seeds : List Entry := (d.plan.base.fixed ++ r.evidence.facts).filterMap fun (a,b) =>
      if b then some ⟨none,[],a⟩ else none
    let rules := seeds ++ instances
    if eq : (supportedEntries rules).filterMap Ground.source = hits then
      return ⟨r.evidence,rules,hits,eq⟩
    else throw "positive derivations differ from book hits"

end Law.Book.Positive
