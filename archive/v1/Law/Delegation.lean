/-! A single transferable opportunity. The principal remains the beneficiary.
    This is a candidate semantics for a fictional filing service. -/
namespace Law.Delegation

abbrev Person := Nat
inductive Event where
  | grant (principal holder : Person)
  | delegate (actor next : Person)
  | revoke (actor : Person)
  | exercise (actor : Person)
  deriving Repr, DecidableEq

inductive Status where
  | vacant
  | active (principal holder : Person)
  | used
  deriving Repr, DecidableEq

inductive Result where
  | changed
  | refused
  | exercisedFor (beneficiary : Person)
  deriving Repr, DecidableEq

open Status Event Result

def step (s : Status) (e : Event) : Status × Result :=
  match s, e with
  | vacant, grant a h => (active a h, changed)
  | active a h, delegate x y => if x == h then (active a y, changed) else (s, refused)
  | active a _, revoke x => if x == a then (vacant, changed) else (s, refused)
  | active a h, exercise x => if x == h then (used, exercisedFor a) else (s, refused)
  | _, _ => (s, refused)

def position (log : List Event) := log.foldl (fun s e => (step s e).1) vacant

def replies : Status → List Event → List Result
  | _, [] => []
  | s, e :: more => (step s e).2 :: replies (step s e).1 more

theorem refused_preserves {s : Status} {e : Event} (h : (step s e).2 = refused) :
    (step s e).1 = s := by
  cases s <;> cases e <;> simp [step] at *
  all_goals split <;> simp_all

theorem after_use (e : Event) : step used e = (used,refused) := by cases e <;> rfl

/-- One possible next response distinguishes every pair of different states. -/
theorem separate (s t : Status) (h : ∀ e, (step s e).2 = (step t e).2) : s = t := by
  have start := h (grant 0 0)
  cases s <;> cases t <;> try rfl
  all_goals try contradiction
  case active.active a b c d =>
    have test := h (exercise b)
    by_cases eq : b = d
    · subst d
      simp [step] at test
      rw [test]
    · simp [step, eq] at test
  case active.used a b => have test := h (exercise b); simp [step] at test
  case used.active a b => have test := h (exercise b); simp [step] at test

/-- Characterization is relative to this menu and observation of the replies,
    including the beneficiary on success. It does not include a power to audit. -/
theorem exact (xs ys : List Event) :
    position xs = position ys ↔
      ∀ more, replies (position xs) more = replies (position ys) more := by
  constructor
  · intro eq m
    rw [eq]
  · intro h
    apply separate
    intro e
    exact (List.cons.inj (h [e])).1

theorem holder_matters :
    replies vacant [grant 1 2] = replies vacant [grant 1 3] ∧
    replies (position [grant 1 2]) [exercise 2] ≠
      replies (position [grant 1 3]) [exercise 2] := by decide +kernel

theorem beneficiary_matters :
    replies vacant [grant 1 2] = replies vacant [grant 3 2] ∧
    replies (position [grant 1 2]) [exercise 2] ≠
      replies (position [grant 3 2]) [exercise 2] := by decide +kernel

/-- A later audit of the delegation chain can distinguish these histories.
    So can a person who received notice of the original grant. -/
theorem audit_gap :
    let left := [grant 1 2, delegate 2 3]
    let right := [grant 1 4, delegate 4 3]
    position left = position right ∧ replies vacant left = replies vacant right ∧
    left.head? ≠ right.head? := by decide +kernel

end Law.Delegation
