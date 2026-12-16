import TrialFour
import Law.Earliest

namespace Revision
open Law.Rel TrialFour

private def solve (d : Law.Earliest.Checked) (r : Record) : IO Row := do
  let [row] ← get (Law.Earliest.evaluate d r) | throw (IO.userError "expected one alternative")
  return row

private def verify : IO Unit := do
  let s ← input "revised.rules"
  let d ← get (Law.Earliest.load s)
  let r ← get (readRecord (← input "il.record"))
  expect (d.spec.render ++ "\n" == s) "revised round trip"
  expect (d.doc.body.render ++ "\n" == (← input "il.rules")) "changed frozen clauses"
  for invalid in [s.replace "per \"acceptance\", \"offeror\"" "per \"acceptance\"",
    s.replace "earliest \"endpoint\"" "earliest \"unknown\"",
    s.replace "per \"acceptance\", \"offeror\"" "per \"offeror\", \"acceptance\"",
    (s.splitOn "\n").headD "" ++ "\n" ++ s] do
    expect ((Law.Earliest.load invalid).toOption.isNone) "accepted bad grouping"
  expect ((← solve d r).hits.isEmpty) "late copy"
  let mut total := 0
  let mut tied := 0
  for kind in [notice,knowledge] do
    for mask in [0:8] do
      for w in [0:3] do
        let q := timed r kind mask w
        let row ← solve d q
        expect (supports outcome row == reference mask w) "reference disagrees"
        total := total + 1
        for time in [0:3] do
          let otherTimes := q.frame.times.map fun (k,t) =>
            (k,if k.1 == "acceptance events" then time else t)
          let altered := {q with frame := {q.frame with times := otherTimes}}
          let result ← solve d altered
          let want := if w ≤ time then ((List.range 3).filter (mask.testBit ·)).length else 0
          expect (result.hits.length == want) "tied evidence lost or invented"
          tied := tied + 1
    let q := addOtherAcceptance (timed r kind 4 1)
    let others : List (Atom × Bool) := [
      (⟨kind,["0","other","Tal"]⟩,true), (⟨kind,["0","sale","Noa"]⟩,true)]
    let distinct := {q with fixed := q.fixed ++ others}
    expect (supports outcome (← solve d distinct)) "unrelated earlier events"
    let openEarly := {distinct with disputed := [(⟨kind,["0","sale","Tal"]⟩,"early")]}
    let alternatives ← get (Law.Earliest.evaluate d openEarly)
    expect (alternatives.map (supports outcome) == [true,false]) "alternatives leaked into each other"
    let otherKind := if kind == notice then knowledge else notice
    let mixed := {q with fixed := q.fixed ++ [(⟨otherKind,["0","sale","Tal"]⟩,true)]}
    expect (supports outcome (← solve d mixed)) "the two views are separate"
  IO.println s!"Selection matched the earliest reference on {total}/48 and retained all tied evidence on {tied}/144 trials."
  IO.println "Unrelated events and disputes stayed separate. Mixed acceptance routes remain separate too."

#print axioms Law.Earliest.recovered
#print axioms Law.Earliest.onTime_iff
#print axioms Law.Earliest.later_copy
#eval verify
end Revision
