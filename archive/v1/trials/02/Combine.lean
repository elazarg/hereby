import TrialTwo

/-! Post-score recombination. The earlier rule grammar supplies the boolean
    structure that neither of the two frozen templates was meant to express. -/
namespace Combined
open TrialTwo TrialTwo.Flag
open Law
deriving instance DecidableEq for TrialTwo.File

def phrase : Flag → String
  | .deprived => "the person was deprived of liberty"
  | .process => "the prescribed procedure was followed"
  | .detention => "the measure was detention"
  | .arrest => "the measure was arrest"
  | .independentLawfulness => "the independent lawfulness requirement is met"
  | .conviction => "there was a conviction"
  | .competentCourt => "the convicting court was competent"
  | .disobeyedCourtOrder => "the ground was noncompliance with a court order"
  | .validOrder => "that order was lawful"
  | .ensureFulfilment => "the purpose was performance of an obligation"
  | .statutoryDuty => "law prescribed that obligation"
  | .bringBeforeAuthority => "the purpose was appearance before the competent authority"
  | .suspicion => "a reasonable suspicion of an offence was established"
  | .preventOffence => "the prevention of an offence was reasonably considered necessary"
  | .preventFlightAfterOffence => "preventing flight after an offence was reasonably considered necessary"
  | .minor => "the person was a minor"
  | .educationalSupervision => "the purpose was educational supervision"
  | .lawfulDetentionOrder => "a lawful order directed detention"
  | .diseasePrevention => "the purpose was preventing the spread of infectious disease"
  | .eMind => "the mental health category in (e) applies"
  | .eAlcohol => "the alcohol category in (e) applies"
  | .eDrugs => "the drugs category in (e) applies"
  | .eVagrancy => "the vagrancy category in (e) applies"
  | .unauthorizedEntryPrevention => "the purpose was preventing unauthorized entry"
  | .deportationProceeding => "action toward deportation was underway"
  | .extraditionProceeding => "action toward extradition was underway"

def f (x : Flag) := Test.fact (phrase x)
infixr:56 " ⋏ " => Test.both
infixr:54 " ⋎ " => Test.either

def grounds : Test :=
  let held := f detention ⋏ f independentLawfulness
  let eitherKind := (f arrest ⋎ f detention) ⋏ f independentLawfulness
  let a := held ⋏ f conviction ⋏ f competentCourt ⋏ (.before "conviction" "detention")
  let b := eitherKind ⋏ ((f disobeyedCourtOrder ⋏ f validOrder) ⋎
      (f ensureFulfilment ⋏ f statutoryDuty))
  let c := eitherKind ⋏ f bringBeforeAuthority ⋏
      (f suspicion ⋎ f preventOffence ⋎ f preventFlightAfterOffence)
  let d := f minor ⋏ ((f detention ⋏ f lawfulDetentionOrder ⋏ f educationalSupervision) ⋎
      (held ⋏ f bringBeforeAuthority))
  let e := held ⋏ (f diseasePrevention ⋎ f eMind ⋎ f eAlcohol ⋎ f eDrugs ⋎ f eVagrancy)
  let g := eitherKind ⋏
      (f unauthorizedEntryPrevention ⋎ f deportationProceeding ⋎ f extraditionProceeding)
  a ⋎ b ⋎ c ⋎ d ⋎ e ⋎ g

def restriction : Book := [
  ⟨"ECHR 5(1) / necessary conditions only",
    f deprived ⋏ (.neg (f process ⋏ grounds)),
    "the authority", .mustNot, "deprive this person of liberty"⟩]

def outsideConditions (e : File) : Except String Bool := do
  let results ← support restriction {
    judge := fun name => some (e.facts.any (fun x => phrase x == name))
    day := fun name =>
      if name == "conviction" then some e.convictionDay
      else if name == "detention" then some e.detentionDay else none }
  return !results.isEmpty

def fixtures : List File :=
  let cases := routes.flatMap fun r =>
    let flags := deprived :: process :: r
    let omissions := flags.map fun x => {bad with facts := flags.erase x}
    {bad with facts := flags} :: omissions
  cases ++ [bad, {bad with facts := [deprived, process]},
      {good with convictionDay := 6},
      {good with convictionDay := 6, facts := good.facts ++ [diseasePrevention]}]

#eval show IO Unit from do
  for e in fixtures do
    let .ok answer := outsideConditions e | throw (IO.userError "missing finding")
    let defect := match direct e.person e with
      | .noListedGround | .procedureMissing => true
      | _ => false
    unless answer == defect do throw (IO.userError s!"counterexample {repr e}")
  IO.println s!"{fixtures.length} scoped comparisons passed, including repeated fixtures."
  IO.println s!"{fixtures.eraseDups.length} distinct files."
  let some p := English.publish? restriction | throw (IO.userError "projection")
  IO.println (English.text p)
end Combined
