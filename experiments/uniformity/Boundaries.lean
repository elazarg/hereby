import Law.AuditReport

/-! Characterization of the reviewed edition. Some observations are defects.
    When one is fixed, update that case and its discussion in docs/semantics/gaps.md. -/
open Law.Book Law.Rel

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

private def send := r#"Roles
  "clerk" from "people"
  "file" from "files"

Findings
  fixed "request" for "clerk", "file"
  varying "clerk" did "send" concerning "file"

In each reading
  "clerk" must "send" concerning "file"
    under "desk" if "request"
    fulfilled as "sent"
    under "receipt" if "clerk" did "send" concerning "file"

Evidence
Domain "people" contains "Jo"
Domain "files" contains "X"
Yes "request" for "Jo", "X"
Field "delivery" fills "file" in "clerk" did "send" concerning "file" fixing "Jo"
  choose any subset of "X""#

private def names : IO Unit := do
  for (label,collision) in [("sent",false),("receipt recorded",false),("[must not] send",true)] do
    let d ← get (Surface.read (send.replace "as \"sent\"" ("as \"" ++ label ++ "\"")))
    let clashes := (← get d.conflicts).flatMap fun r => r.clashes.getD []
    let plans := (← get (Planning.search d)).candidates
    expect (clashes.length == (if collision then 1 else 0)) "unexpected action recognition"
    expect (plans.map (·.failed.map Action.status) ==
      [[.must], if collision then [.forbidden] else []]) "unexpected fulfillment behavior"
  IO.println "Name collision · changing only a fulfillment name turns 1/2 compliant into 0/2."

private def performance : IO Unit := do
  let simple := send.replace
    "    fulfilled as \"sent\"\n    under \"receipt\" if \"clerk\" did \"send\" concerning \"file\"\n" ""
  let derived := (simple.replace "did \"send\"" "did \"dispatch\"").replace "In each reading\n"
    (r#"In each reading
  "clerk" did "send" concerning "file"
    under "delivery" if "clerk" did "dispatch" concerning "file"
"#)
  let raw ← get (Surface.read simple)
  let viaRule ← get (Surface.read derived)
  let route ← get (Surface.read (derived.replace "\n\nEvidence"
    "\n    fulfilled as \"sent\"\n    under \"receipt\" if \"clerk\" did \"send\" concerning \"file\"\n\nEvidence"))
  let actual := (← get viaRule.run).reports.map fun r =>
    (r.results.getD []).any (·.label == "delivery")
  expect (actual == [false,true]) "performance missing from interpreter"
  let .error msg := Planning.search viaRule | throw (IO.userError "planner now accepts derived acts")
  expect (msg.contains "declare performance evidence") msg
  for d in [raw,route] do
    expect ((← get (Planning.search d)).candidates.map (·.failed.isEmpty) == actual) "wrong performance"
  IO.println "Performance · input and explicit route agree. An unannotated derived act is rejected."

private def coverage : IO Unit := do
  let src ← IO.FS.readFile "examples/mandate.book"
  let probe := src.replace "\n\nEvidence" (r#"
  "unsupported" for "mandate", "decision"
    under "negative guard" if "inspect" and not "effective"

Across readings
  "no evidence of force" for "mandate", "decision"
    under "none" if "inspect" and no reading supports "effective"
  "established lapse" for "mandate", "decision"
    under "all" if "inspect" and every reading supports "inactive"

Evidence"#)
  let t ← get (← get (Surface.read probe)).run
  let has := fun (hs : List Hit) name day => hs.any (·.conclusion == ⟨name,["order 31",day]⟩)
  let some final := t.outcomes | throw (IO.userError "missing summary")
  for (day,covered) in [("Tue",true),("Thu",false)] do
    for r in t.reports do
      let some hits := r.results | throw (IO.userError "missing history")
      expect (has hits "unsupported" day && has hits "inactive" day == covered) "local history"
    expect (has final "no evidence of force" day && has final "established lapse" day == covered)
      "history summary"
  IO.println "History · Tuesday and Thursday lack support for force. Only Tuesday establishes inactivity."

private def observed := r#"Roles
  "start" from "times"
  "end" from "times"
  "event" from "times"

Findings
  fixed "period" for "start", "end"
  fixed "delivery" for "event"

In each reading
  "entry" for "start", "end", "event"
    under "register input" if "period" and "delivery"

Register
Keep each trigger separate
For each "period" from "start" through "end"
  look for "entry" dated by "event" for that same record
  if absent so far
  derive "absent" for "start", "end"

After the register
  "seen in raw log" for "event"
    under "raw" if "delivery"
  "no delivery yet" for "start", "end"
    under "bounded" if "absent"

Evidence
Domain "times" contains "one", "two"
At 1 in "times" place "one"
At 2 in "times" place "two"
Complete "period"
Complete "delivery"
Yes "period" for "one", "two"
Yes "delivery" for "two""#

private def cutoff : IO Unit := do
  let d ← get (Surface.read observed)
  for (now,through,status) in [(1,0,Law.Window.Status.gap),(1,1,.applies),(2,2,.observed)] do
    let [r] := (← get (d.run (some ⟨now,through⟩))).reports | throw (IO.userError "expected one reading")
    expect (r.checks.map (·.status) == [status]) "wrong cutoff"
    let labels := r.results.map (·.map Hit.label)
    let expected := if through == 0 then none else if now == 1 then some ["raw","bounded"] else some ["raw"]
    expect (labels == expected) "cutoff scope changed"
  IO.println "Cutoff · a gap blocks both rules. At day one the raw day-two fact and bounded absence coexist."

/-- Alter a trusted interface, leaving the calculation key intact.
    The stock command line always uses the installed edition. -/
private def catalog : IO Unit := do
  let rules ← IO.FS.readFile "examples/shares.ruleset"
  let evidence ← IO.FS.readFile "examples/shares.evidence"
  let src := rules ++ "\n" ++ evidence
  let contract := Library.Shares.contract
  for changed in [false,true] do
    let name := if changed then "completed" else "executed"
    let custom := {contract with computed := contract.computed.map fun a =>
      if a.name == "executed" then {a with name} else a}
    let client := src.replace "\n\nAcross readings"
      ("\n  \"missing\" for \"instruction\"\n    under \"check\" if not \"" ++ name ++ "\"\n\nAcross readings")
    let d ← get (loadWith [custom] client)
    let [_,r] := (← get d.run).reports | throw (IO.userError "expected two readings")
    let some hits := r.results | throw (IO.userError "missing settlement")
    let has := fun key => hits.any (·.conclusion == ⟨key,["gift"]⟩)
    expect (has "executed" && has "missing" == changed) "calculation lookup changed"
    expect (d.source.signatures.any (·.name == "executed") == !changed) "unexpected schema"
  IO.println "Catalog · a custom renamed output leaves a raw execution hit and derives a missing result."

def main : IO Unit := do
  names
  performance
  coverage
  cutoff
  catalog
