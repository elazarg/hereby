import Law.AuditReport

/-! Compare the public low-level register readers with the book reader.
    At time two exactly one period has expired. At time three both have. -/
open Law.Book Law.Rel

private def rules := r#"Take "start" from "starts"
Take "end" from "ends"
Take "event" from "times"
Finding "period" for "start", "end"
Finding "delivery" for "event"
Finding "late" for "start", "end"
Result "entry" for "start", "end", "event"
Result "by count" for "start", "end"
Result "by both" for "start", "end"
Under "watch"
  require "period" for "start", "end"
  require "delivery" for "event"
  conclude "entry" for "start", "end", "event"
Under "count"
  require "period" for "start", "end"
  exactly 2 distinct "end" in "late" for "start", "end"
  conclude "by count" for "start", "end"
Under "both"
  require "late" for "start", "end"
  exactly 1 distinct "end" in "late" for "start", "end"
  conclude "by both" for "start", "end""#

private def spec := r#"For each "period" from "start" through "end"
  look for "entry" dated by "event" for that same record
  if absent at expiry
  derive "late" for "start", "end""#

private def grouped := "Keep each trigger separate\n" ++ spec

private def evidence := r#"Domain "starts" contains "one"
Domain "ends" contains "two", "three"
Domain "times" contains "day"
At 1 in "starts" place "one"
At 2 in "ends" place "two"
At 3 in "ends" place "three"
At 2 in "times" place "day"
Complete "period"
Complete "delivery"
Yes "period" for "one", "two"
Yes "period" for "one", "three""#

private def book := r#"Roles
  "start" from "starts"
  "end" from "ends"
  "event" from "times"

Findings
  fixed "period" for "start", "end"
  fixed "delivery" for "event"

In each reading
  "entry" for "start", "end", "event"
    under "watch" if "period" and "delivery"

Register
"# ++ grouped ++ r#"

After the register
  "by count" for "start", "end"
    under "count" if "period" and exactly 2 distinct "end" in "late"
  "by both" for "start", "end"
    under "both" if "late" and exactly 1 distinct "end" in "late"

Evidence
"# ++ evidence

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def checkRows (origin : String) (run : Nat → Except String (List Law.Register.Report))
    (legacy : Bool) : IO Unit := do
  let [early] ← get (run 2) | throw (IO.userError "early rows")
  let [late] ← get (run 3) | throw (IO.userError "late rows")
  unless early.checks.map (·.status) == [.applies,.waiting] && !early.complete &&
      late.checks.map (·.status) == [.applies,.applies] && late.complete do
    throw (IO.userError "unexpected register status")
  let hits := fun (row : Law.Register.Report) => (row.results.getD []).map Hit.conclusion
  let both := [Atom.mk "by both" ["one","two"]]
  let counted := [Atom.mk "by count" ["one","two"],Atom.mk "by count" ["one","three"]]
  if legacy then
    unless hits early == both && hits late == [] do throw (IO.userError "revisit legacy finding")
  else
    unless early.results.isNone && hits late == counted do throw (IO.userError "unexpected book result")
  IO.println s!"{origin} · early {reprStr (hits early)} · settled {reprStr (hits late)}"

def main : IO Unit := do
  checkRows "Register" (fun n => Law.Register.study rules evidence spec n n) true
  checkRows "Handoff" (fun n => Law.Handoff.study rules evidence grouped n n) true
  let d ← get (Surface.read book)
  checkRows "Book" (fun n => (d.run (some ⟨n,n⟩)).map (·.reports)) false
  let circular := rules.replace "  require \"delivery\"" (
    "  exactly 0 distinct \"end\" in \"late\" for \"start\", \"end\"\n  require \"delivery\"")
  discard <| get (Law.Register.load circular spec)
  let .error msg := Law.Register.study circular evidence spec 3 3
    | throw (IO.userError "circular producer should fail")
  unless msg.contains "no finding" do throw (IO.userError msg)
  IO.println "A producer counting its own default passes the legacy dependency check and fails at runtime."
