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

private def vectors : Nat → List (List Verdict)
  | 0 => [[]]
  | n+1 => (vectors n).flatMap fun xs => [Verdict.yes,.no,.unresolved].map (· :: xs)

/-- Enumerate both completions of each open answer, independently of the
    bounds implementation. Preserve known true and false answers. -/
private def completions : List Verdict → List Nat
  | [] => [0]
  | x :: xs =>
    let counts := completions xs
    match x with
    | .yes => counts.map (· + 1)
    | .no => counts
    | .unresolved => counts ++ counts.map (· + 1)
    | .pending => []

private def truth (n k : Nat) : Quantifier → Bool
  | .any => k > 0
  | .every => k == n
  | .nonemptyEvery => n > 0 && k == n
  | .majority => 2*k > n
  | .count .equal m => k == m
  | .count .above m => k > m
  | .count .below m => k < m
  | .count .atMost m => k ≤ m
  | .count .atLeast m => k ≥ m

private def comparisons : List Quantifier :=
  (List.range 8).flatMap fun n =>
    [Bound.below,.atMost,.equal,.atLeast,.above].map fun op => .count op n

private def grid : IO Unit := do
  let qs := [Quantifier.any,.every,.nonemptyEvery,.majority] ++ comparisons
  let mut cases := 0
  for q in qs do
    expect (q.evaluate (tally none) == .pending &&
      q.evaluate (tally (some [.yes,.pending])) == .pending) "blocked stage"
    let raw := q.text ++ " \"a over b\" over \"c holding d\" holding \"x = y\" = \"z\""
    let he ← get (Hebrew.convert true raw)
    let back ← get (Hebrew.convert false he)
    expect (back == raw && (← get (Question.parse back)) ==
      ⟨none,.roster q ⟨"c holding d","a over b",[("x = y","z")]⟩⟩) raw
  for n in [:7] do
    for xs in vectors n do
      let counts := completions xs
      let votes := tally (some xs)
      for q in qs do
        let results := counts.map fun k => truth n k q
        let want := if results.all id then Verdict.yes else if results.any id then .unresolved else .no
        expect (q.evaluate votes == want) q.text
        cases := cases + 1
  expect (cases == 48092) "incomplete sweep"
  IO.println s!"{cases} comparisons · 0–6 candidates, 44 questions against all independent completions"

private def ask (d : Checked) (s : String) : IO Response := do
  get (d.ask (← get (Question.parse s)))

private def crew : IO Unit := do
  let source ← IO.FS.readFile "experiments/quantification/crew.book"
  let d ← get (Surface.read source)
  let trace ← get d.run
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let back ← get (Surface.read page.text)
      expect (back.source == d.source && (← get back.run) == trace) "threshold round trip"
  let rows ← get (Explanation.initial d)
  let sizes := rows.map fun row => row.attempts.filterMap fun a =>
    if a.hit.label == "Two or three pilots" then some (a.passed,a.tests.filterMap (·.count)) else none
  expect (sizes == [[(true,[3,3])],[(true,[3,3])],[(true,[3,3])],[(false,[0,0])],[(false,[4,4])]]) "crew counts"
  let some row := rows.head? | throw (IO.userError "no crew")
  let some attempt := row.attempts.find? (·.hit.label == "Two or three pilots") | throw (IO.userError "no threshold")
  expect (attempt.tests.all (fun t => t.contributors.length == 3)) "duplicate volunteer"
  for row in d.plan.rows do
    let r := {d.plan.base with fixed := d.plan.base.fixed ++ row.facts}
    expect (Law.Indexed.run? d.plan.first r == some (← get (d.plan.first.run r.frame (r.lookup [])))) "index"
  let query := "\"ready\" over \"crew\""
  let requested ← ask d ("at least 2 " ++ query)
  expect (requested.answers.votes.map Prod.snd == [.yes,.unresolved,.no,.no,.yes]) "two pilots"
  expect ((Surface.responseReport .en d requested).2 == 2) "unresolved status"
  let allRows ← ask d ("every reading supports every " ++ query)
  expect (allRows.answers.votes.map Prod.snd == [.unresolved,.no,.no,.yes,.yes]) "every"
  expect (allRows.across == some (.every,some ⟨5,2,3⟩)) "lost per-reading bounds"
  expect ((Surface.responseReport .he d allRows).2 == 0) "counterexample hidden by gap"
  let present ← ask d ("nonempty and every " ++ query)
  expect (present.answers.votes.map Prod.snd == [.unresolved,.no,.no,.no,.yes]) "vacuity"
  let allSome ← ask d ("some reading supports majority " ++ query)
  expect (allSome.across == some (.some,some ⟨5,2,3⟩)) "nested question"
  let ground ← ask d "more than half of the listed readings support \"flight roster\" for \"Kite\""
  expect (ground.across == some (.majority,some ⟨5,3,3⟩)) "majority of readings"
  let partialRoster ← get (Question.parse "every \"crew\" over \"ready\"")
  rejects (d.ask partialRoster) "unconditional coverage"
  rejects (Surface.read (source.replace "at least 2 distinct" "at least 02 distinct")) "02 distinct"
  let badCount := source.replace "\n\nEvidence" "\n  \"unsafe\" for \"ship\"\n    under \"bad\" if at most 1 distinct \"pilot\" in \"ready\"\n\nEvidence"
  rejects (Surface.read badCount) "unconditional coverage"
  let generated ← get (Surface.read (← IO.FS.readFile "experiments/reports/choices.book"))
  let weighted ← get (Question.parse "more than half of the listed readings support \"can open\" for \"chosen\"")
  rejects (generated.ask weighted) "explicit list"
  for s in ["at least 01 ","every","exactly -1 ","all ","at least "] do
    rejects (Question.parse (s ++ query)) "expected"
  IO.println "Crew · duplicate grounds, bounds, empty roster, missing coverage and two levels of quantification"

