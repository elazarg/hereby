/-! Certify a proposed answer function under stated monotonicity assumptions.
    The universe is a finite list. No order laws are needed for the two
    generic implications. Coverage and monotonicity are checked separately. -/
namespace Law.Certification

variable {α : Type} [DecidableEq α]
abbrev OrderOn (α : Type) := α → α → Bool
def monotone (xs : List α) (le : OrderOn α) (f : α → Bool) : Prop :=
  ∀ a ∈ xs, ∀ b ∈ xs, le a b = true → f a = true → f b = true

def boundary (xs : List α) (le : OrderOn α) (f : α → Bool) :=
  xs.filter fun x => xs.all fun y =>
    decide (x = y) || f x != f y || !(if f x then le y x else le x y)

def covers (xs : List α) (le : OrderOn α) (f : α → Bool) (qs : List α) :=
  xs.all fun x => qs.any fun y =>
    (f x == f y) && (if f x then le y x else le x y)

def Determines (xs : List α) (le : OrderOn α) (f : α → Bool) (qs : List α) :=
  ∀ g : α → Bool, monotone xs le g → (∀ x ∈ qs, g x = f x) → ∀ x ∈ xs, g x = f x

omit [DecidableEq α] in
theorem sufficient {xs qs : List α} {le : OrderOn α} {f : α → Bool}
    (inside : qs ⊆ xs) (ok : covers xs le f qs = true) : Determines xs le f qs := by
  intro g mono same x hx
  obtain ⟨y,hy,test⟩ := List.any_eq_true.mp (List.all_eq_true.mp ok x hx)
  simp only [Bool.and_eq_true,beq_iff_eq] at test
  have eq := same y hy
  cases e : f x with
  | true =>
    apply mono y (inside hy) x hx
    · simpa [e] using test.2
    · rw [eq, ← test.1,e]
  | false =>
    cases h : g x with
    | false => rfl
    | true =>
      have := mono x hx y (inside hy) (by simpa [e] using test.2) h
      rw [eq,← test.1,e] at this
      contradiction

def flip (f : α → Bool) (x a : α) := if x = a then !f a else f a

theorem flippable {xs : List α} {le : OrderOn α} {f : α → Bool}
    (mono : monotone xs le f) {x : α} (hx : x ∈ boundary xs le f) :
    monotone xs le (flip f x) := by
  have edge := List.all_eq_true.mp (List.mem_filter.mp hx).2
  intro a ha b hb rel pos
  by_cases xa : x = a
  · subst a
    by_cases xb : x = b
    · rwa [← xb]
    · simp [flip] at pos
      have bound := edge b hb
      simpa [flip,xb,pos,rel] using bound
  · simp [flip,xa] at pos
    by_cases xb : x = b
    · subst b
      have bound := edge a ha
      have yes := mono a ha x hb rel pos
      simp [xa,yes,pos,rel] at bound
    · simpa [flip,xb] using mono a ha b hb rel pos

theorem necessary {xs qs : List α} {le : OrderOn α} {f : α → Bool}
    (mono : monotone xs le f) (ok : Determines xs le f qs) :
    boundary xs le f ⊆ qs := by
  intro x hx
  apply Classical.byContradiction
  intro missing
  have h := ok (flip f x) (flippable mono hx) (by
    intro a ma
    have diff : x ≠ a := by rintro rfl; exact missing ma
    simp [flip,diff]) x (List.mem_filter.mp hx).1
  simp [flip] at h

end Law.Certification
