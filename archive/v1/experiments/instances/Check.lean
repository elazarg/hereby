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

private def controls : IO Unit := do
  let src ← IO.FS.readFile "experiments/instances/groups.book"
  let d ← read src
  let a := Atom.mk "subsidiary company" ["A","C"]
  let b := Atom.mk "subsidiary undertaking" ["A","C"]
  let rows ← get (Explanation.initial d)
  let has := fun (r : Explanation.Reading) key => r.hits.any (·.conclusion == key)
  expect (rows.map (fun r => (has r a,has r b)) ==
    [(true,true),(false,true),(false,true),(false,false),(true,true)]) "chains leaked"
  let renamed ← read (src.replace "undertaking." "קבוצה." |>.replace "named \"undertaking\"" "named \"קבוצה\"")
  let project := fun (doc : Checked) => doc.run.map fun t => t.reports.map fun row =>
    (row.results.getD []).filter (fun h => [a.name,b.name].contains h.conclusion.name)
  expect ((← get (project d)) == (← get (project renamed))) "renaming changed a local conclusion"
  let left := (src.splitOn "\n\nReading ").headD ""
  let mut cases := #[]
  let mut expected := #[]
  -- Each of three edges independently has neither, either or both grounds.
  for x in [:4] do
    for y in [:4] do
      for z in [:4] do
        let mut facts := ["Reading " ++ quote (toString cases.size)]
        for (mask,u,v) in [(x,"A","B"),(y,"B","C"),(z,"C","A")] do
          for (bit,k) in [(0,"majority of voting rights"),(1,"exercises dominant influence")] do
            if mask.testBit bit then facts := facts ++ ["Yes " ++ (Atom.mk k [u,v]).text]
        cases := cases.push (String.intercalate "\n" facts)
        expected := expected.push (x.testBit 0 && y.testBit 0,x > 0 && y > 0)
  let grid ← get (Surface.read (String.intercalate "\n\n" (left :: cases.toList)))
  let got ← get (Explanation.initial grid)
  expect (got.map (fun r => (has r a,has r b)) == expected.toList) "control grid"
  rejects (Surface.read (src.replace "company.direct control" "direct control")) "unknown imported input"
  rejects (Surface.read (src.replace "named \"company\"" "named \"x.y\"")) "invalid import qualifier"
  rejects (Surface.read (src.replace "company.controls" "controls")) "unknown or unavailable"
  IO.println "Two recursive definitions · 64 graphs including cycles, local providers, renamed imports"

private def grants : IO Unit := do
  let src ← IO.FS.readFile "experiments/instances/display.book"
  let d ← read src
  let target := Atom.mk "delegated projection supported" ["show","Kai","print","review"]
  let rows ← get (d.query target)
  let yes := fun (a : Answer) => match a with | .supported _ => true | _ => false
  expect (rows.map (fun (_,answer) => yes answer) == [true,false,false,false,true,true,false]) "display"
  let noCover := src.replace "Yes \"copyright owner.history certified through\" for \"show\", \"review\""
    "Yes \"copyright owner.history certified through\" for \"show\", \"grant\""
  let short ← get (Surface.read noCover)
  let some (_, Answer.uncovered [some missing]) := (← get (short.query target))[0]?
    | throw (IO.userError "missing scope")
  expect (missing == ⟨"copyright owner.covered",["show","review"]⟩) "wrong certification"
  let some (_, Answer.supported _) := (← get (short.query target))[5]?
    | throw (IO.userError "independent positive route lost")
  let some row := (← get (Explanation.initial short))[0]? | throw (IO.userError "missing row")
  expect (row.attempts.any fun a => a.tests.any fun t =>
    match t.premise with
    | some (atom,.derived (.uncovered [some m])) => atom.name == "copyright owner.effective" && m == missing
    | _ => false) "diagnostic confused missing coverage and false"
  rejects (Surface.read (src.replace "copyright owner." "copy owner." |>.replace
    "named \"copyright owner\"" "named \"copy owner\"")) "duplicate finding"
  IO.println "Two histories · permission and independent missing coverage under the same record key"

