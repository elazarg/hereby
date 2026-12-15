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

private def checkRows (origin : String) (run : Nat → Except String (List Law.Register.Report)) : IO Unit := do
  let [early] ← get (run 2) | throw (IO.userError "early rows")
  let [late] ← get (run 3) | throw (IO.userError "late rows")
  unless early.checks.map (·.status) == [.applies,.waiting] && !early.complete &&
      late.checks.map (·.status) == [.applies,.applies] && late.complete do
    throw (IO.userError "unexpected register status")
  let hits := fun (row : Law.Register.Report) => (row.results.getD []).map Hit.conclusion
  let counted := [Atom.mk "by count" ["one","two"],Atom.mk "by count" ["one","three"]]
  unless early.results.isNone && hits late == counted do throw (IO.userError "wrong count or premature report")
  IO.println s!"{origin} · pending at day two, both keys counted at day three"

def main : IO Unit := do
  checkRows "Register" (fun n => Law.Register.study rules evidence spec n n)
  checkRows "Handoff" (fun n => Law.Handoff.study rules evidence grouped n n)
  let d ← get (Surface.read book)
  checkRows "Book" (fun n => (d.run (some ⟨n,n⟩)).map (·.reports))
  let circular := rules.replace "  require \"delivery\"" (
    "  exactly 0 distinct \"end\" in \"late\" for \"start\", \"end\"\n  require \"delivery\"")
  for result in [(Law.Register.load circular spec).map (fun _ => ()),
                 (Law.Handoff.load circular grouped).map (fun _ => ())] do
    let .error msg := result | throw (IO.userError "accepted circular count")
    unless msg.contains "circular" do throw (IO.userError msg)
  -- A direct positive read can still be reported provisionally.
  let positive := rules.replace "  exactly 2 distinct \"end\" in \"late\" for \"start\", \"end\""
    "  require \"late\" for \"start\", \"end\""
  let positive := positive.replace "  exactly 1 distinct \"end\" in \"late\" for \"start\", \"end\"\n" ""
  let [row] ← get (Law.Register.study positive evidence spec 2 2) | throw (IO.userError "positive")
  unless !row.complete && (row.results.getD []).length == 2 do
    throw (IO.userError "lost provisional positive results")
  IO.println "Rejected circular counts at load. Preserved provisional positives."
