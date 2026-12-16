import Law.AuditReport

/-! Characterize the checked book language at the reviewed revision.
    Both successful and deliberately unavailable compositions are evidence.
    These observations are not requirements for a future language. -/
open Law.Book Law.Rel

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def expect (b : Bool) (msg : String) : IO Unit :=
  unless b do throw (IO.userError msg)

private def rejects (e : Except String α) (why : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("expected rejection for " ++ why))
  expect (msg.contains why) ("unexpected rejection " ++ msg)

private def change (s old new : String) : IO String := do
  expect (s.contains old) ("missing edit location " ++ old)
  return s.replace old new

private def finalRule := r#"

Across readings
  "possible authority" for "mandate", "decision"
    under "At least one" if some reading supports "may sign""#

private def unused := r#"
  "inspect coverage" for "mandate", "decision"
    under "Show status" if every reading supports "covered""#

private def extraRule : IO Unit := do
  let source ← IO.FS.readFile "examples/mandate.book"
  let q := fun (d : Checked) date => d.query ⟨"possible authority",["order 31",date]⟩
  for scope in [Law.Across.Scope.some,.every,.majority] do
    let rule := finalRule.replace "some reading supports " (modality (some scope))
    let variant := fun (more : String) =>
      Surface.read (source.replace "\n\nEvidence" (rule ++ more ++ "\n\nEvidence"))
    let a ← get (variant "")
    let b ← get (variant unused)
    expect ((← get a.run).reports == (← get b.run).reports) "different evidence or local hits"
    for d in [a,b] do
      let [(none,.absent)] ← get (q d "Tue") | throw (IO.userError "expected covered Tuesday")
      let [(none,.supported _)] ← get (q d "Mon") | throw (IO.userError "Monday")
      let [(none,.uncovered [some _])] ← get (q d "Thu") | throw (IO.userError "Thursday")
  let neg ← change finalRule "some reading supports" "no reading supports"
  for extra in ["",unused] do
    rejects (Surface.read (source.replace "\n\nEvidence" (neg ++ extra ++ "\n\nEvidence"))) "requires positive coverage"
  IO.println "Mandate · all scopes retain support, absence and concrete missing coverage with or without an unused rule."

private def amount := r#"Roles
  "price" from "units"
  "limit" from "units"

Findings
  fixed "offered" for "price"

In each reading
  "cheap" for "price"
    under "Test" for some "limit"
      if "offered" and "limit" has value "10" and "price" is less than "limit"

Evidence
Domain "units" contains "9", "10"
Complete "offered"
Yes "offered" for "9""#

private def prices : IO Unit := do
  let run := fun s => Surface.read s >>= (·.query ⟨"cheap",["9"]⟩)
  let [(_, .supported _)] ← get (run amount) | throw (IO.userError "price comparison")
  let smaller ← change amount "\"9\", \"10\"" "\"9\""
  rejects (run smaller) "outside units"
  let malformed ← change amount "\"9\", \"10\"" "\"9\", \"10\", \"unpriced\""
  rejects (Surface.read malformed) "expected a natural quantity"
  rejects (run malformed) "expected a natural quantity"
  let large ← change amount "\"9\", \"10\"" (namesText ((List.range 257).map toString))
  let p := (← get (Surface.read large)).plan
  rejects (p.first.run p.base.frame (p.base.lookup [])) "too many assignments"
  expect ((← get (run large)) == (← get (run amount))) "unused prices changed grounds"
  IO.println "Values · invalid thresholds and nonnumbers still fail. Indexed results agree at 257 prices."

private def active := r#"Roles
  "office" from "offices"
  "person" from "people"

Findings
  fixed "appointed" for "person", "office"
  fixed "filed" for "office"

In each reading
  "one holder" for "office"
    under "Roster" if exactly 1 distinct "person" in "appointed"
  "in scope" for "office"
    under "Copy" if "one holder"
  "valid" for "office"
    only when "one holder"
    under "Delivered" if "filed"
  "missing" for "office"
    only when "one holder"
    under "Undelivered" if not "valid"

Evidence
Domain "offices" contains "A", "B"
Domain "people" contains "Ada", "Bea"
Complete "appointed"
Complete "filed"
Yes "appointed" for "Ada", "A""#

