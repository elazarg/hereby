import TrialFive
import Law.Review

namespace RevisionFive
open Law.Rel Law.Fields Law.Questions Law.Review TrialFive

def check : IO Unit := do
  let src ← input "revised.rules"
  let fs ← input "will.fields"
  let d ← get (Law.Review.load src fs .sorts)
  expect (d.spec.text == ((src.dropSuffix "\n").toString,(fs.dropSuffix "\n").toString))
    "rules and record must round-trip"
  let some f := d.spec.rule | throw (IO.userError "missing fallback")
  let (base,_) ← get (compile d.doc.body d.spec.evidence)
  let mut changes := 0
  for kind in [0:4] do
    for mask in [0:8] do
      for proof in [false,true] do
        let audience := byMask mask
        let want := expectedBasis kind ["A","B"] audience proof
        let r := records base kind audience proof
        let hits ← simulate d.doc r []
        let revised := operative f hits
        expect ((revised.map Hit.label).eraseDups == want) "wrong basis after selection"
        expect (sameSet (hits.map Hit.conclusion) (revised.map Hit.conclusion)) "effect changed"
        if hits != revised then changes := changes + 1
  expect (changes == 6) "incorrect number of repaired bases"
  let w : Hit := ⟨fallback,[],⟨qualifies,["W"]⟩⟩
  let other : Hit := ⟨grounds.headD "",[],⟨qualifies,["Y"]⟩⟩
  let first := {other with conclusion := w.conclusion}
  expect (operative f [w,other] == [w,other] &&
    operative f [w,other,first] == [other,first] &&
    operative f [first,other,w] == [first,other]) "suppression crossed a will"
  let (raw,rs) ← get (Law.Review.run d)
  let p := problem d.spec.evidence.fields true qualifies .grounds
  let proofQuestion := Question.member "intent showing" "S"
  expect (raw.length == 6 && rs.length == 6 &&
    p.starts rs 2 == [.member "observers" "C", proofQuestion])
    "two starts tie on worst-case cost"
  expect ((p.replies rs proofQuestion).all (fun a => !p.settled (p.branch rs proofQuestion a)))
    "an intent-first question always needs a follow-up for grounds"
  let ordinary := p.branch rs (.member "observers" "C") []
  expect (ordinary.length == 2 && p.settled ordinary) "must be able to skip intent evidence"
  let known ← get (Law.Review.load src (← input "settled.fields") .sorts)
  let (unfiltered,resolved) ← get (Law.Review.run known)
  let fields := known.spec.evidence.fields
  expect ((← expense fields unfiltered qualifies true .grounds) == 1 &&
    (← expense fields resolved qualifies true .grounds) == 0) "extraneous questions"
  for bad in [src.replace "only for results" "only for claims",
      src.replace "Use \"6110(c)(2) intent\"" "Use \"unknown\"",
      src.replace "Use \"6110(c)(2) intent\"" "Use \"6110(c)(1) signing\""] do
    expect ((Law.Review.load bad fs .sorts).toOption.isNone) "bad fallback"
  IO.println "64/64 named bases agreed after revision. Six changed, zero substantive results changed."
  IO.println "For known ordinary witnessing, the cost of identifying grounds fell from one question to zero."
  IO.println "Two starts tie on the six records. Asking about C first can end early. Asking about intent first cannot for grounds."
  let rules ← IO.FS.readFile "trials/04/desk.rules"
  let shared ← input "shared.fields"
  let ds ← get (Law.Review.load rules shared)
  let (_,aligned) ← get (Law.Review.run ds)
  let old ← get (Law.Rel.evaluate ds.doc (← get (readRecord (← input "linked.record"))))
  expect (sameSet (aligned.map Case.hits) (old.map Row.hits) &&
    aligned.length == 2 && ds.spec.evidence.fields.length == 1) "share mismatch"
  let ind := (← get (Law.Fields.load (← input "linked.fields"))).file
  let indie ← get (Law.Fields.evaluate ds.doc ind)
  expect ((← expense ind.fields indie "delivery credited" true .tuples) == 2 &&
    (← expense ds.spec.evidence.fields aligned "delivery credited" true .tuples) == 1)
    "link ignored by questions"
  for change in [shared.replace "Repeat \"first\"" "Repeat \"absent\"",
      shared.replace "fixing \"copy\"" "fixing \"original\"",
      shared.replace "\"recipient\" in \"delivered to\" fixing \"copy\""
        "\"notice\" in \"sent by\" fixing \"Ada\""] do
    let bad ← get (Law.Review.load rules change)
    expect ((Law.Review.run bad).toOption.isNone) "invalid repeat"
  IO.println "One shared choice matched both linked Boolean records and reduced exact-credit questions from two to one."

#print axioms Law.Review.injective
#print axioms Law.Review.same_results
#print axioms Law.Review.only_if_missing
#eval check
end RevisionFive
