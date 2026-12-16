import Law.Steps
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

private def flight : IO Unit := do
  let src ← IO.FS.readFile "experiments/calculations/flight.book"
  let d ← read src
  let answers := fun name => (d.query ⟨name,["Kite"]⟩).map (·.map (·.2.verdict))
  expect ((← get (answers "powered crew")) == [.yes,.unresolved,.no,.no,.yes]) "roster decision"
  expect ((← get (answers "stand down")) == [.no,.unresolved,.yes,.yes,.no]) "conditional complement"
  expect ((← get (answers "launch")) == [.yes,.unresolved,.no,.no,.no]) "computed count not consumed"
  expect ((← get (answers "request checks")) == [.no,.yes,.no,.no,.no]) "gap"
  let rows ← get (d.inspect ⟨"powered crew",["Kite"]⟩)
  expect (rows[1]? == some (some 2,.calculated "powered crew"
    (.uncovered [some ⟨"power settled",["Kite"]⟩]))) "missing group certificate"
  rejects (Surface.read (src.replace "\"power settled\" and not" "not")) "requires positive coverage"
  rejects (Surface.read (src.replace "over \"crew\"" "over \"ready\"")) "unconditional coverage"
  rejects (Surface.read (src.replace "in \"crew\"" "in \"ready\"")) "unconditional coverage"
  rejects (Surface.read (src.replace "over \"crew\"" "over \"launch\"")) "identical ordered roles"
  rejects (Surface.read (src.replace "decided as \"power settled\"" "decided as \"ready\"")) "distinct relation names"
  rejects (Surface.read (src.replace "under \"On duty\" if" "under \"On duty\" for some \"size\" if \"crew size\" and"))
    "unavailable calculation"
  rejects (Surface.read (src.replace "count \"pilot\"" "count \"ship\"")) "grouping role"
  rejects (Surface.read (src.replace "Complete \"assigned\"" "Complete \"crew size\"")) "crew size"
  let small ← get (Surface.read (src.replace ", \"4\"" ""))
  rejects small.run "outside counts"
  IO.println "Flight · conditional negation, empty groups, membership, units, cycles and finite codomains"

private def registered : IO Unit := do
  let src ← IO.FS.readFile "experiments/calculations/flight.book"
  let src := src.replace "Roles" r#"Roles
  "start" from "starts"
  "end" from "ends"
  "event" from "times""#
  let src := src.replace "Findings" r#"Findings
  fixed "period" for "start", "end"
  fixed "delivery" for "event""#
  let src := src.replace "In each reading" r#"In each reading
  "entry" for "start", "end", "event"
    under "Watch" if "period" and "delivery""#
  let src := src.replace "Evidence" r#"Register
Keep each trigger separate
For each "period" from "start" through "end"
  look for "entry" dated by "event" for that same record
  if absent at expiry
  derive "late" for "start", "end"

After the register
  "reconsider" for "ship"
    under "After expiry" for some "start", "end"
      if "late" and "power settled" and not "powered crew"

Across readings
  "never reconsider" for "ship"
    under "Every roster settled" if every reading supports "power settled" and no reading supports "reconsider"

Evidence
Domain "starts" contains "one"
Domain "ends" contains "two"
Domain "times" contains "day"
At 1 in "starts" place "one"
At 2 in "ends" place "two"
At 2 in "times" place "day"
Complete "period"
Complete "delivery"
Yes "period" for "one", "two""#
  let d ← get (Surface.read src)
  let votes := fun (book : Checked) name t => do
    let rows ← book.query ⟨name,["Kite"]⟩ (some ⟨t,t⟩)
    return rows.map (·.2.verdict)
  expect ((← get (votes d "reconsider" 1)) == List.replicate 5 .pending) "unsettled register"
  expect ((← get (votes d "reconsider" 2)) == [.no,.unresolved,.yes,.yes,.no]) "lost coverage after register"
  expect ((← get (votes d "never reconsider" 2)) == [.unresolved]) "lost summary guard"
  let first ← get (Surface.read ((src.splitOn "\n\nReading \"One ready").headD ""))
  expect ((← get (votes first "never reconsider" 2)) == [.yes]) "lost summary certificate"
  rejects (Surface.read (src.replace "if \"late\" and \"power settled\" and" "if \"late\" and")) "requires positive coverage"
  IO.println "Register · pending results, carried keys and guarded summaries"

