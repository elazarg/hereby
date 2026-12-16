import Law.Projection
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (msg : String) : IO Unit :=
  unless b do throw (IO.userError msg)

private def reject (s why : String) : IO Unit := do
  match load s with
  | .error e => expect (e.contains why) (e ++ " instead of " ++ why)
  | .ok _ => throw (IO.userError ("expected rejection — " ++ why))

private def deadline : IO Unit := do
  let s ← IO.FS.readFile "trials/12/accounts.book"
  let two := (s.replace "contains \"end\"" "contains \"end\", \"appeal\""
    |>.replace "At 3 in \"deadlines\"" "At 2 in \"deadlines\"") ++
    "At 5 in \"deadlines\" place \"appeal\"\nYes \"has an account\" for \"Ada\"\n"
  let pre := "  \"delivery credited\" for \"notice\", \"sender\", \"recipient\""
  let direct := "    under \"Desk 1\" for some \"closing\""
  let head := "  \"timely\" for \"notice\", \"sender\", \"recipient\", \"closing\""
  let helper := two.replace pre head |>.replace direct "    under \"Desk 1\""
  let use := pre ++ "\n    under \"Desk 2\" for some \"closing\" if \"timely\""
  let nest := fun s => helper.replace "\n\nEvidence" ("\n" ++ s ++ "\n\nEvidence")
  reject two "singleton"
  reject (nest use) "singleton"
  reject (nest ("\nAcross readings\n" ++ use.replace "if \"timely\"" "if every reading supports \"timely\"")) "singleton"
  let alias := (nest use).replace "Roles\n" "Roles\n  \"deadline\" from \"deadlines\"\n" |>.replace
    "some \"closing\" if \"timely\"" "some \"deadline\" if \"timely\" using \"deadline\" as \"closing\""
  reject alias "witness \"deadline\""
  let extra := "    under \"Other\" if \"sent by\" and \"delivered to\" and \"closing\" has value \"end\""
  reject (nest (extra ++ "\n" ++ use)) "singleton"
  let fix := fun x : String => x.replace "and \"notice\" is no later" "and \"closing\" has value \"end\" and \"notice\" is no later"
  for prog in [two,nest use] do
    for (k,yes) in [("end",false),("appeal",true)] do
      let doc ← get (load ((fix prog).replace "has value \"end\"" ("has value \"" ++ k ++ "\"")))
      let t ← get doc.run
      expect ((t.reports.flatMap (·.results.getD [])).any (·.conclusion.name == "delivery credited") == yes) "wrong applicable deadline"
  IO.println "Deadline — inline, factored, aliased, alternatives and across readings checked. Selecting a deadline explicitly restores both readings."

