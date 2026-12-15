import Law.Audit

/-! One observation followed by one choice. The client supplies the possible
    worlds, the observation each makes available, and the successful moves.
    A policy can inspect the signal only. -/
namespace Law.Strategy

structure Row (Signal Move : Type) where
  signal : Signal
  good : List Move
  deriving DecidableEq, Repr

variable {S M : Type} [DecidableEq S] [DecidableEq M]
abbrev Table (S M : Type) := List (Row S M)

/-- Each world admits a successful move if the world were known. -/
def feasible (rows : Table S M) :=
  !rows.isEmpty && rows.all fun r => !r.good.isEmpty

/-- Quantify only over the worlds indistinguishable at this observation.
    Unreachable signals yield no knowledge or recommendation. -/
def knows (rows : Table S M) (s : S) (p : Row S M → Bool) :=
  let cell := rows.filter (·.signal == s)
  !cell.isEmpty && cell.all p

def choose (rows : Table S M) (s : S) :=
  (rows.flatMap Row.good).find? fun m => knows rows s (·.good.contains m)

def wins (rows : Table S M) :=
  !rows.isEmpty && rows.all fun r => (choose rows r.signal).isSome

theorem choose_safe {rows : Table S M} {r : Row S M} {m : M}
    (mem : r ∈ rows) (ok : choose rows r.signal = some m) : m ∈ r.good := by
  unfold choose at ok
  have known := List.find?_some ok
  unfold knows at known
  have h := (Bool.and_eq_true_iff.mp known).2
  exact List.contains_iff_mem.mp (List.all_eq_true.mp h r (by simp [mem]))

theorem wins_iff (rows : Table S M) :
    wins rows = true ↔ rows ≠ [] ∧ ∃ policy : S → Option M,
      ∀ r ∈ rows, ∃ m ∈ r.good, policy r.signal = some m := by
  simp only [wins,Bool.and_eq_true,Bool.not_eq_true',List.isEmpty_eq_false_iff,List.all_eq_true]
  constructor
  · rintro ⟨ne,h⟩
    refine ⟨ne,choose rows,fun r hr => ?_⟩
    obtain ⟨m,ok⟩ := Option.isSome_iff_exists.mp (h r hr)
    exact ⟨m,choose_safe hr ok,ok⟩
  · rintro ⟨ne,policy,works⟩
    refine ⟨ne,fun r hr => ?_⟩
    obtain ⟨m,hm,selected⟩ := works r hr
    cases h : choose rows r.signal with
    | some => rfl
    | none =>
      have mem : m ∈ rows.flatMap Row.good := List.mem_flatMap.mpr ⟨r,hr,hm⟩
      have impossible := List.find?_eq_none.mp h m mem
      have safe : knows rows r.signal (·.good.contains m) = true := by
        apply Bool.and_eq_true_iff.mpr
        constructor
        · have t : r ∈ rows.filter (·.signal == r.signal) := by simp [hr]
          simp [List.ne_nil_of_mem t]
        · apply List.all_eq_true.mpr
          intro other ho
          obtain ⟨inRows,eq⟩ := List.mem_filter.mp ho
          obtain ⟨n,hn,yes⟩ := works other inRows
          rw [beq_iff_eq.mp eq,selected] at yes
          exact List.contains_iff_mem.mpr ((Option.some.inj yes).symm ▸ hn)
      rw [safe] at impossible
      contradiction

end Law.Strategy

namespace Law.Book.Planning
open Law.Rel

abbrev Bundle := List (String × Names)
abbrev Signal := List Atom

/-- A signal is a set of observable tuples. Match neither proof order nor
    hidden bindings. Refuse observations that already depend on the choice. -/
private def observe (names : Names) (t : Trace) : Except String Signal := do
  let signals ← t.reports.mapM fun r => do
    let some hits := r.results | throw "incomplete observation"
    let visible := (Law.Layers.tuples hits).filter (names.contains ·.name)
    return visible.mergeSort fun a b => a.text <= b.text
  let first :: rest := signals | throw "empty observation"
  unless rest.all (· == first) do throw "observation depends on the proposed action"
  return first

/-- One checked book per possible background. Keep the rules, frame and
    menu fixed across the comparison. Only evidence may change. The caller
    chooses what can be observed and which bundles are affordable. -/
def strategy {catalog} (books : List (Certified catalog)) (visible : Names)
    (affordable : Bundle → Bool := fun _ => true) :
    Except String (Strategy.Table Signal Bundle) := do
  let first :: _ := books | throw "no possible backgrounds"
  for name in visible do
    unless first.plan.program.outputs.any (·.name == name) do throw ("unknown observation " ++ name)
    Coverage.requireTotal first.plan.coverage name "observation"
  books.mapM fun d => do
    let common := {d.source with evidence := {d.source.evidence with base := first.source.evidence.base}}
    unless common == first.source && d.plan.base.frame == first.plan.base.frame do
      throw "different rules, domains, dates or action fields"
    let (trace,result) ← searchWithTrace d
    let signal ← observe visible trace
    let choices := result.candidates.filter fun c => c.failed.isEmpty && affordable c.choices
    return ⟨signal,choices.map Candidate.choices⟩

end Law.Book.Planning
