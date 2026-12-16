import Law.Framework
import Lean.Data.Json

open Lean Law.Rel Law.Framework Law.Register

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def card (d : Law.Framework.Checked) (r : Report) : IO Json := do
  let some hits := r.results | throw (IO.userError "unexpected coverage gap")
  let clauses := fun name => ((hits.filter (·.label == name)).flatMap (·.conclusion.args)).eraseDups.mergeSort
  let labels := r.evidence.selected.map fun (k,vs) =>
    let xs := ((d.source.evidence.fields.find? (·.name == k)).map Law.Fields.Field.people).getD []
    toString (xs.idxOf (vs.headD "") + 1)
  return Json.mkObj [("reading",toJson (String.join labels)),("marks",toJson r.evidence.selected),
    ("lead",toJson (clauses "Lead")),("silence",toJson (clauses "Silence")),("earns",toJson (clauses "Earn"))]

def main (args : List String) : IO Unit := do
  let dir :: mode := args | throw (IO.userError "supply cards directory")
  let rules ← IO.FS.readFile "trials/10/quay.rules"
  let window ← IO.FS.readFile "trials/10/quay.window"
  let roll ← IO.FS.readFile "trials/10/roll.txt"
  let mut output := #[]
  for i in [1:10] do
    let f ← IO.FS.readFile s!"{dir}/{i}.fields"
    let doc ← get (Law.Framework.pack rules f (window ++ "\n" ++ roll))
    let some test := doc.source.decision | throw (IO.userError "lost decision")
    let rs ← get (doc.run 9 9)
    let some decision := test.answer rs | throw (IO.userError "missing decision")
    expect (test.answer [] == none) "empty family must not pay"
    let one :: _ := rs | throw (IO.userError "missing reading")
    expect (test.answer ({one with results := none} :: rs) == none) "missing result"
    if i == 6 then
      let text := doc.source.text
      expect (text ++ "\n" == (← IO.FS.readFile "trials/10/quay.framework")) "stale example"
      for edit in [text.replace "if none \"Refuse\"" "if none \"Pay\"",
                   text.replace "under \"Roll\"" "under \"Earn\"",
                   text.replace "test \"stipend\"" "test \"defeater\"",
                   text.replace "test \"stipend\" for \"K\"" "test \"stipend\" for \"X\""] do
        expect ((Law.Framework.load edit).toOption.isNone) "invalid decision accepted"
      expect (test.answer (← get (doc.run 9 8)) == none) "real register gap"
    if mode.isEmpty then
      IO.println s!"{i}|{test.label}|{decision}"
    else
      let subsets := (List.range (2^rs.length)).map fun mask =>
        test.answer ((rs.zipIdx.filter fun (_,i) => mask.testBit i).map Prod.fst)
      output := output.push <| Json.mkObj [("number",toJson i),("decision",toJson decision),
        ("rows",Json.arr (← rs.mapM (card doc)).toArray), ("outcomes",toJson subsets),
        ("source",toJson doc.source.text)]
  unless mode.isEmpty do IO.println (Json.arr output).compress
