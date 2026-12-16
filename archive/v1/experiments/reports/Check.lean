import Law.AuditReport
import Law.Explanation

open Law.Book Law.Rel Law.Draft

private def get (e : Except String α) : IO α := do
  match e with
  | .ok v => return v
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def rejects (e : Except String α) (reason : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("expected rejection for " ++ reason))
  expect (msg.contains reason) msg

private def read (src : String) : IO Checked := do
  let d ← get (Surface.read src)
  let t ← get d.run
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let other ← get (Surface.read page.text)
      expect (d.source == other.source && (← get other.run) == t) "changed binding in print"
  discard <| get (Explanation.initial d)
  return d

private def origins (d : Checked) (a : Atom) : IO (List Origin) := do
  return (← get (d.inspect a)).map Prod.snd

private def inputs : IO Unit := do
  let src ← IO.FS.readFile "experiments/reports/choices.book"
  let d ← read src
  let cell := fun x => Atom.mk "sealed" [x]
  expect ((← origins d (cell "chosen")) == [false,true].map
    (fun b => .input (.recorded (.field "seal alternatives") b))) "generated choices"
  expect ((← origins d (cell "listed")) == List.replicate 2 (.input (.recorded .shared false))) "listed no"
  expect ((← origins d (cell "omitted")) == List.replicate 2 (.input .omitted)) "closed omission"
  rejects (d.inspect (cell "other")) "outside boxes"
  rejects (d.inspect ⟨"sealed",[]⟩) "wrong arity"
  let partialDoc ← get (Surface.read (src.replace "Complete \"sealed\"\n" ""))
  expect ((← origins partialDoc (cell "omitted")) == List.replicate 2 (.input .missing)) "open omission"
  rejects partialDoc.run "no finding"
  rejects (partialDoc.inspect ⟨"can open",["omitted"]⟩) "no finding"
  let times := r#"Roles
  "file" from "files"
  "arrival" from "times"

Findings
  varying "receipt" for "file", "arrival"
In "receipt" keep earliest "arrival" per "file"

In each reading
  "received" for "file"
    under "Receipt found" for some "arrival" if "receipt"

Evidence
Domain "files" contains "A"
Domain "times" contains "one", "two"
At 1 in "times" place "one"
At 2 in "times" place "two"
Complete "receipt"

