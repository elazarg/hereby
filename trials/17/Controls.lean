import Law.Hebrew
open Law.Book
-- Enumerate applicability and two independent routes, including their overlap.
private def checkRoutes : IO Unit := do
  let base := "Roles
  \"actor\" from \"people\"
  \"target\" from \"people\"
  \"case\" from \"cases\"
  \"date\" from \"dates\"

Findings
  varying \"required\" for \"actor\", \"target\", \"case\", \"date\"
  varying \"actor\" did \"send\" towards \"target\" concerning \"case\" at \"date\"
  varying \"actor\" did \"deliver\" towards \"target\" concerning \"case\" at \"date\"

In each reading
  \"actor\" must \"notify\" towards \"target\" concerning \"case\" at \"date\"
    under \"notice\" if \"required\"
    fulfilled as \"met\"
    under \"sent\" if \"actor\" did \"send\" towards \"target\" concerning \"case\" at \"date\"
    under \"delivered\" if \"actor\" did \"deliver\" towards \"target\" concerning \"case\" at \"date\"

Evidence
Domain \"people\" contains \"A\", \"B\"
Domain \"cases\" contains \"one\", \"two\"
Domain \"dates\" contains \"today\", \"tomorrow\"
Complete \"required\"
Complete \"actor\" did \"send\" towards \"target\" concerning \"case\" at \"date\"
Complete \"actor\" did \"deliver\" towards \"target\" concerning \"case\" at \"date\""
  let mut src := base
  let mut expected := #[]
  for required in [false,true] do
    for sent in [false,true] do
      for delivered in [false,true] do
        src := src ++ "\n\nReading \"" ++ toString expected.size ++ "\""
        if required then src := src ++ "\nYes \"required\" for \"A\", \"B\", \"one\", \"today\""
        let send := "\nYes \"A\" did \"send\" towards \"B\" concerning \"one\" at \"today\""
        for pair in [("\"A\"","\"B\""),("\"B\"","\"A\""),("one","two"),("today","tomorrow")] do
          src := src ++ send.replace pair.1 pair.2
        if sent then src := src ++ send
        if delivered then src := src ++ send.replace "send" "deliver"
        expected := expected.push (required && (sent || delivered))
  let .ok d := Surface.read src | throw (IO.userError "timed duty did not parse")
  let .ok trace := d.run | throw (IO.userError "timed duty did not run")
  let actual := trace.reports.map fun r =>
    (r.results.getD []).any fun item => item.conclusion.name == "met"
  unless actual == expected.toList do throw (IO.userError "wrong duty or route")


def main : IO Unit := do
  checkRoutes
  let src := (← IO.FS.readFile "examples/il/lost/lost.ruleset") ++ "\n" ++
    (← IO.FS.readFile "examples/il/lost/watch.evidence")
  let marker := "    קיום החובה \"המוצא קיים את חובתו לפי סעיף 2(א)\""
  for bad in [src.replace "חייב לטפל" "רשאי לטפל", src.replace marker (marker ++ "\n" ++ marker),
      src.replace "  המוצא רשאי למסור" (marker ++ "\n  המוצא רשאי למסור"),
      src.replace "בעל הרשות :=" "המוצא :=",src.replace "בעניין \"החפץ\"" "בעניין \"אחר\"",
      src.replace marker (marker.replace "המוצא קיים את חובתו לפי סעיף 2(א)" "החפץ הוא אבידה")] do
    if let .ok _ := Surface.read bad then throw (IO.userError "accepted malformed article")
  let sample := src.replace "      אם החפץ הוא מיטלטלין" "      אם החפץ הוא מיטלטלין\n      וגם החפץ ערכו השעון"
  let .ok d := Surface.read sample | throw (IO.userError "comparison in article")
  unless d.source.text.contains "\"החפץ\" has value \"השעון\"" do throw (IO.userError "missing comparison")
  for lang in [Surface.Language.he,.en] do
    for result in [Surface.articles d lang,Surface.print d lang,Surface.print d lang true] do
      if let .error e := result then throw (IO.userError e)