private def grid : IO Unit := do
  let src ← IO.FS.readFile "experiments/calculations/flight.book"
  let header := ((src.splitOn "\n\nReading ").headD "").replace "contains \"Kite\"" "contains \"Kite\", \"Lark\""
  let mut readings := #[]
  for mask in [:64] do
    let mut facts := ["Reading " ++ quote (toString mask)]
    for (i,x) in [(0,"Ada"),(2,"Bo"),(4,"Cy")] do
      let yes := mask.testBit i
      let no := mask.testBit (i+1)
      if yes || no then
        facts := facts ++ ["Yes " ++ (Atom.mk "assigned" ["Kite",x]).text]
        if yes != no then
          facts := facts ++ ["Yes " ++ (Atom.mk "reading" ["Kite",x,if yes then "5" else "2"]).text]
    -- An independently settled group in the same reading.
    facts := facts ++ ["Yes \"assigned\" for \"Lark\", \"Ada\"", "Yes \"reading\" for \"Lark\", \"Ada\", \"5\""]
    readings := readings.push (String.intercalate "\n" facts)
  let text := String.intercalate "\n\n" (header :: readings.toList)
  for q in ["any","every","nonempty and every","majority","at least 2","exactly 1","fewer than 2","more than 1","at most 1"] do
    let d ← get (Surface.read (text.replace "at least 2 \"ready\"" (q ++ " \"ready\"")))
    for group in ["Kite","Lark"] do
      let question ← get (Question.parse (q ++ " \"ready\" over \"crew\" holding \"ship\" = " ++ quote group))
      let votes := (← get (d.ask question)).answers.votes
      let answers ← get (d.query ⟨"powered crew",[group]⟩)
      expect (votes.length == 64 && votes == answers.map (fun (i,a) => (i,a.verdict))) (q ++ " " ++ group)
  IO.println "1,152 query and rule decisions agree · nine quantifiers, two groups, 64 evidence configurations"

private def ledger : IO Unit := do
  let src ← IO.FS.readFile "experiments/calculations/ledger.book"
  let d ← read src
  let [_,paid] ← get (Explanation.initial d) | throw (IO.userError "expected two ledger states")
  let rows := paid.contributions.lookup ⟨"current balance",["A","5"]⟩
  expect (rows == some [⟨"ledger",["A","R1","2"]⟩,⟨"ledger",["A","R2","3"]⟩]) "lost receipt evidence"
  let text ← IO.FS.readFile "experiments/calculations/ledger.steps"
  let contract ← get (Steps.Contract.parse text)
  let m ← get (Steps.compile d contract)
  let post := fun id n => Atom.mk "submitted" ["A",id,n]
  let [first,again,last] ← get (Steps.replay m 1 [post "R1" "2",post "R1" "2",post "R2" "3"])
    | throw (IO.userError "lost journal")
  let has := fun (hs : List Hit) a => hs.any (·.conclusion == a)
  expect (first.after.state == again.after.state && has again.grounds ⟨"current balance",["A","2"]⟩)
    "duplicate receipt changed total"
  expect (has last.after.hits ⟨"current balance",["A","5"]⟩ &&
    has last.after.hits ⟨"paid up",["A"]⟩ && has last.after.hits ⟨"outstanding",["B"]⟩) "incorrect ledger"
  rejects (Steps.step last.after (post "R3" "2")) "outside credits"
  rejects (Steps.step first.after (post "R1" "3")) "conflicting payloads"
  rejects (Surface.read (src.replace "\"payment\" from \"credits\"" "\"payment\" from \"receipts\"")) "changes unit"
  let more := src.replace "\n\nEvidence" "\n  \"rows\" for \"account\", \"balance\" = count \"balance\" in \"current balance\"\n\nEvidence"
  let chain := ((more.replace "Roles\n" "Roles\n  \"n\" from \"counts\"\n").replace
    "\"rows\" for \"account\", \"balance\"" "\"rows\" for \"account\", \"n\"").replace
    "Evidence\n" "Evidence\nDomain \"counts\" contains \"0\", \"1\"\n"
  let two ← get (Surface.read chain)
  for account in ["A","B"] do
    let rows ← get (two.query ⟨"rows",[account,"1"]⟩)
    expect (rows.map (·.2.verdict) == [.yes,.yes]) "one value even for an empty ledger"
  let wrong ← get (Surface.read more)
  rejects wrong.run "outside credits"
  let cycle := src.replace "total \"payment\" over \"receipt\" in \"ledger\"" "count \"balance\" in \"current balance\""
  rejects (Surface.read cycle) "unavailable calculation"
  IO.println "Ledger · stable duplicate events, protected IDs, unit checks, rejection and replay"

/-- One total comes from fixed findings and one from a library algorithm.
    Their consumer is an ordinary rule comparing the two bound values. -/
private def conserved : IO Unit := do
  let rules ← IO.FS.readFile "examples/shares.ruleset"
  let facts ← IO.FS.readFile "examples/shares.evidence"
  let src := (rules.trimAsciiEnd.toString ++ "\n\n" ++ facts).replace "Roles" r#"Roles
  "before total" from "units"
  "after total" from "units""#
  let d ← get (Surface.read (src.replace "\n\nAcross readings" r#"
  "preserved" for "asset", "instant"
    under "Total on each side" for some "before total", "after total"
      if "opening total" and "closing total" and "before total" equals "after total"

Calculations
  "closing total" for "asset", "instant", "after total" = total "amount" over "holder" in "closing units"
  "opening total" for "asset", "before total" = total "amount" over "holder" in "opening units"

Across readings"#))
  for t in ["morning","night"] do
    for a in [Atom.mk "preserved" ["orchard",t],Atom.mk "closing total" ["orchard",t,"6"]] do
      let answers ← get (d.query a)
      expect (answers.map (·.2.verdict) == [.yes,.yes]) "library and local calculations diverged"
  IO.println "Shares · opening and closing totals agree across two instants and two readings"

def main : IO Unit := do
  flight
  registered
  grid
  ledger
  conserved
