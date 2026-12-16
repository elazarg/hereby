import Law.Archive
import Lean.Data.Json
open Lean Law.Testimony

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def read (s : String) := IO.FS.readFile ("trials/07/" ++ s)

def describeReview (r : Review) : Json :=
  let ss := units r.policy r.current
  let rs := r.retained.map fun row =>
    let gs := support ss row
    Json.mkObj [("values",toJson row.answers),("hit",toJson (!row.hits.isEmpty)),
      ("support",toJson (gs.map fun x => (x.id,x.claims)))]
  Json.mkObj [("live",toJson (r.current.map Statement.id)),("rows",Json.arr rs.toArray),
    ("conflicts",toJson (r.conflicts.map fun cs => cs.map Statement.id))]

def main : IO Unit := do
  let rules ← read "estate.rules"
  let record ← read "estate.record"
  let mut cases := #[]
  for doc in ["new-order","verified","correction-ontario"] do
    let src ← read (doc ++ ".archive")
    let study ← get (Law.Archive.prepare rules record src)
    let mut cells := #[]
    for (day,known) in [(1,1),(2,2),(4,4),(4,6),(6,6)] do
      let r ← get (study.atTime day known)
      cells := cells.push (Json.mkObj [("day",toJson day),("known",toJson known),("review",describeReview r)])
    cases := cases.push (Json.mkObj [("text",toJson src),("cells",Json.arr cells)])
  let base ← get (prepare (← read "grant.rules") (← read "grant.record") (← read "grant.statements"))
  let mut choices := #[]
  for p in [Policy.together,.apart,.strict,.requireSource "Office",.requireSource "Applicant"] do
    let doc := {base.source.doc with policy := p}
    let r := review doc 2 2 base.rows
    choices := choices.push (Json.mkObj [("text",toJson doc.text),("review",describeReview r)])
  IO.println (Json.mkObj [("histories",Json.arr cases),("policies",Json.arr choices)]).compress
