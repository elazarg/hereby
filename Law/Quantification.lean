import Law.Query

/-! Finite questions over a complete roster or the readings of one book.
    Each member contributes once. A missing certificate leaves its test
    open. A pending stage blocks the family before counting. -/
namespace Law.Book
open Law.Rel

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

def SearchResult.tally (r : SearchResult) :=
  Book.tally (r.members.map (·.map (fun m => m.answer.verdict)))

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

inductive Probe where
  | ground (target : Atom)
  | roster (quantifier : Quantifier) (search : Search)
  deriving DecidableEq, Repr

structure Question where
  scope : Option Law.Across.Scope
  probe : Probe
  deriving DecidableEq, Repr

def Question.parse (s : String) : Except String Question := do
  let modes : List (Option Law.Across.Scope) := [some .every,some .some,some .majority,none]
  let some scope := modes.find? (fun m => s.startsWith (modality m)) | throw "invalid scope"
  let rest := (s.dropPrefix (modality scope)).toString
  if let some a := signature? rest then return ⟨scope,.ground a⟩
  let word := (rest.takeWhile (· != '"')).toString
  unless word.endsWith " " do throw "expected a ground result or a quantified question"
  let q ← Quantifier.parse (word.dropSuffix " ").toString
  let search ← Search.body (rest.dropPrefix word).toString
  return ⟨scope,.roster q search⟩

inductive Answers where
  | ground (rows : List (Option Nat × Answer))
  | roster (q : Quantifier) (rows : List SearchResult)

def Answers.votes : Answers → List (Option Nat × Verdict)
  | .ground rows => rows.map fun (i,a) => (i,a.verdict)
  | .roster q rows => rows.map fun r => (r.index,q.evaluate r.tally)

structure Response where
  answers : Answers
  across : Option (Law.Across.Scope × Option Tally)

def Certified.ask {catalog} (d : Certified catalog) (q : Question) (cut : Option Cutoff := none) :
    Except String Response := do
  let answers ← match q.probe with
    | .ground a => pure (Answers.ground (← d.query a cut))
    | .roster k search => pure (Answers.roster k (← d.roster search cut))
  let some scope := q.scope | return ⟨answers,none⟩
  if scope == .majority && d.source.readings.isEmpty then
    throw "majority requires an explicit list of readings"
  let votes := answers.votes
  if votes.any (·.1.isNone) then throw "expected a per-reading question"
  return ⟨answers,some (scope,tally (some (votes.map Prod.snd)))⟩

end Law.Book