private def watch (dir : String) : IO Unit := do
  let src ← IO.FS.readFile "trials/12/quay.ruleset"
  let data ← IO.FS.readFile (dir ++ "/extra.evidence")
  let file := src ++ "\n" ++ data
  let doc ← get (load file)
  let pending ← get (doc.run (some ⟨8,8⟩))
  let gap ← get (doc.run (some ⟨9,8⟩))
  let final ← get (doc.run (some ⟨9,9⟩))
  for t in [pending,gap] do
    expect (t.outcomes.isNone && t.shared.isEmpty && t.statement.isNone) "premature decision"
  expect (pending.reports.all (·.results.isNone) && !(pending.text doc).contains "Matching answer") "unfiltered events"
  expect (pending.reports.all fun r => r.checks.all fun x => x.witnesses.isEmpty && x.status == .waiting) "premature witness"
  expect ((final.outcomes.getD []).map (·.conclusion.name) == ["Hold"]) "wrong final decision"
  let soFar ← get (load (file.replace "absent at expiry" "absent so far"))
  let early ← get (soFar.run (some ⟨8,8⟩))
  expect ((early.outcomes.getD []).map (·.conclusion.name) == ["Pay"]) "early certification"
  reject (file.replace "some reading supports \"stipend\"" "some reading supports \"defeater\"") "expected a per-reading result"
  reject (file.replace "if \"present\" using" "if \"defeater\" and \"present\" using") "unavailable"
  let bad := file.replace "under \"Lead\" for some" "under \"Lead\" for some \"keeper\"," |>.replace
    "and \"labelled\" and \"tests priority\"" "and not \"claimant\" and \"labelled\" and \"tests priority\""
  reject bad "singleton"
  let fake := file.replace " and \"present\" and \"sent at\" using \"entry\" as \"flare\"" ""
  reject fake "register witness"
  -- Two questions produce the same projected effect for a given flare.
  -- Each status must remain attributable to its original trigger.
  let grouped := file.replace "Keep each trigger separate" "Derive for the group if any trigger qualifies"
    |>.replace "derive \"no defeater\" for \"flare\", \"question\"," "derive \"no defeater\" for \"flare\","
    |>.replace "if \"present\" using" "if \"inspect\" and \"present\" using"
  let g ← get (readPage grouped)
  let gt ← get (g.run (some ⟨9,9⟩))
  let texts := gt.text g
  let some account := gt.reports.head? | throw (IO.userError "missing projected report")
  expect (account.checks.any fun x => account.checks.any fun y =>
    x.subject == y.subject && x.status != y.status && x.trigger != y.trigger) "grouped stress case"
  for x in account.checks do
    expect (texts.contains (x.trigger.text ++ " — " ++ x.status.text)) "ambiguous trace"
  let rules ← IO.FS.readFile "trials/10/quay.rules"
  let oldNeg := rules.replace "require \"no defeater\"" "exclude \"no defeater\""
  let port ← get (Law.Handoff.load oldNeg (← IO.FS.readFile "trials/10/quay.window"))
  let f ← get (Law.Fields.load (← IO.FS.readFile "trials/10/shared.fields"))
  let neg ← get (Law.Handoff.run port f.file 8 8)
  expect (neg.all (·.results.isNone)) "provisional negative rule"
  let legacy ← get (Law.Framework.pack (← IO.FS.readFile "trials/10/quay.rules")
    (← IO.FS.readFile "trials/10/shared.fields")
    ((← IO.FS.readFile "trials/10/quay.window") ++ "\n" ++ (← IO.FS.readFile "trials/10/roll.txt")))
  let rs ← get (legacy.run 8 8)
  expect (rs.all (·.results.isSome) && (legacy.source.decision.bind (·.answer rs)).isNone) "legacy adjudication"
  for mode in [Law.Across.Scope.every,.some,.majority] do
    expect (!Law.Across.accepts mode ⟨"stipend",["K"]⟩ rs) "pending vote"
  let .error _ := Law.Across.carry [] rs | throw (IO.userError "pending export")
  IO.println "Watch — pending and uncertified questions block decisions. A covered early check and a closed watch differ. Raw candidates stay private."

#print axioms Law.Register.blocked_by_check

private def pages (dir : String) : IO Unit := do
  for tag in ["original","amended","self","coeditor","same-editor","ready"] do
    let rules ← IO.FS.readFile s!"{dir}/{tag}.ruleset"
    for i in [1:6] do
      let ev ← IO.FS.readFile s!"{dir}/r{i}.evidence"
      let d ← get (load (rules ++ "\n" ++ ev))
      for long in [true,false] do
        let text := (← get (page d long)).text
        let copy ← get (readPage text)
        expect (copy.source == d.source) "display changed the source"
        if long && tag == "original" then
          let stale := text.replace "\"heard\" for \"clip\", \"listener\"\n      and" "\"heard\" for \"clip\", \"editor\"\n      and"
          let .error _ := readPage stale | throw (IO.userError "stale arguments accepted")
  IO.println "All 60 printed pages recovered automatically. Edited argument annotations rejected."

private def counting (dir : String) : IO Unit := do
  let rules ← IO.FS.readFile "trials/12/market.ruleset"
  let mut n := 0
  for k in ["b10","b11","b12","b13","b14","split"] do
    let raw ← IO.FS.readFile s!"{dir}/{k}.framework"
    let earlier ← get (Law.Across.load raw)
    let t ← get earlier.run
    let [_,e] := raw.splitOn "\n\nShared evidence\n" | throw (IO.userError "expected shared evidence")
    let program := if ["b13","b14","split"].contains k then
      rules.replace "every reading supports \"named and incurred\"" "more than half of the listed readings support \"named and incurred\""
      else rules
    let d ← get (readPage (program ++ "\nEvidence\n" ++ e))
    let p := earlier.source.post
    for mask in [1:2^t.reports.length] do
      let keep := (t.reports.zipIdx.filter fun (_,i) => mask.testBit i).map Prod.fst
      let old ← get (Law.Across.finish earlier.plans.last p.links earlier.source.base.frame p.schedule keep)
      let sel := (d.source.readings.zipIdx.filter fun (_,i) => mask.testBit i).map Prod.fst
      let sub ← get (readPage ({d.source with readings := sel} : Source).text)
      let cur ← get sub.run
      let hs := (cur.outcomes.getD []).filter (·.conclusion.name != "common ground")
      expect (cur.statement == old.statement && hs == old.finalHits) "counting changed a decision or balance"
      n := n + 1
  expect (n == 48) "wrong number of families"
  IO.println "Counting — same final matches and balances on all 48 families of the follow-up, including the duplicated reading."

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "supply control directory")
  deadline
  watch dir
  pages dir
  counting dir
