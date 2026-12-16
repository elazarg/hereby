import Law.Coverage

/-! Evidence for one tuple and finite decisions about groups of tuples.
    Both rule producers and top-level questions use these operations. -/
namespace Law.Book
open Law.Rel

inductive Answer where
  | supported (grounds : List Hit)
  | absent
  | uncovered (missing : List (Option Atom))
  | pending
  deriving Repr, DecidableEq

def Coverage.required (policy : Coverage.Policy) (target : Atom) :=
  (policy.filter (·.subject.name == target.name)).map (·.instantiate target)

def Answer.classify (policy : Coverage.Policy) (target : Atom)
    (hits : List Hit) (shared : List Atom := []) : Answer :=
  let grounds := hits.filter (·.conclusion == target)
  if !grounds.isEmpty then .supported grounds else
  let available := shared ++ hits.map Hit.conclusion
  let required := Coverage.required policy target
  let missing := required.filter (fun gate => !(gate.any available.contains))
  if missing.isEmpty then .absent else .uncovered missing

/-- A settled negative answer requires a concrete, supported guard at
    every required key. A lost key cannot meet this condition. -/
theorem Answer.absent_requires_coverage {policy : Coverage.Policy} {target : Atom}
    {hits : List Hit} {shared : List Atom}
    (answer : classify policy target hits shared = .absent)
    (r : Coverage.Requirement) (hr : r ∈ policy) (same : r.subject.name = target.name) :
    ∃ g, r.instantiate target = some g ∧ g ∈ shared ++ hits.map Hit.conclusion := by
  simp only [classify] at answer
  split at answer
  · contradiction
  split at answer
  next h =>
    unfold Coverage.required at h
    have ok := List.filter_eq_nil_iff.mp (List.isEmpty_iff.mp h) (r.instantiate target)
      (List.mem_map.mpr ⟨r,List.mem_filter.mpr ⟨hr,beq_iff_eq.mpr same⟩,rfl⟩)
    cases e : r.instantiate target <;> simp [e] at ok ⊢
    grind
  next => contradiction

/-- A witness settles existence even when another candidate is open.
    Keep all grounds and deduplicate missing keys, never the grounds. -/
def Answer.either : Answer → Answer → Answer
  | .supported xs, .supported ys => .supported (xs ++ ys)
  | .supported xs, _ | _, .supported xs => .supported xs
  | .pending, _ | _, .pending => .pending
  | .uncovered xs, .uncovered ys => .uncovered (xs ++ ys).eraseDups
  | .uncovered xs, _ | _, .uncovered xs => .uncovered xs
  | .absent, .absent => .absent

structure Candidate where
  member : Atom
  membership : List Hit
  target : Atom
  required : List (Option Atom)
  answer : Answer
  deriving Repr, DecidableEq

def Candidate.any (xs : List Candidate) : Answer :=
  xs.foldr (fun x rest => x.answer.either rest) .absent

theorem Candidate.any_absent (xs : List Candidate) :
    Candidate.any xs = .absent ↔ ∀ x ∈ xs, x.answer = .absent := by
  have step (a b : Answer) : a.either b = .absent ↔ a = .absent ∧ b = .absent := by
    cases a <;> cases b <;> simp [Answer.either]
  induction xs with
  | nil => simp [Candidate.any]
  | cons x xs ih =>
    change x.answer.either (Candidate.any xs) = .absent ↔ _
    simp [step,ih]

theorem Candidate.any_supported (xs : List Candidate) :
    (∃ hs, Candidate.any xs = .supported hs) ↔
      ∃ x ∈ xs, ∃ hs, x.answer = .supported hs := by
  have step (a b : Answer) : (∃ hs, a.either b = .supported hs) ↔
      (∃ hs, a = .supported hs) ∨ (∃ hs, b = .supported hs) := by
    cases a <;> cases b <;> simp [Answer.either]
  induction xs with
  | nil => simp [Candidate.any]
  | cons x xs ih =>
    change (∃ hs, x.answer.either (Candidate.any xs) = .supported hs) ↔ _
    simp only [step,ih]
    simp

inductive Verdict where
  | yes | no | unresolved | pending
  deriving DecidableEq, Repr

def Answer.verdict : Answer → Verdict
  | .supported _ => .yes
  | .absent => .no
  | .uncovered _ => .unresolved
  | .pending => .pending

