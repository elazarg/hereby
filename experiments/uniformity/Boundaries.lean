import Law.AuditReport

/-! Regression tests for the semantic boundaries in docs/semantics/gaps.md. -/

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

private def rejects (result : Except String α) (reason : String) : IO Unit := do
  let .error msg := result | throw (IO.userError ("expected rejection for " ++ reason))
  expect (msg.contains reason) msg

private def names : IO Unit := do
  let renamed := fun label => send.replace "as \"sent\"" ("as \"" ++ label ++ "\"")
  for label in ["sent","receipt recorded","[internal] send"] do
    let d ← get (Surface.read (renamed label))
    let clashes := (← get d.conflicts).flatMap fun r => r.clashes.getD []
    let plans := (← get (Planning.search d)).candidates
    expect clashes.isEmpty "unexpected action recognition"
    expect (plans.map (·.failed.map Action.status) == [[.must],[]]) "unexpected fulfillment behavior"
  for status in Action.statuses do
    for target in [none,some "buyer"] do
      for time in [none,some "day"] do
        let a : Action := ⟨status,"clerk","send",target,"file",time⟩
        rejects (Surface.read (renamed a.atom.name)) "reserved action"
        expect (signature? a.text == some a.atom && (signature? a.atom.text).isNone) "header"
  let service : Interface := {
    key := "service"
    roles := [("clerk","people"),("file","files")]
    exports := []
    rules := r#"  "clerk" must "send" concerning "file"
    under "desk" if "file" equals "file" and "clerk" equals "clerk"
    fulfilled as "[must not] send"
    under "route" if "file" equals "file""# }
  rejects (dependency [service] service.roles "  import \"service\"") "reserved action"
  IO.println "Names · ordinary renaming preserves compliance. All twenty action headers are reserved."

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
  "guarded negative" for "mandate", "decision"
    under "negative guard" if "covered" and not "may sign"

Across readings
  "none effective" for "mandate", "decision"
    under "none" if every reading supports "covered" and no reading supports "effective"
  "established lapse" for "mandate", "decision"
    under "all" if "inspect" and every reading supports "inactive"

Evidence"#)
  let d ← get (Surface.read probe)
  let t ← get d.run
  let has := fun (hs : List Hit) name day => hs.any (·.conclusion == ⟨name,["order 31",day]⟩)
  let some final := t.outcomes | throw (IO.userError "missing summary")
  for (day,covered) in [("Tue",true),("Thu",false)] do
    for r in t.reports do
      let some hits := r.results | throw (IO.userError "missing history")
      expect (has hits "guarded negative" day == covered && has hits "inactive" day == covered)
        "local history"
    expect (has final "none effective" day == covered && has final "established lapse" day == covered)
      "history summary"
  for bad in [
      probe.replace "\"covered\" and not" "\"inspect\" and not",
      probe.replace "every reading supports \"covered\"" "some reading supports \"covered\"",
      probe.replace "and not \"may sign\"" "and not \"effective\" using \"limit\" as \"decision\""
        |>.replace "\"negative guard\" if" "\"negative guard\" for some \"limit\" if"] do
    rejects (Surface.read bad) "coverage"
  rejects (Surface.read (probe.replace "every reading supports \"covered\" and " ""))
    "some reading supports \"effective\""
  let projected := src.replace "\n\nEvidence" (r#"
  "ever" for "mandate"
    under "project date" for some "decision" if "effective"
  "never" for "mandate"
    under "no dates" if not "ever"

Evidence"#)
  rejects (Surface.read projected) "coverage"
  let charge := probe.replace "\n\nEvidence" (r#"

Under "deposit" from 1 "credit"
  deduct 1 once if "established lapse" for "order 31", "Thu"
  return the balance

Evidence"#)
  rejects (Surface.read charge) "deduction requires unconditional coverage"
  -- A negative consumer reached through an alias in the final stage.
  let finalAlias := probe.replace "\n\nEvidence" (r#"
  "guess" for "mandate", "decision"
    under "complement" if not "established lapse"

Evidence"#)
  rejects (Surface.read finalAlias) "coverage"
  -- The guard for a renamed key must also use the new coordinate.
  let rename := probe.replace "\"covered\" and not \"may sign\""
    "\"covered\" using \"limit\" as \"decision\" and not \"may sign\" using \"limit\" as \"decision\""
    |>.replace "\"guarded negative\" for \"mandate\", \"decision\"" "\"guarded negative\" for \"mandate\", \"limit\""
  expect ((← get (← get (Surface.read rename)).run).outcomes == some final) "renamed key"
  let again ← get (Surface.read (← get (Surface.print d .he true)).text)
  expect ((← get again.run) == t) "coverage lost on translation"
  IO.println "History · negation needs the corresponding covered key, including through helpers and summaries."

private def provider : IO Unit := do
  -- The checker relies on the provider's declaration, never its English name.
  let service : Interface := {
    key := "office"
    roles := [("clerk","people"),("file","files")]
    exports := [⟨⟨"request",["clerk","file"]⟩,false,none⟩]
    rules := r#"  "known" for "file"
    under "check office file" for some "clerk" if "request"
  "eligible" for "clerk", "file"
    under "admit" if "request" and "known""#
    coverage := [("eligible","known")] }
  let client := send.replace "  fixed \"request\" for \"clerk\", \"file\"" "  import \"office\""
  let d ← get (loadWith [service] (client.replace "if \"request\"" "if \"eligible\""))
  rejects (Planning.search d) "planning requires unconditional coverage"
  let route := client.replace "under \"receipt\" if " "under \"receipt\" if \"eligible\" and "
  rejects (Planning.search (← get (loadWith [service] route))) "fulfillment requires unconditional coverage"
  rejects (loadWith [{service with coverage := [("eligible","other")]}] client) "unknown coverage"
  rejects (loadWith [{service with coverage := [("known","eligible")]}] client) "invalid coverage key"
  rejects (loadWith [{service with coverage := [("known","known")]}] client) "itself be unconditional"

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
  rejects (Surface.read (observed.replace "derive \"absent\"" "derive \"[may] reply\"")) "reserved action"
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
  let d ← get (loadWith [contract] src)
  let [_,r] := (← get d.run).reports | throw (IO.userError "expected two readings")
  let some hits := r.results | throw (IO.userError "missing settlement")
  expect (hits.any (·.conclusion == ⟨"executed",["gift"]⟩)) "missing execution"
  let renamed := contract.computed.map fun a =>
    if a.name == "executed" then {a with name := "completed"} else a
  for custom in [{contract with computed := renamed}, {contract with computed := contract.computed.tail},
      {contract with computed := []}, {contract with exports := contract.exports.reverse},
      {contract with computed := contract.computed.map fun a => {a with args := a.args.reverse}}] do
    rejects (loadWith [custom] src) "calculation contract mismatch"
  for (a,reason) in [(Atom.mk "unknown" ["gift"],"undeclared"),
                     (⟨"executed",[]⟩,"arity"),(⟨"executed",["Ada"]⟩,"outside")] do
    rejects (Calculation.validateHits contract.computed d.plan.program d.plan.base.frame
      [⟨"test",[],a⟩]) reason
  IO.println "Catalog · contract changes and malformed calculated hits rejected."

def main : IO Unit := do
  names
  performance
  coverage
  provider
  cutoff
  catalog
