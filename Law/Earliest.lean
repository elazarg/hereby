import Law.Alternatives

/-! Post-score view of a fact relation. For each key, keep *all* occurrences
    tied for earliest time. Select inside each alternative independently. -/
namespace Law.Earliest
open Law.Rel Law.Draft

/-- If a notice is on time at some retained occurrence, it is on time at
    every occurrence. An empty set cannot establish an affirmative result. -/
def onTime (w : Nat) (times : List Nat) : Prop :=
  ∃ t ∈ times, keep t times = true ∧ w ≤ t

theorem onTime_iff (w : Nat) (times : List Nat) :
    onTime w times ↔ times ≠ [] ∧ ∀ u ∈ times, w ≤ u := by
  constructor
  · rintro ⟨t, ht, first, hw⟩
    refine ⟨?_,fun u hu => Nat.le_trans hw ?_⟩
    · intro eq
      simp [eq] at ht
    · exact of_decide_eq_true (List.all_eq_true.mp first u hu)
  · rintro ⟨ne, all⟩
    have hm := List.min_mem ne
    refine ⟨_,hm,?_,all _ hm⟩
    apply List.all_eq_true.mpr
    intro u hu
    exact decide_eq_true (List.min_le_of_mem hu)

theorem later_copy {u v : Nat} {ts : List Nat} (mem : u ∈ ts) (late : u ≤ v) (w : Nat) :
    onTime w (v :: ts) ↔ onTime w ts := by
  rw [onTime_iff, onTime_iff]
  constructor
  · rintro ⟨_,h⟩
    exact ⟨by intro eq; simp [eq] at mem,fun t ht => h t (List.mem_cons_of_mem _ ht)⟩
  · rintro ⟨_,h⟩
    refine ⟨by simp,?_⟩
    intro x hx
    rcases List.mem_cons.mp hx with rfl | ht
    · exact Nat.le_trans (h u mem) late
    · exact h x ht

structure Spec where
  views : List Selection
  program : Program
  deriving DecidableEq, Repr

def Spec.render (s : Spec) := String.intercalate "\n" (s.views.map Selection.text ++ [s.program.render])

def decode (s : String) : Except String Spec := do
  let p ← Law.Rel.parse s
  if p.policy.isSome then throw "use the relational loader for policy headers"
  let _ ← p.validate .roles
  return ⟨p.views,{p with views := []}⟩

structure Checked where
  views : List Selection
  doc : Document .roles
  round : decode (Spec.render ⟨views,doc.body⟩) = .ok ⟨views,doc.body⟩

def Checked.spec (d : Checked) : Spec := ⟨d.views,d.doc.body⟩

def load (s : String) : Except String Checked := do
  let candidate ← decode (s.dropSuffix "\n").toString
  let doc ← publish .roles candidate.program
  let result := Spec.mk candidate.views doc.body
  unless result == candidate do throw "program changed"
  match h : decode result.render with
  | .error msg => throw msg
  | .ok recovered =>
    if eq : recovered = result then return ⟨candidate.views,doc,by rw [eq] at h; exact h⟩
    else throw "view did not round-trip"

theorem recovered {x y : Checked} (eq : x.spec.render = y.spec.render) : x.spec = y.spec := by
  have r : decode x.spec.render = .ok x.spec := x.round
  have t : decode y.spec.render = .ok y.spec := y.round
  rw [eq,t] at r
  exact (Except.ok.inj r).symm

/-- The previous API still exposes the unfiltered body for paired audits.
    Both readings now execute through the same relational evaluator. -/
def evaluate (d : Checked) (r : Record) : Except String (List Row) := do
  let doc ← publish .roles {d.doc.body with views := d.views}
  Law.Rel.evaluate doc r

end Law.Earliest
