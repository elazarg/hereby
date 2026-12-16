import Law.AuditReport
import Law.Explanation

open Law.Rel Law.Book

/-- For any observed total, the tested comparison recognizes exactly a strict majority. -/
theorem majority_iff {env : Env} {x : String} {n total : Nat}
    (h : (value env x >>= quantity) = .ok n) :
    (Measure.total [.role 2 x] .above x "elector").test env total = .ok true ↔ total / 2 < n := by
  unfold Measure.test sumTerms
  cases he : value env x with
  | error => simp [he, Bind.bind, Except.bind] at h
  | ok s =>
    simp [he, Bind.bind, Except.bind] at h
    simp [List.foldlM, he, Bind.bind, Except.bind, h, pure, Except.pure, Bound.test]
    omega

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def check (b : Bool) (msg : String) : IO Unit :=
  unless b do throw (IO.userError msg)

private def rejects (e : Except String α) (why : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("accepted invalid case " ++ why))
  check (msg.contains why) msg

private def inspectBook (raw : String) : IO Checked := do
  let d ← get (Surface.read raw)
  let trace ← get d.run
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let back ← get (Surface.read page.text)
      check (back.source == d.source && (← get back.run) == trace) "round trip"
  let p := d.plan
  for row in p.rows do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let expected ← get (p.first.run r.frame (r.lookup []))
    check (Law.Indexed.run? p.first r == some expected) "index changed grounds or fell back"
  return d

private def supported (d : Checked) (name : String) : IO (List (List Names)) := do
  return (← get d.run).reports.map fun row =>
    (row.results.getD []).filterMap fun h =>
      if h.conclusion.name == name then some h.conclusion.args else none