inductive Quantifier where
  | any | every | nonemptyEvery | majority
  | count (op : Bound) (n : Nat)
  deriving DecidableEq, Repr

def Quantifier.ofScope : Law.Across.Scope → Quantifier
  | .some => .any
  | .every => .every
  | .majority => .majority

/-- Every question reduces to one ordinary count comparison. -/
def Quantifier.bound (n : Nat) : Quantifier → Bound × Nat
  | .any => (.atLeast,1)
  | .every => (.equal,n)
  | .nonemptyEvery => (.atLeast,max 1 n)
  | .majority => (.above,n / 2)
  | .count op k => (op,k)

structure Tally where
  total : Nat
  lower : Nat
  upper : Nat
  deriving DecidableEq, Repr

def Tally.ofVotes (xs : List Verdict) : Tally :=
  ⟨xs.length,xs.count .yes,xs.length - xs.count .no⟩

def Tally.decide (t : Tally) (q : Quantifier) : Verdict :=
  let (op,k) := q.bound t.total
  let lower := op.test t.lower k
  let upper := op.test t.upper k
  if lower && upper then .yes
  else if lower || upper || (op == .equal && t.lower < k && k < t.upper) then .unresolved
  else .no

/-- All refinements inside these bounds agree with a decisive answer,
    even if the remaining unknowns are correlated. -/
theorem Tally.sound (t : Tally) (q : Quantifier) (k : Nat)
    (low : t.lower ≤ k) (high : k ≤ t.upper) :
    let (op,n) := q.bound t.total
    (t.decide q = .yes → op.test k n = true) ∧
    (t.decide q = .no → op.test k n = false) := by
  unfold decide
  cases q.bound t.total with
  | mk op n =>
    cases op <;> simp [Bound.test] <;> (repeat' split) <;> simp_all <;> omega

/-- A completion keeps positive and negative answers fixed. -/
def Refines : List Verdict → List Bool → Prop
  | [], [] => True
  | .yes :: xs, true :: bs | .no :: xs, false :: bs
  | .unresolved :: xs, _ :: bs => Refines xs bs
  | _, _ => False

theorem Tally.bounds {xs : List Verdict} {bs : List Bool} (h : Refines xs bs) :
    (ofVotes xs).lower ≤ bs.count true ∧ bs.count true ≤ (ofVotes xs).upper ∧
    bs.length = (ofVotes xs).total := by
  simp only [ofVotes]
  induction xs generalizing bs with
  | nil => cases bs <;> simp_all [Refines]
  | cons x xs ih =>
    cases bs with
    | nil => simp [Refines] at h
    | cons b bs =>
      have hc := List.count_le_length (a := Verdict.no) (l := xs)
      cases x <;> cases b <;> simp [Refines] at h <;>
        specialize ih h <;> simp <;> omega

/-- None is a blocked population. Some [] is a certified empty one. -/
def tally (members : Option (List Verdict)) : Option Tally := do
  let xs ← members
  guard (!xs.contains .pending)
  return Tally.ofVotes xs

def Quantifier.evaluate (q : Quantifier) (t : Option Tally) : Verdict :=
  (t.map (·.decide q)).getD .pending

def Quantifier.text : Quantifier → String
  | .any => "any"
  | .every => "every"
  | .nonemptyEvery => "nonempty and every"
  | .majority => "majority"
  | .count op k => op.countText k

def Quantifier.parse (s : String) : Except String Quantifier := do
  match s with
  | "any" => return .any
  | "every" => return .every
  | "nonempty and every" => return .nonemptyEvery
  | "majority" => return .majority
  | _ =>
    let some (op,k) := Bound.parseCount? s | throw "expected a roster quantifier"
    return .count op k

/-- Enumerate distinct members while retaining all membership and test grounds. -/
def Candidate.collect (policy : Coverage.Policy) (roster : Atom) (test : String)
    (fixed : Env) (hits : List Hit) (shared : List Atom := []) : List Candidate :=
  (Layers.tuples hits).filterMap fun item => do
    guard (item.name == roster.name && fixed.all (roster.args.zip item.args).contains)
    let target := {item with name := test}
    return ⟨item,hits.filter (·.conclusion == item),target,Coverage.required policy target,
      Answer.classify policy target hits shared⟩

def Candidate.tally (members : Option (List Candidate)) :=
  Book.tally (members.map (·.map (fun m => m.answer.verdict)))

end Law.Book
