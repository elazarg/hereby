import Law.Hebrew
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (message : String) : IO Unit :=
  unless b do throw (IO.userError message)

private def checkForms (input : String) : IO Checked := do
  let d ← get (Surface.read input)
  let trace ← get d.run
  for lang in [Surface.Language.en,.he] do
    for form in [Surface.print d lang,Surface.print d lang true,Surface.articles d lang] do
      let p ← get form
      let back ← get (Surface.read (p.text ++ "\n"))
      expect (back.source == d.source) "changed source"
      expect ((← get back.run) == trace) "changed trace"
  return d

private def signatures (src : String) : IO (List (List String)) := do
  let d ← get (Surface.read src)
  let trace ← get d.run
  return trace.reports.map fun row =>
    ((row.results.getD []).map (·.conclusion.name)).eraseDups

private def has (src : String) (key : String) : IO (List Bool) := do
  return (← signatures src).map (·.contains key)

private def statusCase := "Roles
  \"actor\" from \"people\"
  \"target\" from \"people\"
  \"case\" from \"cases\"

Findings
  varying \"actor\" intends to \"appeal\" towards \"target\" concerning \"case\"
  varying \"actor\" did \"appeal\" towards \"target\" concerning \"case\"
  varying \"authorized\" for \"actor\", \"target\", \"case\"
  varying \"required\" for \"actor\", \"target\", \"case\"
  varying \"barred\" for \"actor\", \"target\", \"case\"

In each reading
  \"actor\" may \"appeal\" towards \"target\" concerning \"case\"
    under \"permission\" if \"authorized\"
  \"actor\" must \"appeal\" towards \"target\" concerning \"case\"
    under \"obligation\" if \"required\"
  \"actor\" must not \"appeal\" towards \"target\" concerning \"case\"
    under \"prohibition\" if \"barred\"
  \"conflicting rules\" for \"actor\", \"target\", \"case\"
    under \"conflict\" if \"actor\" may \"appeal\" towards \"target\" concerning \"case\" and \"actor\" must not \"appeal\" towards \"target\" concerning \"case\"
  \"planned and done\" for \"actor\", \"target\", \"case\"
    under \"both\" if \"actor\" intends to \"appeal\" towards \"target\" concerning \"case\" and \"actor\" did \"appeal\" towards \"target\" concerning \"case\"

Evidence
Domain \"people\" contains \"A\", \"B\"
Domain \"cases\" contains \"one\", \"two\"
Complete \"actor\" intends to \"appeal\" towards \"target\" concerning \"case\"
Complete \"actor\" did \"appeal\" towards \"target\" concerning \"case\"
Complete \"authorized\"
Complete \"required\"
Complete \"barred\"

Reading \"silence\"

Reading \"obligation\"
Yes \"required\" for \"A\", \"B\", \"one\"

Reading \"clash\"
Yes \"authorized\" for \"A\", \"B\", \"one\"
Yes \"barred\" for \"A\", \"B\", \"one\"

Reading \"different matters\"
Yes \"A\" intends to \"appeal\" towards \"B\" concerning \"one\"
Yes \"A\" did \"appeal\" towards \"B\" concerning \"two\"

Reading \"different direction\"
Yes \"A\" intends to \"appeal\" towards \"B\" concerning \"one\"
Yes \"B\" did \"appeal\" towards \"A\" concerning \"one\"

Reading \"same action\"
Yes \"A\" intends to \"appeal\" towards \"B\" concerning \"one\"
Yes \"A\" did \"appeal\" towards \"B\" concerning \"one\""

#print axioms Law.Book.Surface.injective

def main : IO Unit := do
  let root := "examples/il/gift/"
  let src := (← IO.FS.readFile (root ++ "withdrawal.ruleset")) ++ "\n" ++
    (← IO.FS.readFile (root ++ "withdrawal.evidence"))
  let d ← checkForms src
  expect ((← get (Surface.articles d .he)).text ++ "\n" == src) "noncanonical articles"
  let may := "[may] לחזור בו"
  let plan := "הנותן מתכוון לממש רשות שטרם ניצל"
  expect ((← has src may) == [false,true,true,false]) "permission"
  expect ((← has src plan) == [false,true,false,false]) "unexercised intention"
  let swap := src.replace "\"גל\" ביצע" "\"יעל\" ביצע"
  expect ((← has swap may) == [false,false,true,false]) "wrong actor"
  let other := src.replace "כלפי \"יעל\"" "כלפי \"גל\""
  expect ((← has other may) == [false,false,true,false]) "wrong target"
  let different := src.replace "מצדיק חזרה\" לגבי \"הראשון\"" "מצדיק חזרה\" לגבי \"השני\""
  expect ((← has different may) == [false,false,true,false]) "wrong occurrence"
  for day in ["היום","מחר"] do
    let changed := src.replace "במועד \"אתמול\"" ("במועד \"" ++ day ++ "\"")
    expect ((← has changed may) == [false,true,true,true]) "already must be strict"
  let exercised := src.replace "\nגרסה \"רשות בלי כוונה\""
    "מתקיים \"אמיר\" ביצע \"לחזור בו\" בעניין \"הנול\"\n\nגרסה \"רשות בלי כוונה\""
  expect ((← has exercised plan) == [false,false,false,false]) "exercise"
  let english ← get (Surface.print d .en)
  let bad := english.text.replace "had already performed" "may"
  if let .ok _ := Surface.read bad then throw (IO.userError "undated permission passed as an event")
  discard <| checkForms statusCase
  let outcomes ← signatures statusCase
  expect (outcomes == [[],["[must →] appeal"],
    ["[may →] appeal","[must not →] appeal","conflicting rules"],[],[],["planned and done"]]) "status conflation"
  discard <| checkForms (statusCase.replace "appeal" "try and wait concerning a must")
  discard <| checkForms ((← IO.FS.readFile (root ++ "gift.ruleset")) ++ "\n" ++
    (← IO.FS.readFile (root ++ "violin.evidence")))
  IO.println "Trial 16 passed. Four documents in six forms, distinct action statuses, directed targets and strict times."
