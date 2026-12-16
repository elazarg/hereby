import Law.Inquiry
import Law.Delegation

namespace HeldOut
open Law Law.Inquiry

def require (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def get (v : Except String α) : IO α :=
  match v with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def dir := "trials/03/"

def read (file : String) : IO Draft.Document := do
  let s ← IO.FS.readFile (dir ++ file ++ ".law")
  let d ← get (Draft.load s)
  require (s == Draft.printLines d.lines ++ "\n") "file did not round-trip"
  let some recovered := Draft.readLines (Draft.printLines d.lines)
    | throw (IO.userError "failed named reader")
  require (recovered == d.lines.map Subtype.val) "source tree mismatch"
  require ((get? (Draft.compile recovered)) == some d.book) "book mismatch"
  require (English.read? (English.render d.book) == some d.book) "expanded grammar mismatch"
  return d
where
  get? : Except String Book → Option Book
    | .ok a => some a
    | .error _ => none

def foundation : Effect :=
  ⟨"the record",.countsAs,"excepted from the hearsay exclusion under this paragraph"⟩
def reading : Effect := ⟨"the record",.may,"be read into evidence"⟩
def exhibit : Effect := ⟨"the court",.mustNot,"receive the record as an exhibit"⟩

def questions := [
  "the witness once knew the matter",
  "the witness can now testify fully and accurately from memory",
  "the witness made this record",
  "the matter was fresh in memory at making",
  "the witness adopted this record",
  "the matter was fresh in memory at adoption",
  "the record faithfully reflects the witness's knowledge",
  "the court admitted the record under paragraph 5",
  "an adverse party offered the record as an exhibit",
  "the witness supplied written confirmation",
  "the declarant is available"]

/-- Reference calculation. Each event supplies its own memory classification.
    When an event did not happen its classification is immaterial. -/
def reference (m : Nat) (edit : Bool) : List Effect := Id.run do
  let bit := m.testBit
  let events : List (String × Bool) :=
    (if bit 2 then [("making",bit 3)] else []) ++
    (if bit 4 then [("adoption",bit 5)] else [])
  let mut effects := []
  if bit 0 && !bit 1 && bit 6 && events.any Prod.snd && (!edit || bit 9) then
    effects := [foundation]
  if bit 7 then
    effects := effects ++ [reading]
    if !bit 8 then effects := effects ++ [exhibit]
  return effects

def results (b : Book) (w : World) : IO (List Effect) := do
  return (← get (support b w)).map Rule.effect

def metrics (s : String) : Nat × Nat :=
  let lines := s.splitOn "\n"
  (lines.length, lines.foldl (fun n line =>
    max n (line.length - line.trimAsciiStart.toString.length)) 0)

def evidence : IO Unit := do
  let original ← read "recollection"
  let edit ← read "amended"
  let split ← read "split"
  let mut changed := 0
  let mut qualified := 0
  let mut onMaking := 0
  let mut onAdoption := 0
  for m in [0:2048] do
    let values := questions.zipIdx.map fun (q,i) => (q, m.testBit i)
    let w : World := {judge := fun q => values.lookup q}
    let a ← results original.book w
    let b ← results edit.book w
    let c ← results split.book w
    require (a == reference m false && b == reference m true && c == a) s!"mask {m}"
    if a.contains foundation then qualified := qualified + 1
    if a != b then
      changed := changed+1
      require (a == foundation :: b && !m.testBit 9) "edit changed another effect"
      if !m.testBit 4 then onMaking := onMaking+1
      if !m.testBit 2 then onAdoption := onAdoption+1
  require (onMaking > 0 && onAdoption > 0) "missing edit contrast"
  let f ← get (parse (← IO.FS.readFile (dir ++ "recollection.case")))
  let a ← get (rows original.book f)
  let b ← get (rows split.book f)
  let amended ← get (rows edit.book f)
  require (verdict a foundation == some .always && verdict b foundation == some .always &&
    !(common a foundation).isEmpty && (common b foundation).isEmpty) "split did not distinguish routes"
  require (verdict a exhibit == some .varies && verdict (a.filter (follows f.defaults)) exhibit ==
    some .always && verdict a exhibit == some .varies) "procedure"
  require ((pivot a f.disputed exhibit 1).isSome && (pivot a f.disputed exhibit 0).isNone &&
    (pivot amended f.disputed foundation 2).isSome) "wrong pivotal finding"
  let raw := Draft.printLines original.lines
  let after := Draft.printLines edit.lines
  let added := "  \"the witness supplied written confirmation\"\n"
  require (after.replace added "" == raw && after.length == raw.length + added.length) "edit size"
  IO.println s!"2048 assignments. Foundation supported on {qualified}. One added test changed {changed}."
  IO.println s!"Changed with making but no adoption: {onMaking}. Adoption but no making: {onAdoption}."
  IO.println s!"(Lines, maximum leading spaces): named {metrics raw}, binary {metrics (English.render original.book)}."
  IO.println "Splitting the qualification changed no consequence. A common supporting label disappeared."

open Law.Delegation

/-- Attempt to use the exclusive ledger literally. Neither the act's terms
    nor a third party is present in its vocabulary. -/
inductive Mandate where
  | none | restricted | broad

def asLog (m : Mandate) : List Event :=
  let grant := match m with
    | .none => []
    | _ => [Event.grant 1 2]
  grant ++ [.exercise 2]

theorem limited_and_broad_collapse :
    asLog .restricted = asLog .broad ∧
    (replies .vacant (asLog .restricted)).getLast? = some (.exercisedFor 1) := by
  decide +kernel

/-- Two counterfactual records for the same agent, principal, act and
    counterparty, differing only in the principal's representations.
    These are the two expected paragraph-2 answers on the checklist. -/
theorem missing_communication :
    ¬ ∃ resolve : List Event → Bool,
       resolve (asLog .none) = true ∧ resolve (asLog .none) = false := by
  rintro ⟨f, a, b⟩
  exact Bool.noConfusion (a.symm.trans b)

def agency : IO Unit := do
  require (replies .vacant (asLog .none) == [.refused]) "no grant"
  require (position (asLog .restricted) == position (asLog .broad)) "scope"
  IO.println "Agency: no grant is refused. Scope and third-party communications are missing."

end HeldOut

def main : IO Unit := do
  HeldOut.evidence
  HeldOut.agency