private def guards : IO Unit := do
  let d ← get (Surface.read active)
  let [(_, .supported _)] ← get (d.query ⟨"missing",["A"]⟩) | throw (IO.userError "missing A")
  let [(_, .uncovered _)] ← get (d.query ⟨"missing",["B"]⟩) | throw (IO.userError "missing B")
  let alt ← change active "\"one holder\"\n    under \"Undelivered\"" "\"in scope\"\n    under \"Undelivered\""
  rejects (Surface.read alt) "requires positive coverage"
  let openB ← change active "Complete \"filed\"\n" "No \"filed\" for \"A\"\n"
  rejects ((← get (Surface.read openB)).query ⟨"valid",["A"]⟩) "no finding"
  let first ← change active "exactly 1 distinct" "exactly 2 distinct"
  let wrong ← change first "Complete \"appointed\"\n" ""
  rejects ((← get (Surface.read wrong)).run) "no finding"
  IO.println "Guards · identical key works, a positive copy of its guard cannot discharge it. Missing evidence on an excluded office still blocks the whole run."

private def arbitration : IO Unit := do
  let book ← IO.FS.readFile "trials/23/emea/sa-arbitration.book"
  let [src,_] := book.splitOn "\n\nReading \"both parties in writing\""
    | throw (IO.userError "arbitration input")
  let probe := fun (drop : String) => do
    let lines := (src.splitOn "\n").filter (!·.startsWith ("Yes \"" ++ drop ++ "\""))
    let d ← Surface.read ((String.intercalate "\n" lines) ++ "\n\nReading \"no approvals\"")
    d.query ⟨"[may] issue decision",["Chair","Date"]⟩
  let [(_, .absent)] ← get (probe "nothing") | throw (IO.userError "baseline")
  for name in ["on tribunal","party to arbitration"] do
    let [(_, .supported [_])] ← get (probe name) | throw (IO.userError "empty roster")
  IO.println "Arbitration · no approvals give no permission. Emptying either complete roster creates a permission."

private def referendum : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "trials/23/oceania/referendum.book"))
  let some first := d.source.per.head? | throw (IO.userError "referendum")
  let viaCounts : Definition := {first with clauses := [4,5,6].map fun n =>
    {label := s!"Size {n}", witnesses := [],
     tests := [.exactly n "state" {relation := "state approves"}]}}
  let small := {d.source with per := viaCounts :: d.source.per.drop 1}
  let run := fun (s : Source) => do
    let t ← (← s.check).run
    return t.reports.map fun r => r.results.getD []
  let raw ← get (run d.source)
  let counted ← get (run small)
  let minimum : Condition := .aggregate (.count .atLeast 4 "state") {relation := "state approves"}
  let threshold := {first with clauses := [{label := "Four or more", witnesses := [], tests := [minimum]}]}
  let direct ← get (run {d.source with per := threshold :: d.source.per.drop 1})
  let answers := fun (xs : List Hit) => (Law.Layers.tuples xs).mergeSort fun a b => a.text ≤ b.text
  expect (raw.map answers == counted.map answers && counted.map answers == direct.map answers) "bounded reformulation changed decisions"
  let grounds := fun (xs : List (List Hit)) =>
    xs.map fun hs => hs.countP (·.conclusion.name == first.head.name)
  expect (grounds raw == [0,360,24,24,120,24] && grounds counted == [0,1,1,1,1,1]) "permutations"
  expect (grounds counted == grounds direct) "direct threshold changed multiplicity"
  IO.println "Referendum · a single minimum preserves every tuple. Six approvals give 360 ordered grounds or one count ground."

private def funds : IO Unit := do
  let text := (← IO.FS.readFile "trials/12/market.ruleset").trimAsciiEnd.toString ++
    "\n\n" ++ (← IO.FS.readFile "trials/12/market.evidence")
  let good ← get (Surface.read text)
  let target : Atom := ⟨"fee due",["stall","1"]⟩
  let [(_, .supported _),(_, .absent)] ← get (good.query target)
    | throw (IO.userError "market baseline")
  let bad ← get (Surface.read (← change text "deduct 1 once if \"retain\" for \"stall\", \"D\""
    "deduct 4 once if \"effective\" for \"stall\""))
  expect (good.plan.program == bad.plan.program && good.plan.rows == bad.plan.rows) "different fee rules"
  rejects bad.run "deductions exceed the fund"
  for a in [target,⟨"effective",["stall"]⟩] do
    expect ((← get (good.inspect a)) == (← get (bad.inspect a))) "settlement affected inspection"
    let q := Search.mk a.name a.name []
    expect ((← get (good.anyOn q)).map SearchResult.answer ==
      (← get (bad.anyOn q)).map SearchResult.answer) "settlement affected roster"
  rejects (good.query target (some ⟨1,1⟩)) "no register"
  IO.println "Market · per-reading and final queries survive an overdraft. Settlement still fails."

private def appointments := r#"Roles
  "person" from "people"
  "office" from "offices"

Findings
  varying "person" did "apply" concerning "office"

