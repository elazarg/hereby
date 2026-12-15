import Law.Hebrew
open Law.Book

def main : IO Unit := do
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
