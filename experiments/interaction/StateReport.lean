import Interaction

/-! Can a report computed from the current record reproduce a role's
    knowledge of every question about that record? Different remembered
    views may still leave exactly the same set of records possible. -/
namespace Interaction.Layer

variable {S R A P W D : Type} [DecidableEq A] [DecidableEq P]
    (l : Layer S R A P) (r : R) (record : l.Point → W)

/-- Matching records on a report gives the same universal answer as
    matching histories on the role's remembered view. Only records
    realized at this instant are admitted. -/
def represents (report : W → D) : Prop :=
  ∀ (h : l.Point) (q : W → Bool),
    l.knows r (fun t => q (record t)) h = true ↔
      ∀ t : l.Point, report (record t) = report (record h) → q (record t) = true

variable [DecidableEq W]

def possible (h : l.Point) (w : W) : Bool :=
  !(l.knows r (fun t => record t != w) h)

theorem possible_iff (h : l.Point) (w : W) :
    l.possible r record h w = true ↔
      ∃ t : l.Point, t.view r = h.view r ∧ record t = w := by
  simp [possible, knows, histories]

/-- A single question, 'can this record be ruled out?', witnesses
    failure for every possible choice of report vocabulary. -/
theorem possible_eq_of_represents {report : W → D} (ok : l.represents r record report)
    (h k : l.Point) (same : record h = record k) :
    l.possible r record h = l.possible r record k := by
  funext w
  unfold possible
  congr 1
  apply Bool.eq_iff_iff.mpr
  rw [ok h (· != w), ok k (· != w), same]

/-- If any report can work, the set of possible records itself works.
    The criterion is constancy on histories with equal records. -/
theorem exists_report_iff :
    (∃ report : W → W → Bool, l.represents r record report) ↔
      ∀ h k : l.Point, record h = record k →
        l.possible r record h = l.possible r record k := by
  constructor
  · rintro ⟨_,ok⟩
    exact l.possible_eq_of_represents r record ok
  · intro constant
    obtain ⟨report,reads⟩ := (Law.Projection.factors_iff (fun _ : l.Point => True)
      record (l.possible r record)).mpr (fun h k _ _ => constant h k)
    refine ⟨report, fun h q => ?_⟩
    rw [knows_iff]
    constructor
    · intro known t matchReport
      have p := (l.possible_iff r record t (record t)).mpr ⟨t,rfl,rfl⟩
      rw [← reads t trivial, matchReport, reads h trivial] at p
      obtain ⟨u,same,e⟩ := (l.possible_iff r record h _).mp p
      exact e ▸ known u same
    · intro all t same
      apply all t
      rw [reads t trivial, reads h trivial]
      funext w
      apply Bool.eq_iff_iff.mpr
      simp only [possible_iff, same]

/-- Compare possible sets only on realized values. This avoids
    enumerating either the set of all reports or the set of questions. -/
def hasReport : Bool :=
  l.histories.all fun h => l.histories.all fun k =>
    record h != record k || l.histories.all fun t =>
      l.possible r record h (record t) == l.possible r record k (record t)

theorem hasReport_iff :
    l.hasReport r record = true ↔
      ∃ report : W → W → Bool, l.represents r record report := by
  rw [exists_report_iff]
  simp only [hasReport, histories, List.all_eq_true, List.mem_attach, true_implies,
    Bool.or_eq_true, bne_iff_ne, beq_iff_eq]
  constructor
  · intro pairs h k e
    funext w
    by_cases seen : ∃ t, record t = w
    · obtain ⟨t,rfl⟩ := seen
      exact (pairs h k).resolve_left (fun ne => ne e) t
    · apply Bool.eq_iff_iff.mpr
      simp only [possible_iff]
      exact iff_of_false (fun ⟨t,_,eq⟩ => seen ⟨t,eq⟩) (fun ⟨t,_,eq⟩ => seen ⟨t,eq⟩)
  · intro eq h k
    by_cases same : record h = record k
    · right
      intro t
      rw [eq h k same]
    · exact .inl same

end Interaction.Layer
