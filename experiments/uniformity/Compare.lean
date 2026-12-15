import Law.AuditReport
import Law.Questions
import Law.BookSupport

/-! Finite comparisons using the actual book compiler and evaluator.
    Run from the repository root. See docs/semantics/gaps.md. -/
open Law.Book Law.Rel

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

#print axioms Law.Support.forward_iff
#print axioms Law.Book.Positive.Certificate.hit_iff

private def sameHits (xs ys : List Hit) :=
  xs.length == ys.length && xs.all fun x => xs.count x == ys.count x

private def panel : IO Unit := do
  let src ← IO.FS.readFile "examples/panel.book"
  let first :: _ := src.splitOn "\n\nReading " | throw (IO.userError "missing book")
  let pool := [
    "Yes \"claim filed\" for \"Jo\", \"Kim\", \"fare\"",
    "Yes \"Jo\" did \"notify\" towards \"Kim\" concerning \"fare\"",
    "Yes \"panel has jurisdiction\" for \"Kim\", \"Jo\", \"fare\"",
    "Yes \"order issued\" for \"A\", \"Kim\", \"Jo\", \"fare\"",
    "Yes \"order issued\" for \"B\", \"Kim\", \"Jo\", \"fare\"",
    "Yes \"order in force\" for \"A\"",
    "Yes \"order in force\" for \"B\""]
  let readings := ((Law.Fields.choices .any pool).zipIdx.map fun (facts,n) =>
    String.intercalate "\n" (("Reading \"" ++ toString n ++ "\"") :: facts))
  let d ← get (Surface.read (String.intercalate "\n\n" (first :: readings)))
  let proofs ← get (Positive.certify d)
  let trace ← get d.run
  expect (trace.reports.length == 128 && proofs.length == 128) "expected every subset of seven inputs"
  let mut duties := 0
  let mut double := 0
  for ((r,cert),i) in (trace.reports.zip proofs).zipIdx do
    let some hits := r.results | throw (IO.userError "pending panel")
    expect (cert.reading == r.evidence && cert.hits == hits) "provenance belongs to another reading"
    for entries in [cert.rules, cert.rules.reverse] do
      let hs := (Law.Support.derive entries).filterMap (·.source)
      expect (sameHits hits hs) s!"support mismatch on panel case {i}"
    let pay := hits.filter (·.label == "Orders — reimbursement")
    let orders := hits.filter (·.label == "Orders — exercise of power")
    let yes := fun name args => r.evidence.facts.lookup ⟨name,args⟩ == some true
    let parties := ["Kim","Jo","fare"]
    let matching := ["A","B"].filter fun id =>
      yes "order issued" (id :: parties) && yes "order in force" [id]
    let notice : Action := ⟨.did,"Jo","notify",some "Kim","fare",none⟩
    let authorized := yes "claim filed" ["Jo","Kim","fare"] &&
      yes notice.atom.name notice.atom.args && yes "panel has jurisdiction" parties
    let expected := if authorized then matching else []
    expect (orders.filterMap (·.binding.lookup "order") == expected &&
      pay.length == (if expected.isEmpty then 0 else 1)) s!"wrong order on panel case {i}"
    if !pay.isEmpty then duties := duties + 1
    if orders.length == 2 then
      double := double + 1
      let [duty] := pay | throw (IO.userError "missing reimbursement duty")
      -- Removing a shared premise defeats both routes. Removing just one
      -- order leaves the other. The final clause and binding stay fixed.
      let survives := fun (drop : Atom) =>
        let remaining := cert.rules.filter (·.head != drop)
        (Law.Support.derive remaining).any (·.source == some duty)
      expect (survives ⟨"order in force",["A"]⟩ && survives ⟨"order in force",["B"]⟩ &&
        !survives notice.atom) "wrong dependence on shared premise"
  -- Three prerequisites and at least one matching pair among two orders.
  expect (duties == 7 && double == 1) "missing or spurious order"
  IO.println "Panel · 128 readings agree on hits in both scan orders. Seven impose reimbursement."

