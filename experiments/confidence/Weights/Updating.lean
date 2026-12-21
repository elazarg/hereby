/-! When does learning a fact never lower confidence in a conclusion?
    These statements are about predicates on any type of admissible
    records. Lists with repetitions stand for finite rational priors. -/
namespace Weights.Updating
noncomputable section
open Classical

variable {Ω : Type}

def count (p : Ω → Prop) : List Ω → Nat
  | [] => 0
  | x :: xs => (if p x then 1 else 0) + count p xs

private theorem bounded (p : Ω → Prop) (xs : List Ω) : count p xs ≤ xs.length := by
  induction xs with
  | nil => simp [count]
  | cons x xs ih =>
    rw [count,List.length_cons]
    split <;> omega

private theorem mono {p q : Ω → Prop} (h : ∀ x, p x → q x) (xs : List Ω) :
    count p xs ≤ count q xs := by
  induction xs with
  | nil => simp [count]
  | cons x xs ih =>
    rw [count,count]
    by_cases hp : p x
    · simp [hp,h x hp,ih]
    · simp [hp]; split <;> omega

/-- For every prior giving e positive mass, P(c) ≤ P(c | e). -/
def Helpful (e c : Ω → Prop) : Prop :=
  ∀ xs, 0 < count e xs →
    count c xs * count e xs ≤ count (fun x => e x ∧ c x) xs * xs.length

/-- Without any assumption on dependence, learning e is always weakly
    favorable precisely when e is sufficient or necessary for c. -/
theorem helpful_iff (e c : Ω → Prop) :
    Helpful e c ↔ (∀ x, e x → c x) ∨ (∀ x, c x → e x) := by
  constructor
  · intro h
    by_cases enough : ∀ x, e x → c x
    · exact .inl enough
    obtain ⟨x,hx⟩ := Classical.not_forall.mp enough
    have ex : e x := Classical.byContradiction fun no => hx fun yes => False.elim (no yes)
    have nc : ¬c x := fun yes => hx fun _ => yes
    refine .inr fun y cy => Classical.byContradiction fun ne => ?_
    have bad := h [x,y] (by simp [count,ex,ne])
    simp [count,ex,nc,cy,ne] at bad
  · rintro (enough | needed) xs _
    · have eq : (fun x => e x ∧ c x) = e :=
        funext fun x => propext ⟨And.left,fun h => ⟨h,enough x h⟩⟩
      rw [eq,Nat.mul_comm (count c xs)]
      exact Nat.mul_le_mul_left _ (bounded c xs)
    · have eq : (fun x => e x ∧ c x) = c :=
        funext fun x => propext ⟨And.right,fun h => ⟨needed x h,h⟩⟩
      rw [eq]
      exact Nat.mul_le_mul_left _ (bounded e xs)

/-- The observed finding is independent of the whole remaining context.
    Its odds are m to n. The distribution on contexts may be arbitrary.
    Both sides have been multiplied by (m+n) times the context mass. -/
def HelpfulApart (c : Bool → Ω → Prop) : Prop :=
  ∀ xs : List Ω, xs ≠ [] → ∀ m n : Nat, 0 < m →
    m * count (c true) xs + n * count (c false) xs ≤ (m+n) * count (c true) xs

/-- With that independence assumption the exact test is monotonicity
    in one finding. A single context witnessing a reversal suffices. -/
theorem apart_iff (c : Bool → Ω → Prop) :
    HelpfulApart c ↔ ∀ x, c false x → c true x := by
  constructor
  · intro h x before
    apply Classical.byContradiction
    intro after
    have bad := h [x] (by simp) 1 1 (by decide)
    simp [count,before,after] at bad
  · intro up xs _ m n _
    rw [Nat.add_mul]
    exact Nat.add_le_add_left (Nat.mul_le_mul_left _ (mono up xs)) _

end
end Weights.Updating
