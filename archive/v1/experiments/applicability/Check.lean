import Law.AuditReport

open Law.Book Law.Rel

#print axioms Law.Book.Answer.absent_requires_coverage

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

private def rejects (x : Except String α) (reason : String) : IO Unit := do
  let .error msg := x | throw (IO.userError ("expected rejection for " ++ reason))
  expect (msg.contains reason) (reason ++ " — " ++ msg)

private def sample := r#"Roles
  "person" from "people"
  "office" from "offices"
  "post" from "offices"

Findings
  varying "appointed" for "person", "office"
  varying "acting" for "person", "office"
  fixed "active" for "post"

In each reading
  "holder" for "person", "office"
    under "ordinary" if "appointed"
    under "temporary" if "acting"
  "unique" for "office"
    under "one person" if exactly 1 distinct "person" in "holder"
  "eligible" for "post"
    only when "unique" using "post" as "office"
    under "enabled" if "active"
    under "special" if "post" has value "A"
  "declined" for "post"
    only when "unique" using "post" as "office"
    under "complement" if not "eligible"

Evidence
Domain "people" contains "Ada", "Bea"
Domain "offices" contains "A", "B"
Complete "appointed"
Complete "acting"
Complete "active"
Yes "active" for "A"

Reading "two grounds one person"
Yes "appointed" for "Ada", "A"
Yes "acting" for "Ada", "A"
Yes "acting" for "Bea", "B"

Reading "two people"
Yes "appointed" for "Ada", "A"
Yes "acting" for "Bea", "A"

Reading "empty""#

private def guardLine := "    only when \"unique\" using \"post\" as \"office\""
private def countTest := "exactly 1 distinct \"person\" in \"holder\""

private def checkForms (d : Checked) : IO Unit := do
  let t ← get d.run
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let back ← get (Surface.read page.text)
      expect (back.source == d.source && (← get back.run) == t) "round trip changed trace"