private def guards : IO Unit := do
  let src ← IO.FS.readFile "experiments/quantification/crew.book"
  for q in comparisons do
    let .count op n := q | throw (IO.userError "comparison")
    let test := q.text ++ " distinct \"pilot\" in \"crew\""
    let some (.count op' n' _,_) := Measure.parse? test | throw (IO.userError test)
    expect (op == op' && n == n') "count parse"
    let copy ← get (Surface.read (src.replace "at least 2 distinct" (q.text ++ " distinct")))
    let results ← get (copy.query ⟨"flight roster",["Kite"]⟩)
    let actual := results.map fun (_,a) => a matches .supported _
    expect (actual == [3,3,3,0,4].map (fun k => truth 4 k q && k ≤ 3)) "rule predicate"
  IO.println "Count guards · all five comparisons, zero to seven, 200 evaluations"

private def watch : IO Unit := do
  let src ← IO.FS.readFile "experiments/quantification/watch.book"
  let questions := (← IO.FS.readFile "experiments/quantification/watch.queries").trimAscii.toString.splitOn "\n"
  let d ← get (Surface.read src)
  let responses ← questions.mapM (ask d)
  expect (responses.map (·.across) == [some (.every,some ⟨2,2,2⟩),
    some (.every,some ⟨2,1,1⟩),some (.every,some ⟨2,1,1⟩)]) "lost correlation"
  for who in ["Ada","Bo"] do
    let [(none,.absent)] ← get (d.query ⟨"always on watch",[who]⟩)
      | throw (IO.userError "a common keeper")
  let repeated ← get (Question.parse "every reading supports \"always on watch\" for \"Ada\"")
  rejects (d.ask repeated) "per-reading"
  let all ← get (Surface.read (src.replace "choose one" "choose any subset"))
  let some question := questions.head? | throw (IO.userError "missing question")
  expect ((← ask all question).across == some (.every,some ⟨4,2,2⟩)) "invented correlation"
  -- A missing mandatory cell used only in the final block cannot affect the earlier stage.
  let late := (src.replace "Findings\n" "Findings\n  fixed \"paid\" for \"keeper\"\n").replace
    "if every reading" "if \"paid\" and every reading"
  let bad ← get (Surface.read late)
  rejects bad.run "no finding"
  rejects (bad.query ⟨"always on watch",["Ada"]⟩) "no finding"
  expect ((← ask bad question).across == some (.every,some ⟨2,2,2⟩)) "late validation leaked"
  IO.println "Watch · joint alternatives preserve one keeper per night without identifying a common keeper"

def main : IO Unit := do
  grid
  crew
  guards
  watch