Reading "Both"
Yes "receipt" for "A", "one"
Yes "receipt" for "A", "two""#
  let late := Atom.mk "receipt" ["A","two"]
  expect ((← origins (← read times) late) == [.input (.filtered .reading)]) "filtered record"
  let bad ← get (Surface.read (times.replace "At 1 in \"times\" place \"one\"\n" ""))
  let [.input (.unresolved .reading e)] ← origins bad late | throw (IO.userError "lost view error")
  rejects bad.run e
  let rules ← IO.FS.readFile "examples/shares.ruleset"
  let facts ← IO.FS.readFile "examples/shares.evidence"
  let shares ← get (Surface.read (rules.trimAsciiEnd.toString ++ "\n\n" ++ facts))
  let [.calculated c .absent,.calculated c' (.supported _)] ← origins shares ⟨"executed",["gift"]⟩
    | throw (IO.userError "calculation classified as a finding")
  expect (c == Library.Shares.contract.key && c == c') "wrong contract"
  IO.println "Inspection · generated, recorded, closed, open, filtered, unresolved and calculated"

private def decisions : IO Unit := do
  let registry ← read (← IO.FS.readFile "experiments/reports/registry.book")
  let [.derived (.uncovered _), .derived (.supported _), .derived (.uncovered _),
       .derived (.supported _), .derived (.uncovered _)] ← origins registry ⟨"rejected",["A"]⟩
    | throw (IO.userError "retraction or admission")
  for (name,expected) in [("needs investigation",[false,false,true,false,false]),
                          ("await report",[true,false,false,false,true])] do
    let actual ← origins registry ⟨name,["A"]⟩
    expect (actual.map (· != .derived .absent) == expected) name
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let d ← read src
  let hits ← get (Explanation.initial d)
  let has := fun (name gate : String) => hits.map fun row =>
    row.hits.any (·.conclusion == ⟨name,[gate]⟩)
  expect (has "passage.conflicting evidence" "East" ==
    [false,false,false,true,false,true,false,false,false]) "issuer withdrawal"
  expect (has "unavailable" "East" ==
    [false,false,false,false,true,false,false,false,true]) "wrong polarity"
  expect (has "available" "West" == List.replicate 9 false) "unauthorized scout"
  let duplicate := src.trimAsciiEnd.toString ++ "\nYes \"filed\" for \"N1\", \"Mo\", \"West\""
  rejects ((Surface.read duplicate).bind fun book => book.run) "conflicting payloads"
  rejects (Surface.read (src.replace "if \"passage.rejected\"" "if not \"available\"")) "requires positive coverage"
  IO.println "Reports · per-question admission, identity, withdrawal dates and unsafe negation"

private def grid : IO Unit := do
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let mut cases := #[]
  let mut expected := #[]
  for mask in [:256] do
    for depth in ["","2","3"] do
      let mut facts := ["Reading " ++ quote (toString cases.size)]
      let mut yes := []
      let mut no := []
      for (bit,id,who,other) in [(0,"N1","Ira","Mo"),(4,"N2","Mo","Ira")] do
        facts := facts ++ ["Yes " ++ (Atom.mk "filed" [id,who,"East"]).text]
        for (k,a) in [(0,Atom.mk "affirms" [id]),(1,⟨"denies",[id]⟩),
                      (2,⟨"withdrawn",[id,who]⟩),(3,⟨"withdrawn",[id,other]⟩)] do
          if mask.testBit (bit+k) then facts := facts ++ ["Yes " ++ a.text]
        if !mask.testBit (bit+2) then
          if mask.testBit bit then yes := yes ++ [(id,who)]
          if mask.testBit (bit+1) then no := no ++ [(id,who)]
      if depth != "" then facts := facts ++ ["Yes " ++ (Atom.mk "depth observed" ["East",depth]).text]
      cases := cases.push (String.intercalate "\n" facts)
      expected := expected.push (yes,no,depth)
  let header := (src.splitOn "\n\nReading ").headD ""
  let d ← get (Surface.read (String.intercalate "\n\n" (header :: cases.toList)))
  let rows := (← get d.run).reports
  expect (rows.length == 768) "incomplete grid"
  let mut changed := 0
  for (row,(yes,no,depth)) in rows.zip expected.toList do
    let some hits := row.results | throw (IO.userError "pending")
    let answer := fun name => Answer.classify d.plan.coverage ⟨name,["East"]⟩ hits
    for (name,grounds) in [("affirmation",yes),("denial",no)] do
      let found := hits.filterMap fun h =>
        if h.conclusion == ⟨name,["East"]⟩ then
          some (h.binding.lookup "note",h.binding.lookup "scout") else none
      expect (found == grounds.map (fun (id,who) => (some id,some who))) name
    let clear := !yes.isEmpty || depth == "3"
    let blocked := !no.isEmpty || depth == "2"
    let firstYes := if depth == "" then clear else depth == "3"
    let firstNo := if depth == "" then blocked else depth == "2"
    for (policy,y,n,pos,neg) in [("passage.",clear,blocked,"available","unavailable"),
                                ("priority.",firstYes,firstNo,"priority.accepted","priority.rejected")] do
      let conflict := answer (policy ++ "conflicting evidence")
      expect ((conflict matches .supported _) == (y && n) && (conflict == .absent) == !(y && n)) "conflict"
      for (name,sign) in [(pos,y),(neg,n)] do
        let result := answer name
        if y == n then
          expect (result == .uncovered [some ⟨policy ++ "settled",["East"]⟩]) "missing coverage"
        else if sign then
          let .supported _ := result | throw (IO.userError name)
        else expect (result == .absent) "covered absence"
    if (answer "available" matches .uncovered _) && !(answer "priority.accepted" matches .uncovered _) then
      changed := changed + 1
  expect (changed == 224) "priority difference"
  IO.println s!"768 readings · exact witnesses, signs, withdrawals and coverage · {changed} decisions resolved by measurement priority"

def main : IO Unit := do
  inputs
  decisions
  grid