private def checks : IO Unit := do
  let d ← get (Surface.read sample)
  checkForms d
  let q := fun name post => d.query ⟨name,[post]⟩
  let [(some 1,.supported hs),(some 2,.uncovered [some g]),(some 3,.uncovered _)] ← get (q "eligible" "A")
    | throw (IO.userError "expected two clauses in scope and two unanswered cases")
  expect (hs.map (·.label) == ["enabled","special"] && g == ⟨"unique",["A"]⟩) "key or grounds"
  let [(_, .absent), (_, .uncovered _), (_, .uncovered _)] ← get (q "eligible" "B")
    | throw (IO.userError "an empty group is not a settled negative")
  let [(_, .supported _), (_, .uncovered _), (_, .uncovered _)] ← get (q "declined" "B")
    | throw (IO.userError "the complement needs the same key")
  rejects (q "eligible" "Ada") "outside offices"
  rejects (q "typo" "A") "unknown result"
  rejects (d.query ⟨"eligible",[]⟩) "wrong arity"
  let altered := fun src => Surface.read src
  rejects (altered (sample.replace (guardLine ++ "\n    under \"complement") "    under \"complement"))
    "requires positive coverage"
  rejects (altered (sample.replace guardLine (guardLine ++ "\n" ++ guardLine))) "before the first clause"
  rejects (altered (sample.replace guardLine "    only when \"active\"")) "earlier result"
  rejects (altered (sample.replace guardLine "    only when \"holder\" using \"post\" as \"office\""
                    |>.replace "under \"enabled\" if" "under \"enabled\" for some \"person\" if"
                    |>.replace "under \"special\" if" "under \"special\" for some \"person\" if"
                    |>.replace "under \"complement\" if" "under \"complement\" for some \"person\" if"))
    "applicability key"
  let badColumn := (sample.replace countTest "exactly 1 distinct \"stranger\" in \"holder\"").replace
    "under \"one person\" if" "under \"one person\" for some \"person\" if"
  rejects (altered badColumn) "count one declared column"
  rejects (altered (sample.replace countTest "exactly 1 distinct \"office\" in \"unique\"")) "while defining"
  rejects (altered (sample.replace countTest "exactly 1 distinct \"person\" in \"unknown\"")) "unavailable"
  rejects (altered (sample.replace "\n\nEvidence" (r#"
  "unsafe" for "office"
    under "aggregate" if "office" equals "office" and exactly 0 distinct "post" in "eligible"

Evidence"#))) "counting requires unconditional coverage"
  let raw := sample.replace countTest "exactly 1 distinct \"person\" in \"appointed\""
  let partialData := raw.replace "Complete \"appointed\"\n" ""
  rejects (← get (Surface.read partialData)).run "no finding"
  let expanded := (← get (Surface.print d .en true)).text
  rejects (Surface.read (expanded.replace "in \"holder\" for \"person\", \"office\"" "in \"holder\" for \"person\", \"post\""))
    "argument lists"
  IO.println "Distinct members, keyed alternatives, absence, mistyped queries and unsafe edits checked."

private def summary : IO Unit := do
  let add := fun (text : String) => sample.replace "\n\nEvidence" ("\n\nAcross readings\n" ++ text ++ "\n\nEvidence")
  let good := r#"  "never eligible" for "post"
    under "none" if every reading supports "unique" using "post" as "office" and no reading supports "eligible""#
  let d ← get (Surface.read (add good))
  let rows ← get (d.query ⟨"never eligible",["A"]⟩)
  let [(none,.uncovered [some key])] := rows | throw (IO.userError "lost summary guard")
  expect (key.args == ["A"] && (Surface.queryReport .en d rows).1.contains "every reading supports \"unique\"")
    "internal name escaped"
  rejects (Surface.read (add (good.replace "every reading" "some reading"))) "coverage"
  let projected ← get (Surface.read (sample.replace "\n\nEvidence" (r#"
  "anywhere" for "person"
    under "lose key" for some "post", "office" if "holder" and "eligible" and "post" equals "office"

Evidence"#)))
  let rs ← get (projected.query ⟨"anywhere",["Ada"]⟩)
  expect (rs.map Prod.snd |>.contains (.uncovered [none])) "projection licensed absence"
  IO.println "Summaries require every key. A projected key stays unresolved."

private def register := r#"Roles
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
  "scheduled" for "start", "end"
    under "in calendar" if "period"
  "late" for "start", "end"
    only when "scheduled"
    under "missing" if "absent"

Across readings
  "in all calendars" for "start", "end"
    under "listed" if every reading supports "scheduled"
  "notice" for "start", "end"
    only when "in all calendars"
    under "resolved" if every reading supports "scheduled" and no reading supports "late"

Evidence
Domain "times" contains "one", "two"
At 1 in "times" place "one"
At 2 in "times" place "two"
Complete "period"
Complete "delivery"
Yes "period" for "one", "two"
Yes "delivery" for "two""#

private def stages : IO Unit := do
  let d ← get (Surface.read register)
  let [(_, .supported _)] ← get (d.query ⟨"entry",["one","two","two"]⟩)
    | throw (IO.userError "missing initial query")
  for name in ["late","notice"] do
    let [(_, .pending)] ← get (d.query ⟨name,["one","two"]⟩ (some ⟨1,0⟩))
      | throw (IO.userError "pending register")
    let [(_, .uncovered _)] ← get (d.query ⟨name,["two","one"]⟩ (some ⟨2,2⟩))
      | throw (IO.userError "lost coverage after register")
  let [(none,.supported _)] ← get (d.query ⟨"notice",["one","two"]⟩ (some ⟨2,2⟩))
    | throw (IO.userError "missing final query")
  rejects (Surface.read (register.replace "every reading supports \"scheduled\" and no" "no")) "coverage"
  IO.println "Before, after and across the register distinguish pending and uncovered cases."

private def portable : IO Unit := do
  let service : Interface := {
    key := "Appointments"
    roles := [("person","people"),("office","offices"),("post","offices")]
    exports := [⟨⟨"appointed",["person","office"]⟩,true,none⟩]
    rules := r#"  "singleton" for "post"
    under "one" if exactly 1 distinct "person" in "appointed" using "post" as "office"
  "valid appointment" for "person", "office"
    only when "singleton" using "office" as "post"
    under "one incumbent" if "appointed""# }
  let client := r#"Roles
  "clerk" from "people"
  "desk" from "offices"
  "position" from "offices"

Findings
  import "Appointments" using "clerk" as "person" using "desk" as "office" using "position" as "post"

In each reading
  "not incumbent" for "clerk", "desk"
    only when "singleton" using "desk" as "position"
    under "someone else" if not "valid appointment"

Evidence
Domain "people" contains "Ada", "Bea"
Domain "offices" contains "A", "B"
Complete "appointed"

Reading "one at first desk"
Yes "appointed" for "Ada", "A""#
  let d ← get (loadWith [service] client)
  let [(some 1,.supported _)] ← get (d.query ⟨"not incumbent",["Bea","A"]⟩)
    | throw (IO.userError "import lost coverage")
  let [(_, .uncovered [some key])] ← get (d.query ⟨"not incumbent",["Bea","B"]⟩)
    | throw (IO.userError "import lost key")
  expect (key == ⟨"singleton",["B"]⟩) "substitution changed guard"
  rejects (loadWith [service] (client.replace "    only when \"singleton\" using \"desk\" as \"position\"\n" ""))
    "coverage"
  IO.println "An imported column and two substitutions preserve the office key."

def main : IO Unit := do
  checks
  portable
  summary
  stages
  for name in ["finder","adoption","election","recount"] do
    let d ← get (Surface.read (← IO.FS.readFile s!"examples/applicability/{name}.book"))
    checkForms d
  IO.println "All four books recover in English and Hebrew in all three forms."
