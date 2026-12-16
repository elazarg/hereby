import Schemas
import Law
/-! ECHR 5(1), scope and assumptions in CHECKLIST.md. All fixtures are symbolic.
    No calculation returns permission to detain. -/
namespace TrialTwo
open Schemas

inductive Interest where
  | liberty | security
  deriving Repr, DecidableEq

def wording : Wording Interest where
  heading := "ECHR 5(1). Every person has the following rights."
  say
    | .liberty => "  Liberty."
    | .security => "  Security of person."
  parse
    | "  Liberty." => some .liberty
    | "  Security of person." => some .security
    | _ => none
  clean := by decide +kernel
  single := by intro x; cases x <;> decide +kernel
  inverse := by intro x; cases x <;> decide +kernel

def rights : Body Interest := ⟨.liberty,[.security]⟩

theorem anyPerson (x : Person) (i : Interest) : protects rights ⟨x,i⟩ = true := by
  cases i <;> rfl

/-- The input ledger is complete for the named findings in these synthetic tests.
    An omitted flag here is stipulated false. No default applies to real records. -/
inductive Flag where
  | deprived | process | detention | arrest | independentLawfulness
  | conviction | competentCourt
  | disobeyedCourtOrder | validOrder | ensureFulfilment | statutoryDuty
  | bringBeforeAuthority | suspicion | preventOffence | preventFlightAfterOffence
  | minor | educationalSupervision | lawfulDetentionOrder
  | diseasePrevention | eMind | eAlcohol | eDrugs | eVagrancy
  | unauthorizedEntryPrevention | deportationProceeding | extraditionProceeding
  deriving DecidableEq, Repr

open Flag

structure File where
  person : Nat
  facts : List Flag
  convictionDay : Nat
  detentionDay : Nat
  deriving Repr

/-- Held-out branch. A first occurrence can locate a deprivation in a record.
    It does not thereby decide the conditional prohibition. -/
inductive Search where
  | subject | loss
  deriving Repr

def search (c : Search) (person : Nat) (e : File) : Bool :=
  match c with
  | .subject => person == e.person
  | .loss => e.facts.contains deprived

def occurrence := trigger search ⟨.subject, [.loss]⟩

/-- Direct Lean comparator. Each inner list is a conjunction, each outer
    list a set of alternatives. The clock fixtures use distinct days. -/
def routes : List (List Flag) :=
  let detained := [detention, independentLawfulness]
  let eitherKind := [detained, [arrest, independentLawfulness]]
  let bothKinds (paths : List (List Flag)) := eitherKind.flatMap fun k => paths.map (k ++ ·)
  [detained ++ [conviction, competentCourt]] ++
  bothKinds [[disobeyedCourtOrder, validOrder], [ensureFulfilment, statutoryDuty]] ++
  bothKinds [[bringBeforeAuthority, suspicion], [bringBeforeAuthority, preventOffence],
    [bringBeforeAuthority, preventFlightAfterOffence]] ++
  [[detention, minor, lawfulDetentionOrder, educationalSupervision],
   detained ++ [minor, bringBeforeAuthority]] ++
  [diseasePrevention, eMind, eAlcohol, eDrugs, eVagrancy].map (fun c => detained ++ [c]) ++
  bothKinds [[unauthorizedEntryPrevention], [deportationProceeding], [extraditionProceeding]]

inductive Assessment where
  | outside | procedureMissing | noListedGround | noDefectFoundHere
  deriving Repr, DecidableEq

def direct (p : Nat) (e : File) : Assessment :=
  if p != e.person || !e.facts.contains deprived then .outside
  else if !e.facts.contains process then .procedureMissing
  else if routes.any (fun r => r.all e.facts.contains &&
      (!r.contains conviction || e.convictionDay < e.detentionDay)) then .noDefectFoundHere
  else .noListedGround

/-- Separate observation of the limits of both frozen forms. -/
def bad : File := ⟨4,[deprived],2,5⟩
def good : File := ⟨4,[deprived,process,detention,conviction,competentCourt,
                        independentLawfulness],2,5⟩

theorem lostDistinction :
    occurrence 4 [bad] = occurrence 4 [good] ∧
    direct 4 bad = .procedureMissing ∧ direct 4 good = .noDefectFoundHere := by
  decide +kernel

theorem orderMatters :
    direct 4 { good with convictionDay := 6 } = .noListedGround := by decide +kernel

def smoke : IO Unit := do
  for (p,log,want) in [(4,[],none), (9,[good],none), (4,[bad],some 0), (4,[good],some 0),
      (4,[{bad with person := 0},good],some 1)] do
    unless occurrence p log == want do throw (IO.userError "person or event mismatch")
  IO.println (render wording rights)
  IO.println "A first matching deprivation locates a record, but two such records differ on the prohibition."
end TrialTwo
