import Law.Projection
import Lean.Data.Json
open Law.Book Law.Rel Lean

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def renderHit (h : Hit) : Json :=
  Json.mkObj [("clause",toJson h.label),("relation",toJson h.conclusion.name),
    ("tuple",toJson h.conclusion.args),("roles",Json.mkObj (h.binding.map fun (k,x) => (k,toJson x)))]

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "expected input directory")
  for mode in ["original","amended","self","coeditor","same-editor","ready"] do
    let rules ← IO.FS.readFile s!"{dir}/{mode}.ruleset"
    for i in [1:6] do
      let e ← IO.FS.readFile s!"{dir}/r{i}.evidence"
      let d ← get (Law.Book.load (rules ++ "\n" ++ e))
      let short ← get (page d)
      let long ← get (page d true)
      let t ← get d.run
      let back ← get (fromReview long.text)
      unless (← get back.doc.run) == t do throw (IO.userError "reading the review changed the trace")
      let rows := t.reports.map fun r => (r.results.getD []).map renderHit
      IO.println <| (Json.mkObj [("mode",toJson mode),("card",toJson i),
        ("readings",toJson rows),("outcomes",toJson ((t.outcomes.getD []).map renderHit)),
        ("short",toJson short.text),("expanded",toJson long.text)]).compress