private def terms : IO Unit := do
  let huge := 10^40
  let g : Guard := .numeric ⟨[.role 3 "a + b",.role 1 "a + b",.amount huge "x = y"],
    .equal,[.role 5 "z"]⟩
  check (guard? ("  " ++ g.text) == some g && g.args == ["a + b","a + b","z"]) "quoted terms"
  let value ← get (checkGuard ⟨[],[],[],[],[],none⟩ ⟨[],[]⟩ (fun _ => .error "unexpected read")
    [("a + b",toString huge),("z",toString huge)] g)
  check value "large natural or repeated term"
  for s in [r#""a" + 2 "u" = 2 × "b" + 1 "u""#, r#"2 × "a" is less than "a" + "b""#,
            r#""a" exceeds 7 "u""#, r#""a" is less than "b""#] do
    let some (.numeric c) := guard? ("  " ++ s) | throw (IO.userError s)
    check (c.text == s) "numeric recovery"
  for s in [r#"3 × "x" = 2"#,r#""x" = "x" + "#,r#"1 × "x" = "x""#,
            r#"02 × "x" = "x""#,r#""x" = "y" = "z""#,r#""x" × "y" = "z""#] do
    check ((guard? ("  " ++ s)).isNone) ("invalid syntax " ++ s)

private def ballots (raw : String) : IO Unit := do
  let d ← inspectBook raw
  check ((← supported d "elected outright") == [[["P","Ada"]],[],[]]) "variable turnout"
  let rows ← get (Explanation.initial d)
  let operands := rows.map fun r => r.attempts.filterMap fun a =>
    if a.tests.head?.any (·.passed) && a.hit.conclusion.args == ["P","Ada"] then
      a.tests.getLast?.bind (·.totals) else none
  check (operands == [[(90,85)],[(90,90)],[(102,126)]]) "missing or incorrect operands"
  let test := r#"2 × "votes" exceeds total "votes" over "candidate" in "received""#
  let change := fun s => Surface.read (raw.replace test s)
  rejects (change (test.replace "2 ×" "0 ×")) "positive"
  rejects (change (test.replace "over \"candidate\"" "over \"votes\"")) "distinct columns"
  rejects (change (test ++ " using \"votes\" as \"candidate\"")) "another sort"
  rejects (change (test.replace "received" "elected outright")) "while defining"
  rejects (change (test.replace "2 ×" "1 \"months\" +")) "requires domain"
  rejects (Surface.read (raw.replace ", \"51\"\nComplete" ", \"51\", \"05\"\nComplete")) "natural quantity"
  rejects (Surface.read (raw.replace "Yes \"received\" for \"P\", \"Ada\", \"51\"\n" "")) "Found 0"
  let people := (List.range 30).map fun i => s!"p{i}"
  let page := (raw.splitOn "Domain \"people\"").headD "" ++
    "Domain \"people\" contains " ++ namesText people ++
    "\nDomain \"votes\" contains \"1\", \"30\"\nComplete \"received\"\n\nReading \"Many\"\n" ++
    String.intercalate "\n" (people.map fun x =>
      "Yes \"received\" for " ++ namesText ["P",x,if x == "p0" then "30" else "1"])
  let many ← get (Surface.read page)
  check ((← supported many "elected outright") == [[["P","p0"]]]) "roster size"

private def grouping (raw : String) : IO Unit := do
  let d ← inspectBook raw
  check ((← supported d "jump allowed") == [[["Mira"]],[["Sol"]]]) "cross-group or duplicate support"
  let tests := d.plan.program.rules.flatMap Rule.tests
  let some test := tests.find? (fun g => g.read?.any (·.1 == .aggregate)) | throw (IO.userError "missing total")
  check (test.args == ["cost","pilot"]) "local aggregate roles escaped"
  let withGate := raw.replace "  \"available\" for \"pilot\", \"cell\", \"charge\"" r#"  "participates" for "pilot"
    under "On board" for some "cost" if "jump costs"
  "available" for "pilot", "cell", "charge"
    only when "participates""#
  rejects (Surface.read withGate) "summing requires unconditional coverage"
  let grid := d.plan.base.frame
  let openAsk : Lookup := fun a =>
    if a.args == ["Sol","B","4"] then .error "unknown cell" else .ok true
  rejects (checkGuard d.plan.program grid openAsk [("cost","2"),("pilot","Sol")] test) "unknown cell"
  let modified := (raw.replace "over \"cell\" in \"available\"" "over \"cell\" in \"available\" using \"other\" as \"cell\"").replace
    "  \"cell\" from" "  \"other\" from \"cells\"\n  \"cell\" from"
  rejects (Surface.read modified) "expected witnesses"

private def imports : IO Unit := do
  let lib : Interface := {
    key := "Load"
    roles := [("team","teams"),("member","players"),("load","weight")]
    parameters := ["teams","players","weight"]
    exports := [⟨⟨"carry",["team","member","load"]⟩,true,none⟩]
    rules := r#"  "heavy" for "team"
    under "Threshold" if 6 "weight" is at most total "load" over "member" in "carry""# }
  let client := r#"Roles
  "squad" from "groups"
  "player" from "people"
  "mass" from "kilos"
  "other" from "groups"

Findings
  import "Load" using "squad" as "team" using "player" as "member" using "mass" as "load" named "pack"

In each reading
  "limit reached" for "other"
    under "Local cap" if 6 "kilos" is at most total "mass" over "player" in "pack.carry" using "other" as "squad"

Evidence
Domain "groups" contains "A", "B"
Domain "people" contains "Jo", "Kai"
Domain "kilos" contains "2", "3"
Complete "pack.carry"

Reading "Different squads"
Yes "pack.carry" for "A", "Jo", "3"
Yes "pack.carry" for "A", "Kai", "3"
Yes "pack.carry" for "B", "Jo", "2""#
  let linked ← get (loadWith [lib] client)
  let [row] := (← get linked.run).reports | throw (IO.userError "expected one report")
  check ((row.results.getD []).map Hit.conclusion ==
      [⟨"pack.heavy",["A"]⟩,⟨"limit reached",["A"]⟩]) "unit, index or key substitution"
  let bad := client.replace "  \"other\" from" "  \"substitute\" from \"people\"\n  \"other\" from"
  rejects (loadWith [lib] ((bad.replace "for \"other\"" "for \"other\", \"substitute\"").replace
    "using \"other\" as \"squad\"" "using \"other\" as \"squad\" using \"substitute\" as \"player\"")) "without rebinding"

def main : IO Unit := do
  imports
  terms
  ballots (← IO.FS.readFile "experiments/quantities/ballot.book")
  grouping (← IO.FS.readFile "experiments/quantities/relay.book")
  let raw ← IO.FS.readFile "experiments/quantities/charges.book"
  let d ← inspectBook raw
  check ((← supported d "exactly two thirds") == [[["tea"]],[]]) "ratio"
  rejects (Surface.read (raw.replace "\"fee\" from \"credits\"" "\"fee\" from \"days\"")) "across domains"
  IO.println "Exact quantities · bilingual recovery, indexed equivalence, scope, coverage, groups and arithmetic"
