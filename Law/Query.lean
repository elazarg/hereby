import Law.BookRun

/-! A ground question about a declared result. Use the same coverage key
    substitution as a negative premise in the book itself. -/
namespace Law.Book
open Law.Rel

inductive Answer where
  | supported (grounds : List Hit)
  | absent
  | uncovered (missing : List (Option Atom))
  | pending
  deriving Repr, DecidableEq

def Answer.classify (policy : Coverage.Policy) (target : Atom)
    (hits : List Hit) (shared : List Atom := []) : Answer :=
  let grounds := hits.filter (·.conclusion == target)
  if !grounds.isEmpty then .supported grounds else
  let available := shared ++ hits.map Hit.conclusion
  let required := (policy.filter (·.subject.name == target.name)).map (·.instantiate target)
  let missing := required.filter (fun gate => !(gate.any available.contains))
  if missing.isEmpty then .absent else .uncovered missing

/-- A settled negative answer requires a concrete, supported guard at
    every required key. A lost key cannot meet this condition. -/
theorem Answer.absent_requires_coverage {policy : Coverage.Policy} {target : Atom}
    {hits : List Hit} {shared : List Atom}
    (answer : classify policy target hits shared = .absent)
    (r : Coverage.Requirement) (hr : r ∈ policy) (same : r.subject.name = target.name) :
    ∃ g, r.instantiate target = some g ∧ g ∈ shared ++ hits.map Hit.conclusion := by
  simp only [classify] at answer
  split at answer
  · contradiction
  split at answer
  next h =>
    have ok := List.filter_eq_nil_iff.mp (List.isEmpty_iff.mp h) (r.instantiate target)
      (List.mem_map.mpr ⟨r,List.mem_filter.mpr ⟨hr,beq_iff_eq.mpr same⟩,rfl⟩)
    cases e : r.instantiate target <;> simp [e] at ok ⊢
    grind
  next => contradiction

/-- The row number is one-based. A final answer has no row number. -/
def Certified.query {catalog} (d : Certified catalog) (target : Atom) (cut : Option Cutoff := none) :
    Except String (List (Option Nat × Answer)) := do
  let p := d.plan
  let before := p.program.outputs ++ d.source.computed
  let after := p.middle.toList.flatMap (·.program.outputs)
  let final := p.last.toList.flatMap (·.program.outputs)
  let some sig := (before ++ after ++ final).find? (·.name == target.name)
    | throw ("unknown result " ++ target.name)
  unless target.args.length == sig.args.length do throw ("wrong arity for " ++ target.name)
  for (role,x) in sig.args.zip target.args do
    let domain ← p.program.domain role
    unless ((p.base.frame.domains.lookup domain).getD []).contains x do
      throw s!"{x} outside {domain}"
  if p.middle.isSome && before.contains sig then
    return ← p.rows.zipIdx.mapM fun (row,i) => do
      let (hits,_) ← p.initial {p.base with fixed := p.base.fixed ++ row.facts}
      return (some (i+1),.classify p.coverage target hits)
  let trace ← d.run cut
  if let some last := p.last then
    if final.contains sig then
      let some hits := trace.outcomes | return [(none,.pending)]
      return [(none,.classify last.coverage target hits trace.shared)]
  let policy := (p.middle.map Window.coverage).getD p.coverage
  return trace.reports.zipIdx.map fun (row,i) =>
    (some (i+1), (row.results.map (Answer.classify policy target · [])).getD .pending)

end Law.Book