private def settlement : IO Unit := do
  let rules ← IO.FS.readFile "examples/shares.ruleset"
  let facts ← IO.FS.readFile "examples/shares.evidence"
  let source := rules.trimAsciiEnd.toString ++ "\n\n" ++ facts
  let plain ← get (Surface.read source)
  let mut named := source.replace " providing " " named \"pool\" providing "
  let i := Library.Shares.contract
  for a in i.exports.map Fact.sig ++ i.computed do
    named := named.replace (quote a.name) (quote ("pool." ++ a.name))
  let qualifiedDoc ← read named
  let classified ← get (qualifiedDoc.inspect ⟨"pool.executed",["gift"]⟩)
  for (_,origin) in classified do
    let .calculated contract _ := origin | throw (IO.userError "lost qualified calculator")
    expect (contract == i.key) "wrong calculation contract"
  for (x,y) in (← get plain.run).reports.zip (← get qualifiedDoc.run).reports do
    let normalized := (y.results.getD []).map fun h =>
      {h with label := (h.label.dropPrefix "pool.").toString,
              conclusion := {h.conclusion with name := (h.conclusion.name.dropPrefix "pool.").toString}}
    expect (x.results == some normalized) "settlement result changed"

private def services : IO Unit := do
  let service : Interface := {
    key := "Test named provider"
    roles := [("clerk","people"),("file","files")]
    exports := [⟨⟨"assigned",["clerk","file"]⟩,false,none⟩,
      ⟨(Action.mk .did "clerk" "send" none "file" none).atom,true,none⟩]
    rules := r#"  "unique" for "file"
    under "one clerk" if exactly 1 distinct "clerk" in "assigned"
  "clerk" must "send" concerning "file"
    under "duty" if "assigned" and "unique"
    fulfilled as "sent"
    under "delivery" if "clerk" did "send" concerning "file""#
    coverage := [("sent","unique")] }
  let src := r#"Roles
  "agent" from "people"
  "file" from "files"

Findings
  import "Test named provider" using "agent" as "clerk" named "office"
  import "Test named provider" using "agent" as "clerk" named "registry"

In each reading
  "reported" for "agent", "file"
    under "service" if "office.sent" and "registry.unique" and not "registry.sent"

Evidence
Domain "people" contains "A"
Domain "files" contains "file"
Complete "office.assigned"
Complete "registry.assigned"
Complete "agent" did "office.send" concerning "file"
Complete "agent" did "registry.send" concerning "file"
Yes "office.assigned" for "A", "file"
Yes "registry.assigned" for "A", "file"

Reading "sent once"
Yes "A" did "office.send" concerning "file""#
  let d ← get (loadWith [service] src)
  let [(_, .supported _)] ← get (d.query ⟨"reported",["A","file"]⟩)
    | throw (IO.userError "wrong action")
  rejects (loadWith [service] (src.replace "and \"registry.unique\"" "and \"office.unique\"")) "requires positive coverage"
  IO.println "Scoped actions, counts, fulfillment, guarded negation and registered calculation agree"

private def origins : IO Unit := do
  let src := r#"Roles
  "file" from "files"
  "time" from "dates"

Findings
  fixed "received" for "file", "time"
  fixed "refused" for "file"
In "received" keep earliest "time" per "file"

In each reading
  "available" for "file", "time"
    under "receipt" if "received" and not "refused"
  "one time" for "file"
    under "single" if exactly 1 distinct "time" in "received"

Evidence
Domain "files" contains "X", "Y"
Domain "dates" contains "a", "b"
At 1 in "dates" place "a"
At 2 in "dates" place "b"
Complete "received"
Yes "received" for "X", "a"
Yes "received" for "X", "b"
No "refused" for "X"
Yes "refused" for "Y""#
  let d ← read src
  let [row] ← get (Explanation.initial d) | throw (IO.userError "expected one row")
  let tests := row.attempts.flatMap Explanation.Attempt.tests
  let origins := tests.filterMap fun t => t.premise.map Prod.snd
  for origin in [Origin.input (.filtered .shared), .input .omitted,
      .input (.recorded .shared true), .input (.recorded .shared false)] do
    expect (origins.contains origin) "incorrect origin"
  expect ((tests.filterMap (·.count)).mergeSort == [0,1]) "count before view"
  IO.println "Explanations · explicit yes and no, complete omission, excluded row, effective counts"

def main : IO Unit := do
  origins
  controls
  grants
  settlement
  services
