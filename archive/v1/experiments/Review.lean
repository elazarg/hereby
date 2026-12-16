import PensionProbe

/-!
A counterexample and a sufficient summary for the pension model in FRAMEWORKS.md.
The only edit adds eligible children to one record. The policy, earnings parameter,
rounding, deferral and other input facts stay fixed. Amounts are in 10⁻⁷ ILS.
-/

open IlLaw.OldAge IlLaw.OldAge.Impact PensionProbe

namespace PensionReview

def addChildren (f : Facts) (n : Nat) : Facts :=
  { f with children := f.children + n }

/-- Every admissible question for this experiment. -/
def answer (q : Policy) (f : Facts) (n : Nat) (sp ch : Bool) : Nat :=
  splitAmount sp ch q (addChildren f n)

def bill := pr402 high2026 false
def a : Facts := ⟨false, false, 0, 22, 5⟩
def b : Facts := ⟨false, false, 0, 25, 4⟩

theorem sameBefore (sp ch : Bool) :
    answer bill a 0 sp ch = 61956000000 ∧ answer bill b 0 sp ch = 61956000000 := by
  cases sp <;> cases ch <;> decide +kernel

theorem afterCorrection :
    answer bill a 1 true true = 85744800000 ∧
    answer bill b 1 true true = 86736000000 ∧
    answer bill a 1 true false = 78476000000 ∧
    answer bill b 1 true false = 78476000000 := by decide +kernel

/-- Even all four original answers together cannot implement this correction. -/
theorem cannotCorrect :
    ¬ ∃ update : (Bool → Bool → Nat) → Nat, ∀ f,
        update (answer bill f 0) = answer bill f 1 true true := by
  rintro ⟨update, correct⟩
  have same : answer bill a 0 = answer bill b 0 :=
    funext fun sp => funext fun ch => (sameBefore sp ch).1.trans (sameBefore sp ch).2.symm
  have h := congrArg update same
  rw [correct, correct, afterCorrection.1, afterCorrection.2.1] at h
  contradiction

/-- The base includes the supplements but excludes seniority on them.
    The two bonuses capture only the increase attributable to seniority. -/
structure Breakdown where
  base : Nat
  spouseBonus : Nat
  childBonus : Nat
  deriving DecidableEq

def Breakdown.read (r : Breakdown) (sp ch : Bool) : Nat :=
  r.base + (if sp then r.spouseBonus else 0) + (if ch then r.childBonus else 0)

def factor (q : Policy) (f : Facts) := min (2 * f.insuredYears) q.cap * 100
def unit (q : Policy) := roundBase (q.child * q.base)

def breakdown (q : Policy) (f : Facts) : Breakdown where
  base := monthlyWith false q f
  spouseBonus := (if f.spouse then roundBase (q.spouse * q.base) else 0) * factor q f
  childBonus := min f.children 2 * unit q * factor q f

theorem read_correct (q : Policy) (f : Facts) (sp ch : Bool) :
    (breakdown q f).read sp ch = splitAmount sp ch q f := by
  cases sp <;> cases ch <;>
    simp [breakdown, Breakdown.read, factor, unit, splitAmount, selected,
          Nat.add_mul, Nat.add_assoc]

theorem Breakdown.ext_read {r s : Breakdown}
    (h : ∀ sp ch, r.read sp ch = s.read sp ch) : r = s := by
  have b := h false false
  have p := h true false
  have c := h false true
  cases r
  cases s
  simp [read] at b p c
  congr <;> omega

/-- A count of unused positions and the bonus per additional eligible child.
    At the cap we record zero for the bonus because no future addition earns it. -/
structure Record where
  now : Breakdown
  room : Nat
  nextBonus : Nat
  deriving DecidableEq

def record (q : Policy) (f : Facts) : Record where
  now := breakdown q f
  room := 2 - f.children
  nextBonus := if f.children < 2 then unit q * factor q f else 0

/-- A review needs only the record, the fixed policy and the submitted edit. -/
def Record.add (r : Record) (q : Policy) (n : Nat) : Record :=
  let k := min n r.room
  { now := { r.now with
      base := r.now.base + k * unit q * 10000
      childBonus := r.now.childBonus + k * r.nextBonus }
    room := r.room - n
    nextBonus := if n < r.room then r.nextBonus else 0 }

theorem add_correct (q : Policy) (f : Facts) (n : Nat) :
    (record q f).add q n = record q (addChildren f n) := by
  have count : min (f.children + n) 2 = min f.children 2 + min n (2 - f.children) := by
    omega
  have slots : 2 - f.children - n = 2 - (f.children + n) := by omega
  have live : n < 2 - f.children ↔ f.children + n < 2 := by omega
  simp only [Record.add, record, breakdown, addChildren, monthlyWith, dependants,
    deferral, factor, unit, Bool.false_eq_true, ite_false, slots, live, count]
  by_cases h : f.children < 2
  · simp [h, Nat.add_mul, Nat.mul_assoc, Nat.add_assoc]
    exact ⟨⟨rfl, rfl⟩, rfl⟩
  · have full : 2 - f.children = 0 := by omega
    have stop : ¬ f.children + n < 2 := by omega
    simp [full, stop, h]
    exact ⟨rfl, rfl⟩