private def transfer : IO Unit := do
  let src ← IO.FS.readFile "experiments/uniformity/transfer.book"
  let holders := ["Cy","Di"]
  let subsets := Law.Fields.choices .any holders
  let ban : Action := ⟨.forbidden,"Ada","file",some "Ben","P",none⟩
  let mut single : List Law.Fields.Case := []
  let mut count := 0
  for promises in subsets do
    for releases in subsets do
      for power in [false,true] do
        let mut book := src
        for h in holders do
          let promise := "Yes \"promise\" for \"Ada\", \"Ben\", \"" ++ h ++ "\", \"P\"\n"
          if !promises.contains h then book := book.replace promise ""
        let released := String.join (releases.map fun h => "Yes \"release\" for \"" ++ h ++ "\", \"P\"\n")
        book := book.replace "Yes \"release\" for \"Cy\", \"P\"\n" released
        if !power then book := book.replace "Yes \"power to transfer\"" "No \"power to transfer\""
        let d ← get (Surface.read book)
        if let .ok _ := Positive.certify d then throw (IO.userError "negative premise accepted")
        let candidates := (← get (Planning.search d)).candidates
        let reports := (← get d.run).reports
        expect (reports.map (·.evidence.selected.lookup "filing") == [some [],some ["P"]] &&
          candidates.length == 2) "expected two filing choices"
        let live := promises.filter (!releases.contains ·)
        for (r,c) in reports.zip candidates do
          let some hits := r.results | throw (IO.userError "pending filing")
          let filed := r.evidence.selected.lookup "filing" == some ["P"]
          let broken := if filed then live else []
          let bases := hits.filter (·.conclusion == ban.atom)
          expect (bases.filterMap (·.binding.lookup "holder") == live) "wrong holder"
          expect (hits.filterMap (fun h => if h.conclusion.name == "breach against"
            then h.conclusion.args[2]? else none) == broken) "wrong breach"
          expect (hits.any (·.conclusion == ⟨"title passes",["Ada","Ben","P"]⟩) ==
            (power && filed)) "title depends on the wrong condition"
          expect (c.choices == r.evidence.selected && c.grounds == (if filed then bases else []) &&
            c.failed == (if broken.isEmpty then [] else [ban])) "wrong failure or grounds"
          if promises.length == 1 && releases.isEmpty && power && filed then
            single := ⟨r.evidence,hits⟩ :: single
          count := count + 1
  expect (count == 64) "incomplete transfer matrix"
  let [di,cy] := single | throw (IO.userError "missing single-promise examples")
  expect (Law.Questions.agree ban.atom.name .grounds cy di &&
    !Law.Questions.agree "breach against" .tuples cy di) "unexpected projection of grounds"
  IO.println "Transfer · 64 outcomes. The same ban and rule label can hide different holders."

/- A tie conceals the difference between acting on a proposed permission
   and acting on a prevailing permission. Raising the hold exposes it. -/
private def priority : IO Unit := do
  let src ← IO.FS.readFile "examples/compatibility/archive.book"
  let doc ← get (Surface.read src)
  let withQueries := doc.source.text.replace "\n\nEvidence" (r#"
  "queue from proposal" for "question"
    under "early" for some "position", "rank" if "candidate" and "position" has value "allow"
  "queue from decision" for "question"
    under "late" for some "position", "rank" if "prevailing candidate" and "position" has value "allow"

Evidence"#)
  for strong in [false,true] do
    let book := if strong then withQueries.replace
        "\"review hold\" and \"position\" has value \"deny\" and \"rank\" has value \"1\""
        "\"review hold\" and \"position\" has value \"deny\" and \"rank\" has value \"2\""
      else withQueries
    let d ← get (Surface.read book)
    let rows := (← get d.run).reports
    let fires := fun label => rows.map fun r => (r.results.getD []).any (·.label == label)
    expect (fires "early" == [false,false,true,true]) "changed proposals"
    expect (fires "late" == [false,false,true,!strong] && fires "permission" == fires "late")
      "changed priority outcome"
    expect (fires "restriction" == [true,true,false,true]) "changed hold"
  IO.println "Priority · 8 readings. A stronger hold removes permission but preserves a queue based on the proposal."

def main : IO Unit := do
  panel
  transfer
  priority
