import Law.Decision

/-! Joint observations in a single book. Two individually possible answers
    need not be possible together. A row is witnessed by one setting of
    the original inputs, even for a question about alternative records. -/
namespace Law.Contrast

structure Row where
  answers : List Bool
  on : List Parameter
  deriving Repr, DecidableEq

def observe (ports : List Wire) (on : List Parameter) (state : State Wire Bool) : Row :=
  ⟨ports.map (fun k => state k), on⟩

/-- Keep the first example of each distinct vector. No frequency or
    probability is attached to a vector or its representative. -/
def select (rows : List Row) (seen : Std.HashSet (List Bool) := ∅)
    (acc : List Row := []) : List Row :=
  match rows with
  | [] => acc.reverse
  | r :: rs =>
    if seen.contains r.answers then select rs seen acc
    else select rs (seen.insert r.answers) (r :: acc)

private theorem selects (a : List Bool) (rows : List Row) (seen : Std.HashSet (List Bool))
    (acc : List Row) :
    a ∈ (select rows seen acc).map Row.answers ↔
      a ∈ acc.map Row.answers ∨ (a ∉ seen ∧ a ∈ rows.map Row.answers) := by
  induction rows generalizing seen acc with
  | nil => simp [select]
  | cons r rs ih =>
    rw [select]
    split <;> simp only [ih, List.map_cons, List.mem_cons, Std.HashSet.mem_insert]
    all_goals simp_all only [Std.HashSet.contains_iff_mem]; grind

private theorem retained {r : Row} (rows : List Row) (seen : Std.HashSet (List Bool))
    (acc : List Row) : r ∈ select rows seen acc → r ∈ rows ∨ r ∈ acc := by
  induction rows generalizing seen acc with
  | nil => simp [select]
  | cons head tail ih =>
    rw [select]
    split <;> intro h <;> specialize ih _ _ h <;> simp_all <;> grind

/-- A displayed example reproduces every column on the unspecialized model. -/
theorem replay {m : Model} {ports : List Wire} {o : Options} {ps : List Parameter}
    {rows : List Row} (h : m.enumerate ports (observe ports) o = .ok (ps,rows))
    {r : Row} (hr : r ∈ select rows) :
    let w := Decision.overlay ps r.on.contains o.base
    m.admissible.eval w = true ∧ r.answers = ports.map fun k => m.run w k := by
  have raw := (retained _ _ _ hr).resolve_right (by simp)
  obtain ⟨hp,he⟩ := Model.enumerate_ok h
  rw [he] at raw
  obtain ⟨on, _, hr⟩ := List.mem_filterMap.mp raw
  subst ps
  by_cases h : m.admissible.eval
      (Decision.overlay (m.prepare ports o).parameters on.contains o.base) = true
  case neg =>
    simp [h, guard, failure] at hr
  simp [h, guard] at hr
  subst r
  refine ⟨by assumption, List.map_congr_left fun k hk => ?_⟩
  apply Model.prepare_correct _ _ _ _ _ _ hk
  intro p missing
  simp [Decision.overlay, Model.prepare_parameters, missing]

/-- No joint answer is lost. Parameters outside the query stay fixed
    at the book's defaults, including the supplied provision switches. -/
theorem complete {m : Model} {ports : List Wire} {o : Options} {ps : List Parameter}
    {rows : List Row} (h : m.enumerate ports (observe ports) o = .ok (ps,rows))
    (w : Parameter → Bool) (fixed : ∀ p ∉ ps, w p = o.base p)
    (ok : m.admissible.eval w = true) :
    (ports.map fun k => m.run w k) ∈ (select rows).map Row.answers := by
  obtain ⟨hp,he⟩ := Model.enumerate_ok h
  subst ps
  let q := m.prepare ports o
  have hw : Decision.overlay q.parameters (q.parameters.filter w).contains o.base = w := by
    funext p
    by_cases h : p ∈ q.parameters
    · simp [Decision.overlay,h]
    · simp [Decision.overlay,h, fixed p h]
  rw [selects]
  refine .inr ⟨by simp, List.mem_map.mpr ⟨observe ports (q.parameters.filter w) (q.run w), ?_, ?_⟩⟩
  · rw [he]
    refine List.mem_filterMap.mpr ⟨_,Decision.filter_mem_settings _ w,?_⟩
    simp [← show q = m.prepare ports o from rfl, hw, ok, guard]
  · exact List.map_congr_left fun k hk => m.prepare_correct _ _ w
      (by simpa [Model.prepare_parameters] using fixed) k hk

structure Report where
  questions : List Atom
  options : Options
  parameters : List Parameter
  examples : List Row

def run (m : Model) (questions : List Atom) (o : Options := {}) : Evaluation Report := do
  if questions.length < 2 then throw (.invalid .query "contrast needs at least two questions")
  for a in questions do Evaluation.validate .query (m.checkTarget a)
  let ports := questions.map Wire.cell
  let (ps,rows) ← m.enumerateChecked ports (observe ports) o
  return ⟨questions, o, ps, select rows⟩

end Law.Contrast
