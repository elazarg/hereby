import Law.AuditReport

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
    match sparse.run with
    | .error e =>
      check (n == 182 && e.contains "too many assignments in One receipt") e
      IO.println s!"{n} order identifiers · {e}"
    | .ok result =>
      check (result.reports == trace.reports.take 1) "unused orders changed results"
      IO.println s!"{n} order identifiers · identical trace"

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
