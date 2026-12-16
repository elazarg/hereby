import Law.Hebrew
import Lean.Data.Json

open Law.Book Lean

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def entry (h : Law.Rel.Hit) : Json :=
  toJson (h.label :: h.conclusion.name :: h.conclusion.args)

def main (args : List String) : IO Unit := do
  let rules ← IO.FS.readFile "examples/il/gift/gift.ruleset"
  for file in args do
    let data ← IO.FS.readFile file
    let d ← get (Surface.read (rules ++ "\n" ++ data))
    let t ← get d.run
    let rows := (t.reports.zip d.source.readings).map fun (r,row) =>
      Json.mkObj [("name",toJson row.name),("results",toJson ((r.results.getD []).map entry))]
    let out := Json.mkObj [("rows",toJson rows),("summary",toJson ((t.outcomes.getD []).map entry)),
      ("report",toJson (Surface.explain .he t d))]
    IO.println out.compress
