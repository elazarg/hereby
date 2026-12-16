import Law.Query

/-! Finite questions over a complete roster or the readings of one book.
    Each member contributes once. A missing certificate leaves its test
    open. A pending stage blocks the family before counting. -/
namespace Law.Book
open Law.Rel

def SearchResult.tally (r : SearchResult) := Candidate.tally r.members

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
