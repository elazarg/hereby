import Law.BookRun
import Law.Compatibility

/-! Audits consume checked rules. No clash becomes a premise and no
    precedence is inferred from rule order. -/
namespace Law.Book
open Law.Rel Law.Draft

structure Opposition where
  positive : Action
  grounds : List Hit
  contrary : List Hit
  deriving Repr, DecidableEq

structure AuditRow where
  reading : Option Nat
  beforeRegister : Bool
  clashes : Option (List Opposition)
  deriving Repr, DecidableEq

private def sorts (p : Program) (sig : Atom) := sig.args.mapM p.domain

/-- The name encodes verb, target presence and time presence. Argument
    values alone do not identify an act across different domains. -/
def oppositions (p : Program) (hits : List Hit) : Except String (List Opposition) := do
  let mut pairs := #[]
  for atom in (hits.map Hit.conclusion).eraseDups do
    let some a := Action.ofAtom? atom | continue
    unless a.status == .must || a.status == .may do continue
    let ban := {a with status := .forbidden}.atom
    let against := hits.filter (·.conclusion == ban)
    if against.isEmpty then continue
    let sig := fun x => needSome "missing norm signature" (p.outputs.find? (·.name == x))
    if (← sorts p (← sig atom.name)) == (← sorts p (← sig ban.name)) then
      pairs := pairs.push ⟨a,hits.filter (·.conclusion == atom),against⟩
  return pairs.toList

/-- Reading numbers are one-based. The final decision has its own scope.
    Report a clash at the first stage where both sides are in scope. -/
def Certified.conflicts {catalog} (d : Certified catalog) (cut : Option Cutoff := none) :
    Except String (List AuditRow) := do
  let t ← d.run cut
  let p := d.plan
  let mut rows := #[]
  for (r,i) in t.reports.zipIdx do
    let some w := p.middle | do
      rows := rows.push ⟨some (i+1),false,← r.results.mapM (oppositions p.program)⟩
      continue
    let (first,_) ← p.initial {p.base with fixed := p.base.fixed ++ r.evidence.facts}
    rows := rows.push ⟨some (i+1),true,some (← oppositions p.program first)⟩
    let combined := {w.program with outputs := w.carried ++ w.program.outputs}
    let current ← r.results.mapM fun hits => do
      let pairs ← oppositions combined hits
      let fresh := fun (h : Hit) => w.program.outputs.any (·.name == h.conclusion.name)
      return pairs.filter fun pair => pair.grounds.any fresh || pair.contrary.any fresh
    rows := rows.push ⟨some (i+1),false,current⟩
  if let some last := p.last then
    rows := rows.push ⟨none,false,← t.outcomes.mapM (oppositions last.program)⟩
  return rows.toList

namespace Planning

structure Candidate where
  choices : List (String × Names)
  failed : List Action
  grounds : List Hit
  deriving Repr, DecidableEq

structure Search where
  candidates : List Candidate
  answer : Compatibility.Answer (candidates.map Candidate.failed)

/-- Explicit fulfillment routes are treated as exhaustive only by the
    planning query. Ordinary duties and bans require actual performance
    data at the same types, slot positions and values. -/
private def performed (s : Source) (p : Program) (r : Record) (hits : List Hit)
    (a : Action) : Except String Bool := do
  if a.status == .must then
    let defs := s.per ++ s.dependencies.flatMap Dependency.definitions
    if let some perf := (defs.find? (·.head.name == a.atom.name)).bind Definition.performance then
      return hits.any (·.conclusion == ⟨perf.result,a.atom.args⟩)
  let act := {a with status := .did}.atom
  let some sig := s.inputs.find? (·.name == act.name)
    | throw ("declare performance evidence or a fulfillment rule for " ++ a.text)
  let some norm := p.outputs.find? (·.name == a.atom.name) | throw "missing norm signature"
  unless (← sorts p sig) == (← sorts p norm) do throw ("performance domain mismatch for " ++ a.text)
  r.lookup [] act

def searchWithTrace {catalog} (d : Certified catalog) : Except String (Trace × Search) := do
  let s := d.source
  unless s.register.isNone && s.final.isNone && s.readings.isEmpty && !s.evidence.fields.isEmpty do
    throw "plans need action fields over one background, without named readings, a register or a final decision"
  for f in s.evidence.fields do
    let some a := (s.inputs.find? (·.name == f.relation)).bind Action.ofAtom?
      | throw "only performance fields can vary in a plan"
    unless a.status == .did do throw "only performance fields can vary in a plan"
  for sig in s.inputs do
    let some a := Action.ofAtom? sig | continue
    if [.must,.may,.forbidden].contains a.status then throw "derive norms from the rules for planning"
    if a.status == .did && s.views.any (·.relation == sig.name) then
      throw "planning requires unfiltered performance evidence"
  for defn in s.per ++ s.dependencies.flatMap Dependency.definitions do
    let some a := Action.ofAtom? defn.head | continue
    if a.status == .must || a.status == .forbidden then
      Coverage.requireTotal d.plan.coverage defn.head.name "planning"
      if let some perf := defn.performance then
        Coverage.requireTotal d.plan.coverage perf.result "fulfillment"
  let mut candidates := #[]
  let trace ← d.run
  for row in trace.reports do
    let some hits := row.results | throw "unresolved plan"
    let r := {d.plan.base with fixed := d.plan.base.fixed ++ row.evidence.facts}
    let mut failed := #[]
    for atom in (hits.map Hit.conclusion).eraseDups do
      let some a := Action.ofAtom? atom | continue
      unless a.status == .must || a.status == .forbidden do continue
      if (← performed s d.plan.program r hits a) != (a.status == .must) then
        failed := failed.push a
    let reasons := hits.filter fun h => failed.any (·.atom == h.conclusion)
    candidates := candidates.push ⟨row.evidence.selected,failed.toList,reasons⟩
  return (trace,⟨candidates.toList,← Compatibility.solve (candidates.toList.map Candidate.failed)⟩)

def search {catalog} (d : Certified catalog) : Except String Search :=
  (searchWithTrace d).map Prod.snd

end Planning
end Law.Book
