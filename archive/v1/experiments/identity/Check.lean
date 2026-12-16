import Law.AuditReport
open Law.Book Law.Rel

private def get (v : Except String α) : IO α := do
  match v with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def check (ok : Bool) (msg : String) : IO Unit :=
  unless ok do throw (IO.userError msg)

private def reject (v : Except String α) (fragments : Names) : IO Unit := do
  let .error msg := v | throw (IO.userError ("expected rejection " ++ toString fragments))
  check (fragments.all (fun x => msg.contains x)) msg

private def roundTrip (raw : String) : IO Checked := do
  let d ← get (Surface.read raw)
  let trace ← get d.run
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      check (copy.source == d.source && (← get copy.run) == trace) "changed on round trip"
  return d

private def orders : IO Unit := do
  let raw ← IO.FS.readFile "experiments/identity/orders.book"
  let d ← roundTrip raw
  let trace ← get d.run
  let expected : List Names := [["A"],["A"],["A","B"],[],["A"],["A"],["A"]]
  let duty := (Action.mk .must "Kim" "deliver" (some "Jo") "crate" (some "Tue")).atom
  check (trace.reports.length == expected.length) "reading count"
  for ((report,settled),i) in (trace.reports.zip expected).zipIdx do
    let some hits := report.results | throw (IO.userError "pending")
    let facts := Law.Layers.tuples hits
    let ids := fun (k : String) => (facts.filter (·.name == k)).flatMap Atom.args
    check (ids "discharged" == settled) "allocation"
    check (facts.countP (· == duty) == 1) "duty projection"
    check (hits.countP (·.conclusion.name == "claim") == (if i == 6 then 1 else 2)) "grounds"
    check (facts.countP (·.name == "claim") == (if i == 0 || i == 6 then 1 else 2)) "identity"
    check (hits.countP (·.conclusion.name == "contested") == (if i == 3 then 2 else 0)) "ordered witnesses"
  let claim := "claim"
  let [first,second,_,_,_,_,_] ← get (d.anyOn ⟨claim,claim,[]⟩) | throw (IO.userError "rows")
  let some [m] := first.members | throw (IO.userError "duplicate roster member")
  check (m.membership.length == 2 && second.members.map List.length == some 2) "membership grounds"
  let conflict := fun s => Surface.read (raw.trimAsciiEnd.toString ++ "\n" ++ s)
  reject (conflict r#"Yes "delivery" for "R", "Jo", "Kim", "crate", "Wed""#)
    ["Reading 7","conflicting payloads","delivery","Tue","Wed"]
  reject (conflict r#"Yes "statement" for "P", "Kim", "Jo", "crate", "Wed", "Mon""#)
    ["conflicting payloads","statement ID","Tue","Wed"]
  let bad ← get (Surface.read (raw.replace "\"Q\", \"Kim\", \"Jo\"" "\"Q\", \"Jo\", \"Kim\""))
  reject bad.run ["Reading 1","conflicting payloads","claim","order","A"]
  reject (bad.query ⟨"discharged",["B"]⟩) ["conflicting payloads"]
  let extra := (Atom.mk "delivery" ["R","Jo","Kim","crate","Wed"],true)
  reject (d.plan.initial {d.plan.base with fixed := extra :: d.plan.base.fixed}) ["conflicting payloads"]
  -- Change only the credit provider. Keep every other statement and clause.
  let some line := (raw.splitOn "\n").find? (·.contains "Allocation — exclusive")
    | throw (IO.userError "missing provider")
  let shared := ((raw.replace (line ++ "\n") "").replace "\n\nIn each reading"
    "\n  varying \"assigned\" for \"receipt\", \"order\"\n\nIn each reading").replace
      "In each reading" "In each reading\n  \"credited\" for \"receipt\", \"order\"\n    under \"Shared performance\" if \"assigned\""
  let alternate ← roundTrip shared
  let some (_,Answer.supported _) := (← get (alternate.query ⟨"discharged",["B"]⟩))[3]?
    | throw (IO.userError "shared delivery")
  IO.println "Orders · 7 readings, independent grounds, exclusive and shared performance"

private def grants : IO Unit := do
  let raw ← IO.FS.readFile "experiments/identity/grants.book"
  let d ← roundTrip raw
  let q ← get (Search.parse r#"any "active grant" over "candidate" holding "scope" = "archive" holding "holder" = "Mae""#)
  let results ← get (d.anyOn q)
  let [yes,gap,no,empty] := results | throw (IO.userError "expected four readings")
  let .supported [ground] := yes.answer | throw (IO.userError "open member hid support")
  check (ground.conclusion.args == ["Mae","archive","G","close"]) "wrong witness"
  check (gap.answer == .uncovered [some ⟨"covered",["H","close"]⟩]) "missing key"
  let some [a,b] := gap.members | throw (IO.userError "lost roster")
  check (a.answer == .absent && a.required == [some ⟨"covered",["G","close"]⟩] &&
    b.answer == gap.answer) "coverage certificate"
  check (no.answer == .absent && no.members.map List.length == some 1 &&
    empty.answer == .absent && empty.members == some []) "empty certificate"
  let order ← get (Surface.read (raw.replace "contains \"G\", \"H\"" "contains \"H\", \"G\""))
  check ((← get (order.anyOn q)).map SearchResult.answer == results.map SearchResult.answer) "order"
  for lang in [Surface.Language.en,.he] do
    check ((Surface.searchReport lang d results).2 == 2 && (Surface.searchReport lang d [yes]).2 == 0) "status"
  reject (d.anyOn {q with fixed := q.fixed ++ q.fixed}) ["duplicate"]
  reject (d.anyOn {q with fixed := [("issuer","Kai")]}) ["unknown fixed"]
  reject (d.anyOn {q with fixed := [("holder","archive")]}) ["outside"]
  reject (d.anyOn {q with roster := "active grant"}) ["unconditional coverage"]
  reject (d.anyOn {q with test := "effective"}) ["ordered roles"]
  let k := "key \"revocation\" for \"mandate\", \"notice\""
  for bad in ["key \"revocation\" for \"notice\", \"notice\"","key \"revocation\" for \"holder\"","key \"missing\" for \"notice\""] do
    reject (Surface.read (raw.replace k bad)) ["key"]
  let append := fun x => Surface.read (raw.trimAsciiEnd.toString ++ "\n" ++ x)
  reject (append r#"Yes "council.instrument" for "G", "Kai", "Mae", "archive", "open""#)
    ["council.instrument","mandate","conflicting payloads"]
  let extra := "Yes \"revocation\" for \"N\", \"G\", \"open\"\nYes \"revocation\" for \"N\", "
  discard <| get (append (extra ++ "\"H\", \"close\""))
  reject (append (extra ++ "\"G\", \"close\"")) ["revocation","conflicting payloads"]
  let alien := {Library.Grants.issuance with keys := [⟨"revocation",["grant"]⟩]}
  reject (loadWith [alien,Library.History.persistence] raw) ["key relation"]
  let text := r#"any "a over b" over "c holding d" holding "e = f" = "g over h""#
  check ((← get (Search.parse text)) == ⟨"c holding d","a over b",[("e = f","g over h")]⟩) "quoted separators"
  let he ← get (Hebrew.convert true text)
  check ((← get (Hebrew.convert false he)) == text) "Hebrew question"
  reject (Search.parse (text.dropEnd 1).toString) ["roster"]
  IO.println "Grants · named import, composite keys, scoped evidence, partial and empty rosters"

private def stages : IO Unit := do
  let rules ← IO.FS.readFile "trials/12/desk.ruleset"
  let d ← get (Surface.read (rules.trimAsciiEnd.toString ++ r#"

Across readings
  "review" for "file"
    under "Consensus" if every reading supports "route for review"

Evidence
Domain "files" contains "A"
Domain "starts" contains "first"
Domain "ends" contains "last"
Domain "receipts" contains "now"
At 1 in "starts" place "first"
At 3 in "ends" place "last"
At 2 in "receipts" place "now"
Complete "period"
Complete "receipt"
Complete "complete form"
Yes "period" for "A", "first", "last"

Reading "No reply"
No "receipt" for "A", "now""#))
  let [early] ← get (d.anyOn ⟨"qualifying reply","qualifying reply",[]⟩) | throw (IO.userError "early")
  check (early.members == some []) "pre-register roster"
  reject (d.anyOn ⟨"route for review","review",[]⟩) ["same stage"]
  for name in ["route for review","review"] do
    let q : Search := ⟨name,name,[]⟩
    let [waiting] ← get (d.anyOn q (some ⟨1,1⟩)) | throw (IO.userError "pending")
    let [done] ← get (d.anyOn q (some ⟨3,3⟩)) | throw (IO.userError "settled")
    check (waiting.members.isNone && waiting.answer == .pending && done.index.isNone == (name == "review") &&
      (done.answer matches .supported [_])) "stage or cutoff"
  let nested ← get (Question.parse r#"every reading supports every "route for review" over "route for review""#)
  let waiting ← get (d.ask nested (some ⟨1,1⟩))
  let done ← get (d.ask nested (some ⟨3,3⟩))
  check (waiting.across == some (.every,none) && (Surface.responseReport .en d waiting).2 == 2 &&
    done.across == some (.every,some ⟨1,1,1⟩)) "pending treated as empty or settled"
  IO.println "Registers · unfinished stages stay pending, final answers retain their scope"

def main : IO Unit := do
  orders
  grants
  stages
