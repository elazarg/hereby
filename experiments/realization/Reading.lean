import Law.Decision
import Normative.Explanation

/-! Relating selected output tuples of an executable model to observations
of a normative system. This module is external to both libraries. -/

namespace Realization
open Law Normative Set

/-- One question associates a signed output tuple with one test at a point.
The same assignment may describe many dates. -/
structure Reading (Q S E N : Type) {A : Type} (X : A → Type) where
  assignment : S → Parameter → Bool
  point : Q → S
  test : Q → Normative.Test S E N X
  output : Q → Atom
  positive : Q → Bool := fun _ ↦ true

namespace Reading

variable {Q S E N A : Type} {X : A → Type} (r : Reading Q S E N X)

def Valid (m : Model) : Prop :=
  (∀ s, m.admissible.eval (r.assignment s) = true) ∧ ∀ i, r.output i ∈ m.outputs

def answers (m : Model) (i : Q) : Bool :=
  m.run (r.assignment (r.point i)) (.cell (r.output i)) == r.positive i

/-- Slicing to the requested ports or compiling to formulas gives the same data. -/
theorem answers_eq (m : Model) (i : Q) (ports : List Wire) (o : Law.Options)
    (h : Wire.cell (r.output i) ∈ ports) :
    let w := r.assignment (r.point i)
    let q := Wire.cell (r.output i)
    r.answers m i = ((m.focus ports o).run w q == r.positive i) ∧
    r.answers m i = ((m.compile q).eval w == r.positive i) := by
  simp [answers, Model.focus_correct _ _ _ _ _ h, Model.correct]

def Agrees (b : Q → Bool) (k : System S E N X) : Prop :=
  ∀ i, r.test i ∈ k.observed (r.point i) ↔ b i = true

/-- Unasked questions contribute to neither side. Conflicting readings
of a single test put that test on both sides. -/
def reports (b : Q → Bool) (v : Bool) (s : S) : Set (Normative.Test S E N X) :=
  {q | ∃ i, r.point i = s ∧ r.test i = q ∧ b i = v}

theorem fits_iff (c : Scheme S E N X) (b : Q → Bool) (k : System S E N X) :
    k ∈ c.fits (r.reports b true) (r.reports b false) ↔ k ∈ c.models ∧ r.Agrees b k := by
  constructor
  · rintro ⟨hk, no, yes⟩
    refine ⟨hk, fun i ↦ ⟨fun h ↦ ?_, fun h ↦ yes _ ⟨i, rfl, rfl, h⟩⟩⟩
    exact Bool.eq_true_of_not_eq_false fun e ↦
      disjoint_left.mp (no _) ⟨i, rfl, rfl, e⟩ h
  · rintro ⟨hk, h⟩
    refine ⟨hk, fun s ↦ disjoint_left.mpr ?_, ?_⟩
    · rintro _ ⟨i, rfl, rfl, e⟩ hi
      exact Bool.false_ne_true (e.symm.trans ((h i).mp hi))
    · rintro _ _ ⟨i, rfl, rfl, e⟩
      exact (h i).mpr e

def Represents (m : Model) (c : Scheme S E N X) : Prop :=
  r.Valid m ∧ ∃ k ∈ c.models, r.Agrees (r.answers m) k

/-- A criterion on the declared outputs and the scheme alone. No system
or choice of live standards occurs on the right. -/
theorem represents_iff (m : Model) (c : Scheme S E N X) :
    r.Represents m c ↔ r.Valid m ∧
      ∀ i, r.answers m i = true →
        ∃ n ∈ c.largest (r.reports (r.answers m) false) (r.point i),
          c.witnesses (r.point i) n (r.test i) := by
  unfold Represents
  simp_rw [← r.fits_iff]
  rw [← Set.nonempty_def, Scheme.exists_iff]
  apply and_congr_right
  intro _
  exact ⟨fun h i hi ↦ h _ _ ⟨i,rfl,rfl,hi⟩,
    by rintro h _ _ ⟨i,rfl,rfl,hi⟩; exact h i hi⟩

end Reading
end Realization