In each reading
  "application" for "person", "office"
    under "Record" if "person" did "apply" concerning "office"
  "one application" for "office"
    under "One" if exactly 1 distinct "person" in "application"

Across readings
  "always one" for "office"
    under "Every" if every reading supports "one application"
  "common" for "person", "office"
    under "Always" if every reading supports "application"
  "one common" for "office"
    under "Count" if exactly 1 distinct "person" in "common"

Evidence
Domain "offices" contains "A"
Domain "people" contains "Ada", "Bea"
Complete "person" did "apply" concerning "office"

Reading "first"
Yes "Ada" did "apply" concerning "A"

Reading "second"
Yes "Bea" did "apply" concerning "A""#

private def quantifiers : IO Unit := do
  let d ← get (Surface.read appointments)
  let [(none,.supported _)] ← get (d.query ⟨"always one",["A"]⟩) | throw (IO.userError "per account")
  let [(none,.absent)] ← get (d.query ⟨"one common",["A"]⟩) | throw (IO.userError "no common person")
  let agreed ← get (Surface.read (← change appointments "Yes \"Bea\"" "Yes \"Ada\""))
  let [(none,.supported _)] ← get (agreed.query ⟨"one common",["A"]⟩) | throw (IO.userError "common person")
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
        ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (copy.source == d.source && (← get copy.run) == (← get d.run)) "changed quantifiers"
  let direct ← change appointments "in \"application\"" "in \"person\" did \"apply\" concerning \"office\""
  rejects (Surface.read direct) "name"
  IO.println "Applicants · one applicant in every reading can coexist with no common applicant. Counting an action uses a named adapter."

private def earliest : IO Unit := do
  let src := r#"Roles
  "file" from "files"
  "arrival" from "receipts"

Findings
  fixed "receipt" for "file", "arrival"
In "receipt" keep earliest "arrival" per "file"

In each reading
  "selected" for "file", "arrival"
    under "Copy" if "receipt"
  "single" for "file"
    under "First" if exactly 1 distinct "arrival" in "receipt"

Evidence
Domain "files" contains "F"
Domain "receipts" contains "X", "Y"
At 1 in "receipts" place "X"
At 2 in "receipts" place "Y"
Complete "receipt"
Yes "receipt" for "F", "X"
Yes "receipt" for "F", "Y""#
  let q := fun s => Surface.read s >>= (·.query ⟨"single",["F"]⟩)
  let [(_, .supported _)] ← get (q src) | throw (IO.userError "expected one earliest")
  let [(_, .absent)] ← get (q (← change src "At 2" "At 1")) | throw (IO.userError "tie")
  let one ← change src "\"arrival\"\nIn \"receipt\"" "\"arrival\" with one \"arrival\"\nIn \"receipt\""
  rejects (Surface.read one) "Found 2"
  let derived ← change src "In \"receipt\" keep" "In \"selected\" keep"
  rejects (Surface.read derived) "original findings"
  IO.println "Time · a count sees earliest receipts, with one sees both raw rows. Two labels at one instant count twice. A view cannot target a helper."

private def modularity : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "examples/subsidiaries.book"))
  let statement := r#"  import "Companies — chain of control" providing "direct control""#
  let copy := r#"  import "Companies — chain of control" using "middle" as "intermediate" providing "direct control""#
  let roles ← change d.source.text "\n\nFindings" "\n  \"middle\" from \"companies\"\n\nFindings"
  let renamed ← get (Surface.read (← change roles statement copy))
  let tuples := fun (x : Checked) => x.run.map fun t =>
    t.reports.map (fun r => Law.Layers.tuples (r.results.getD []))
  expect ((← get (tuples d)) == (← get (tuples renamed))) "renaming import"
  rejects (Surface.read (← change roles statement (statement ++ "\n" ++ copy))) "distinct relation names"
  let alt := Library.Paths.relation "Second path" "companies" "direct control" "also controls"
    "holding company" "subsidiary" "middle"
  let both ← change roles statement (statement ++ "\n  import \"Second path\" providing \"direct control\"")
  let linked ← get (loadWith (alt :: Edition.catalog) both)
  for r in (← get linked.run).reports do
    let xs := Law.Layers.tuples (r.results.getD [])
    let args := fun name => (xs.filter (·.name == name)).map Atom.args
    expect (args "controls" == args "also controls") "catalog specialization"
  IO.println "Imports · role renaming works. Two unnamed instances collide. Fresh public names in a Lean catalog let the same two clients agree."

def main : IO Unit := do
  extraRule
  prices
  guards
  arbitration
  referendum
  funds
  quantifiers
  earliest
  modularity
