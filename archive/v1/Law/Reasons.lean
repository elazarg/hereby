import Law.Inquiry

/-! Minimal sets of disputed findings sufficient for one effect, holding all
    fixed inputs constant. Only feed the generator a full ordered Boolean
    table. A separate checker tests each proposed reason against the rows. -/
namespace Law.Reasons
open Inquiry

def matchesAll (facts : Answers) (r : Row) : Bool :=
  facts.all fun p => r.values.contains p

def enough (rs : List Row) (e : Effect) (facts : Answers) : Bool :=
  rs.all fun r => !(matchesAll facts r) || states r e

def checked (rs : List Row) (e : Effect) (facts : Answers) : Bool :=
  rs.any (matchesAll facts) && enough rs e facts &&
    facts.all fun p => !enough rs e (facts.erase p)

/-- Even a proper subset removing several findings at once is insufficient.
    This certificate works on any finite table, including a constrained one. -/
theorem irreducible {rs : List Row} {e : Effect} {facts smaller : Answers}
    (ok : checked rs e facts = true)
    (part : ∀ x ∈ smaller, x ∈ facts)
    (proper : ∃ x ∈ facts, x ∉ smaller) :
    enough rs e smaller = false := by
  obtain ⟨x, hx, missing⟩ := proper
  have lost := List.all_eq_true.mp (Bool.and_eq_true_iff.mp ok).2 x hx
  simp only [Bool.not_eq_true'] at lost
  cases works : enough rs e smaller
  · rfl
  have h' : enough rs e (facts.erase x) = true := by
    apply List.all_eq_true.mpr
    intro r hr
    have row := List.all_eq_true.mp works r hr
    cases hit : matchesAll (facts.erase x) r with
    | false => simp
    | true =>
      have subset : matchesAll smaller r = true := by
        apply List.all_eq_true.mpr
        intro y hy
        have ne : y ≠ x := by rintro rfl; contradiction
        exact List.all_eq_true.mp hit y ((List.mem_erase_of_ne ne).mpr (part y hy))
      simpa [subset] using row
  rw [lost] at h'
  contradiction

/-- Split on the next disputed finding. To omit it, the remaining conditions
    must work on both halves. A reason fixing the finding is redundant if
    some reason from that intersection already suffices. -/
private def generate : List String → List Bool → List Answers
  | [], bs => if bs == [true] then [[]] else []
  | key :: keys, bs => Id.run do
    if !(bs.any id) then return []
    if bs.all id then return [[]]
    let n := bs.length / 2
    let l := bs.take n
    let r := bs.drop n
    if l == r then return generate keys l
    let shared := generate keys (List.zipWith (· && ·) l r)
    let needed := fun (a : Answers) => !shared.any (fun s => s.all (a.contains ·))
    let left := (generate keys l).filter needed
    let right := (generate keys r).filter needed
    return shared ++ left.map ((key,false) :: ·) ++ right.map ((key,true) :: ·)

/-- Rebuild the full cube in the order used by Inquiry. Validate each result
    against the original rows and require coverage of every supporting row. -/
def explainSupport (keys : List String) (rs : List Row) (e : Effect) :
    Except String (List Answers) := do
  if keys.length > 12 || keys.eraseDups != keys then throw "bad dispute list"
  if rs.map Row.values != completions keys then throw "expected ordered, complete alternatives"
  let answers := generate keys (rs.map (states · e))
  unless answers.all (checked rs e) do throw "reason failed validation"
  unless rs.all (fun r => states r e == answers.any (matchesAll · r)) do
    throw "reasons failed to cover support"
  return answers

def render (facts : Answers) : String :=
  if facts.isEmpty then "Fixed findings suffice."
  else String.intercalate " AND " (facts.map fun (k,v) => yesNo v ++ " " ++ Draft.quote k)

end Law.Reasons
