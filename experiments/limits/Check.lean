import Law.AuditReport
import Law.Explanation

open Law.Book Law.Rel

private def get (v : Except String α) : IO α := do
  match v with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

private def check (ok : Bool) (msg : String) : IO Unit :=
  unless ok do throw (IO.userError msg)

private def orders : IO Unit := do
  let raw ← IO.FS.readFile "experiments/limits/orders.book"
  let d ← get (Surface.read raw)
  let trace ← get d.run
  let duty := (Action.mk .must "Kim" "deliver" (some "Jo") "crate" (some "Wed")).atom
  let expected : List (Names × Names × Names) := [
    (["A"], ["A"], []), (["A","B"], ["A"], []), (["A","B"], ["A","B"], []),
    (["A","B"], [], ["R"]), (["A","B"], ["A"], [])]
  check (trace.reports.length == expected.length) "reading count"
  let mut baseline : Option (List Hit) := none
  for (report,(orders,kept,conflict)) in trace.reports.zip expected do
    let some hits := report.results | throw (IO.userError "unsettled")
    let old := hits.filter fun h =>
      ["promised",duty.name,"promise kept"].contains h.conclusion.name
    if let some earlier := baseline then check (earlier == old) "changed original grounds"
    baseline := some old
    let facts := Law.Layers.tuples hits
    let ids := fun (k : String) =>
      ((facts.filter (·.name == k)).filterMap (·.args.head?)).mergeSort
    check (hits.countP (·.conclusion == duty) == 2 && facts.countP (· == duty) == 1)
      "expected one duty tuple with two grounds"
    check (facts.filter (·.name == "promise kept") == [⟨"promise kept",duty.args⟩]) "base fulfillment"
    check (ids "claim" == orders && ids "discharged" == kept &&
      ids "double allocation" == conflict) "allocation"
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      check (copy.source == d.source && (← get copy.run) == trace) "changed on round trip"
  IO.println "Orders · identical promise traces in five cases, distinct claim and receipt results"
  -- Same positive evidence, larger complete domain. Compare the first row.
  let first := (raw.splitOn "\n\nReading ").take 2
  let wider := fun (n : Nat) =>
    (String.intercalate "\n\nReading " first).replace
      "Domain \"orders\" contains \"A\", \"B\""
      ("Domain \"orders\" contains \"A\", \"B\"" ++ String.join
        ((List.range (n-2)).map fun i => ", \"unused" ++ toString i ++ "\""))
  for n in [181,182] do
    let sparse ← get (Surface.read (wider n))
    let result ← get sparse.run
    check (result.reports == trace.reports.take 1) "unused orders changed results"
    let label := "One receipt cannot cover two orders"
    let page ← get (Explanation.page sparse 1 label 0 3)
    check (page.total == 2*n*n && page.nextOffset == some 3 && page.truncated &&
      page.attempts.length == 3) "first page"
    let last ← get (Explanation.page sparse 1 label (page.total-1) 3)
    check (!last.truncated && last.attempts.length == 1) "last page"
    let p := sparse.plan
    let some row := p.rows.head? | throw (IO.userError "reading")
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let some clause := p.program.rules.find? (·.label == label) | throw (IO.userError "clause")
    let some joined := Law.Indexed.candidates p.program r.frame
      (Std.HashMap.ofList [("credited to",Std.HashSet.ofList [["R","A"]])]) clause | throw (IO.userError "missing join")
    check (joined.length == 1) "expected one candidate before testing inequality"
    match p.first.run r.frame (r.lookup []) with
    | .error e => check (n == 182 && e.contains "too many assignments in One receipt") e
    | .ok reference =>
      check (n == 181 && result.reports.head?.bind (·.results) == some reference) "reference trace"
    IO.println s!"{n} orders · {page.total} possible assignments, {joined.length} joined, identical trace"

/-- Compare the recorded outcomes to a policy that suppresses every
    attempted filing containing a forbidden act. -/
private def filings : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "experiments/filing/office.book"))
  let trace ← get d.run
  let mut removed := []
  for r in trace.reports do
    let some hits := r.results | throw (IO.userError "unsettled filing")
    let facts := Law.Layers.tuples hits
    let some recipients := r.evidence.selected.lookup "recipients" | throw (IO.userError "field")
    let act := fun status recipient =>
      (Action.mk status "Jo" "file" (some recipient) "F" none).atom
    let mut reject := false
    for recipient in ["Cy","Di"] do
      let submitted := r.evidence.facts.lookup (act .did recipient) == some true
      let forbidden := facts.contains (act .forbidden recipient)
      let effective := facts.contains ⟨"registered",["Jo",recipient,"F"]⟩
      check (submitted == recipients.contains recipient && submitted == effective) "registration"
      if submitted && forbidden then reject := true
    if reject then removed := recipients :: removed
  check (trace.reports.length == 4 && removed.reverse == [["Cy"],["Cy","Di"]]) "attempt filter"
  IO.println "Filing · filtering prohibited acts erases two of four readings, including a mixed filing"

def main : IO Unit := do
  orders
  filings
