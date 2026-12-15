import Law.Framework
open Law.Rel Law.Framework Law.Register

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def paidTest (g amount : String) := String.intercalate "\n" [
  "Across readings under \"8.5 " ++ g ++ "\"",
  "  test \"named and incurred\" for \"" ++ g ++ "\"",
  "  if all \"" ++ amount ++ "\"",
  "  if some but not all \"0 divided\"",
  "  if none \"0 absent\""]

def evaluate (src fields window : String) : IO (List Report × String) := do
  let doc ← get (pack src fields window)
  let rs ← get (doc.run 0 0)
  let some ans := doc.source.decision.bind (·.answer rs) | throw (IO.userError "incomplete decision")
  return (rs,ans)

def showSets (rs : List Report) (relation : String) :=
  String.intercalate "/" <| rs.map fun r =>
    let xs := ((r.results.getD []).filter (·.conclusion.name == relation)).flatMap (·.conclusion.args)
    if xs.isEmpty then "-" else String.join xs.mergeSort

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "supply transcribed cards directory")
  let src ← IO.FS.readFile "trials/11/first.rules"
  let spec ← IO.FS.readFile "trials/11/first.window"
  let [base,_] := spec.splitOn "\n\n" | throw (IO.userError "window")
  for (label,rules) in [("original",src),
      ("ignore notice",src.replace "  require \"notice names\" for \"reservation\", \"ground\"\n"
                                    "  \"reservation\" equals \"reservation\"\n"),
      ("one rate",src.replace "require \"extended rate\"" "require \"ordinary rate\""),
      ("no excuse",src.replace "require \"pass\" for \"reading\"\n  conclude"
                                "require \"pass\" for \"reading\"\n  exclude \"pass\" for \"reading\"\n  conclude")] do
    if label != "original" && rules == src then throw (IO.userError "edit did not apply")
    for i in [1:10] do
      let f ← IO.FS.readFile s!"{dir}/m{i}.fields"
      let (rs,answer) ← evaluate rules f spec
      let mut extra := []
      for (g,cost) in [("D","1"),("S","2")] do
        let (again,a) ← evaluate rules f (base ++ "\n\n" ++ paidTest g cost)
        unless again == rs do throw (IO.userError "changed record")
        extra := extra ++ [a]
      IO.println (String.intercalate "|" ([label,toString i,showSets rs "incurred",
        showSets rs "named and incurred",answer] ++ extra))