theorem review (q : Policy) (f : Facts) (n : Nat) (sp ch : Bool) :
    ((record q f).add q n).now.read sp ch = answer q f n sp ch := by
  rw [add_correct]
  exact read_correct _ _ _ _

/-- For a positive child component, three counts (zero, one and two additions)
    and the four readings suffice to test equality of the records. -/
theorem record_iff_three_counts (q : Policy) (positive : 0 < unit q) (f g : Facts) :
    record q f = record q g ↔ ∀ n, n ≤ 2 → ∀ sp ch,
      answer q f n sp ch = answer q g n sp ch := by
  constructor
  · intro same n _ sp ch
    rw [← review, ← review, same]
  · intro same
    have now : (record q f).now = (record q g).now :=
      Breakdown.ext_read (fun sp ch => by
        change (breakdown q f).read sp ch = (breakdown q g).read sp ch
        rw [read_correct, read_correct]
        exact same 0 (by decide) sp ch)
    have later (n : Nat) (hn : n ≤ 2) :
        ((record q f).add q n).now = ((record q g).add q n).now := by
      apply Breakdown.ext_read
      intro sp ch
      rw [review, review, same n hn]
    have base := congrArg Breakdown.base (later 2 (by decide))
    have lt (x : Facts) : min 2 (record q x).room = (record q x).room := by
      simp only [record]
      omega
    simp only [Record.add, now, lt, Nat.add_right_inj] at base
    have slots : (record q f).room = (record q g).room :=
      Nat.eq_of_mul_eq_mul_right positive
        (Nat.eq_of_mul_eq_mul_right (by decide : 0 < 10000) base)
    have bonus := congrArg Breakdown.childBonus (later 1 (by decide))
    simp only [Record.add, now, slots, Nat.add_right_inj] at bonus
    have rate : (record q f).nextBonus = (record q g).nextBonus := by
      by_cases full : (record q g).room = 0
      · have closed (x : Facts) (hx : (record q x).room = 0) :
            (record q x).nextBonus = 0 := by
          simp only [record] at hx ⊢
          have h : ¬ x.children < 2 := by omega
          simp [h]
        rw [closed f (slots.trans full), closed g full]
      · have one : min 1 (record q g).room = 1 := by omega
        simpa only [one, Nat.one_mul] using bonus
    have pack (r : Record) : Record.mk r.now r.room r.nextBonus = r := rfl
    calc
      _ = _ := (pack (record q f)).symm
      _ = record q g := by rw [now, slots, rate]

theorem billPositive : 0 < unit bill := by decide +kernel

theorem exact_record (q : Policy) (positive : 0 < unit q) (f g : Facts) :
    record q f = record q g ↔ ∀ n sp ch, answer q f n sp ch = answer q g n sp ch := by
  constructor
  · intro same n sp ch
    rw [← review, ← review, same]
  · intro same
    exact (record_iff_three_counts q positive f g).mpr (fun n _ => same n)

/-- A change in the allowed edits breaks this exact summary. -/
def removeOne (f : Facts) : Facts := { f with children := f.children - 1 }

theorem cannotRemove :
    let two := addChildren b 2
    let three := addChildren b 3
    record bill two = record bill three ∧
    answer bill (removeOne two) 0 true true = 86736000000 ∧
    answer bill (removeOne three) 0 true true = 111516000000 := by decide +kernel

/-- Keep the count before capping it, and a reusable calculation for zero children. -/
def setCount (f : Facts) (n : Nat) : Facts := { f with children := n }

def revisionRecord (q : Policy) (f : Facts) :=
  (f.children, record q (setCount f 0))

def correct (f : Facts) (remove insert : Nat) :=
  setCount f (f.children - remove + insert)

/-- Update the record without requiring the original household. -/
def revise (r : Nat × Record) (remove insert : Nat) : Nat × Record :=
  (r.1 - remove + insert, r.2)

theorem revise_correct (q : Policy) (f : Facts) (remove insert : Nat) :
    revise (revisionRecord q f) remove insert = revisionRecord q (correct f remove insert) :=
  rfl

theorem revised_read (q : Policy) (f : Facts) (sp ch : Bool) :
    let r := revisionRecord q f
    (r.2.add q r.1).now.read sp ch = splitAmount sp ch q f := by
  change ((record q (setCount f 0)).add q f.children).now.read sp ch = _
  rw [review]
  simp [answer, addChildren, setCount]

theorem exact_revisionRecord (q : Policy) (positive : 0 < unit q) (f g : Facts) :
    revisionRecord q f = revisionRecord q g ↔
    ∀ remove insert sp ch, splitAmount sp ch q (correct f remove insert) =
      splitAmount sp ch q (correct g remove insert) := by
  constructor
  · intro eq remove insert sp ch
    have r := congrArg (fun x => revise x remove insert) eq
    simp only [revise_correct] at r
    rw [← revised_read, ← revised_read, r]
  · intro same
    have all (remove : Nat) :
        record q (correct f remove 0) = record q (correct g remove 0) :=
      (exact_record q positive _ _).mpr (fun n sp ch => same remove n sp ch)
    have count : f.children = g.children := by
      have left := congrArg Record.room (all f.children)
      have right := congrArg Record.room (all g.children)
      simp only [record, correct, setCount] at left right
      omega
    have zero := all f.children
    simp only [correct, count, Nat.sub_self, Nat.zero_add] at zero
    exact Prod.ext count zero

end PensionReview
