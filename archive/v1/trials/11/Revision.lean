import Law.Across
import Lean.Data.Json
open Law.Rel Law.Across Lean

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def assertions (hits : List Hit) := Json.arr <| hits.toArray.map fun h =>
  toJson (h.conclusion.name :: h.conclusion.args)

def answer (t : Trace) : IO Json := do
  let some out := t.statement | throw (IO.userError "no statement")
  let ls := fun (r : Law.Register.Report) => (r.results.getD []).map (·.label)
  return Json.mkObj [
    ("local",toJson (t.reports.map (fun r => assertions (r.results.getD [])))),
    ("labels",toJson (t.reports.map ls)),
    ("common",toJson (t.shared.map fun a => a.name :: a.args)),
    ("final",assertions t.finalHits),
    ("retained",toJson (out.entries.map Law.Balance.Charge.amount)),
    ("returned",toJson out.returned)]

def main (args : List String) : IO Unit := do
  let dir :: names := args | throw (IO.userError "supply cards directory")
  for name in names do
    let text ← IO.FS.readFile s!"{dir}/{name}.framework"
    let doc ← get (Law.Across.load text)
    unless doc.source.text ++ "\n" == text do throw (IO.userError "round trip")
    let t ← get doc.run
    let mut subs := #[]
    if t.reports.length ≤ 4 then
      for i in [1:2^t.reports.length] do
        let keep := (t.reports.zipIdx.filter fun (_,k) => i.testBit k).map Prod.fst
        let p := doc.source.post
        let u ← get (finish doc.plans.last p.links doc.source.base.frame p.schedule keep)
        subs := subs.push (← answer u)
    IO.println <| (Json.mkObj [("id",toJson name),("card",← answer t),("subsets",.arr subs)]).compress
