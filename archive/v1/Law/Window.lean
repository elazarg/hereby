import Law.Fields

/-! Bounded absence in a partially observed register.
    Positions refer to the close of numbered periods. A coverage assertion
    concerns this event predicate and key, including its classification. -/
namespace Law.Window

def matchIn (lo hi : Nat) (ts : List Nat) :=
  ts.any fun t => decide (lo ≤ t ∧ t ≤ hi)

def absent (lo hi through : Nat) (ts : List Nat) :=
  !matchIn lo hi ts && decide (hi ≤ through)

/-- Observations are sound. The supplier promises that the prefix is exhaustive.
    A completion may add arbitrary entries beyond the attested prefix. -/
def Completes (through : Nat) (seen actual : List Nat) : Prop :=
  (∀ t ∈ seen, t ∈ actual) ∧ (∀ t ∈ actual, t ≤ through → t ∈ seen)

/-- The cutoff is needed even if no matching event has been observed.
    The adversary can add a witness exactly at the right endpoint. -/
theorem absent_iff (lo hi through : Nat) (ts : List Nat) (order : lo ≤ hi) :
    absent lo hi through ts = true ↔
    ∀ actual, Completes through ts actual → matchIn lo hi actual = false := by
  simp only [absent, matchIn, Bool.and_eq_true, Bool.not_eq_true', decide_eq_true_eq,
    List.any_eq_false]
  constructor
  · rintro ⟨neg,covered⟩ actual ⟨_,closed⟩ t mem bounds
    exact neg t (closed t mem (Nat.le_trans bounds.2 covered)) bounds
  · intro all
    refine ⟨all ts ⟨fun _ h => h,fun _ h _ => h⟩,?_⟩
    apply Classical.byContradiction
    intro gap
    have h : Completes through ts (hi :: ts) := by
      refine ⟨fun _ m => List.mem_cons_of_mem _ m,?_⟩
      intro t mem le
      rcases List.mem_cons.mp mem with rfl | m
      · exact False.elim (gap le)
      · exact m
    exact all (hi :: ts) h hi (by simp) ⟨order,Nat.le_refl _⟩

inductive Mode where
  | atExpiry
  | soFar
  deriving DecidableEq, Repr

inductive Status where
  | beforeStart | waiting | observed | gap | applies
  deriving Repr, DecidableEq

def Status.text : Status → String
  | .beforeStart => "period has not begun"
  | .waiting => "period still open"
  | .observed => "matching event recorded"
  | .gap => "coverage insufficient"
  | .applies => "absence established"

def assess (mode : Mode) (lo hi now through : Nat) (ts : List Nat) : Status :=
  let stop := min now hi
  if now < lo then .beforeStart
  else if matchIn lo stop ts then .observed
  else if mode == .atExpiry && now < hi then .waiting
  else if absent lo stop through ts then .applies
  else .gap

theorem no_conflict (mode : Mode) (lo hi now through : Nat) (ts : List Nat)
    (present : matchIn lo (min now hi) ts = true) :
    assess mode lo hi now through ts ≠ .applies := by
  simp [assess,present]
  split <;> decide

theorem waiting (lo hi now through : Nat) (ts : List Nat) (early : now < hi) :
    assess .atExpiry lo hi now through ts ≠ .applies := by
  simp [assess,early]
  split <;> try decide
  split <;> decide

end Law.Window
