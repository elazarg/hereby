/-! An independent count of the two-scout possibilities. Clear and
    blocked days have separate two-by-two tables. This file works directly
    with logs, without using the enumeration or the optimizer. -/
namespace Weights.Scouts

structure Log where
  both : Nat
  iraOnly : Nat
  moOnly : Nat
  neither : Nat

/-- Each scout reports clear on k of m days in this state. -/
def Log.fits (l : Log) (m k : Nat) : Prop :=
  l.both + l.iraOnly + l.moOnly + l.neither = m ∧
  l.both + l.iraOnly = k ∧ l.both + l.moOnly = k

theorem overlap (m k j : Nat) :
    (∃ l : Log, l.fits m k ∧ l.both = j) ↔ j ≤ k ∧ 2*k ≤ m+j := by
  constructor
  · rintro ⟨l,⟨total,ira,mo⟩,h⟩
    omega
  · intro h
    refine ⟨⟨j,k-j,k-j,m+j-2*k⟩,?_⟩
    simp [Log.fits]
    omega

/-- Per 15n days, 5n are clear. Each scout is wrong on one fifth
    of each state's days. There is no constraint linking the two logs. -/
def possible (n a b : Nat) : Prop :=
  (∃ l : Log, l.fits (5*n) (4*n) ∧ l.both = a) ∧
  (∃ l : Log, l.fits (10*n) (2*n) ∧ l.both = b)

theorem rectangle (n a b : Nat) :
    possible n a b ↔ 3*n ≤ a ∧ a ≤ 4*n ∧ b ≤ 2*n := by
  rw [possible,overlap,overlap]
  omega

/-- Compare a / (a+b) with three quarters. -/
def passes (strict : Bool) (a b : Nat) : Prop :=
  0 < a+b ∧ (if strict then 3*(a+b) < 4*a else 3*(a+b) ≤ 4*a)

/-- Two possible logs at the same blocked-day count give opposite
    decisions precisely in this interval. At either endpoint strictness
    determines whether the decision is still open. -/
theorem need_clear (strict : Bool) (n b : Nat) :
    (∃ a c, possible n a b ∧ possible n c b ∧ passes strict a b ∧ ¬ passes strict c b) ↔
      (if strict then n ≤ b ∧ 3*b < 4*n else n < b ∧ 3*b ≤ 4*n) := by
  simp only [rectangle,passes]
  constructor
  · rintro ⟨a,c,ha,hc,yes,no⟩
    cases strict <;> simp_all <;> omega
  · intro h
    refine ⟨4*n,3*n,?_⟩
    cases strict <;> simp_all <;> omega

/-- Given the clear-day count and a feasible closed interval [lo,hi]
    for the blocked-day count, both answers remain possible exactly when
    the two endpoints give different answers. -/
theorem need_blocked (strict : Bool) (n a lo hi : Nat)
    (clear : 3*n ≤ a ∧ a ≤ 4*n) (bounds : lo ≤ hi ∧ hi ≤ 2*n) :
    (∃ b d, lo ≤ b ∧ b ≤ hi ∧ lo ≤ d ∧ d ≤ hi ∧
      possible n a b ∧ possible n a d ∧ passes strict a b ∧ ¬ passes strict a d) ↔
      (if strict then 3*lo < a ∧ a ≤ 3*hi else 3*lo ≤ a ∧ a < 3*hi) := by
  simp only [rectangle,passes]
  constructor
  · rintro ⟨b,d,_,_,_,_,_,_,yes,no⟩
    cases strict <;> simp_all <;> omega
  · intro h
    refine ⟨lo,hi,?_⟩
    cases strict <;> simp_all <;> omega

/-- Asking about clear days first never saves a question. -/
theorem clear_alone (strict : Bool) (n a : Nat) (live : 0 < n) (clear : 3*n ≤ a ∧ a ≤ 4*n) :
    possible n a 0 ∧ possible n a (2*n) ∧ passes strict a 0 ∧ ¬ passes strict a (2*n) := by
  simp only [rectangle,passes]
  cases strict <;> simp_all <;> omega

end Weights.Scouts
