import Law.Routes
import Lean.Data.Json
open Lean Law.Continuations Law.Routes Law.Rel

def read (s : String) := IO.FS.readFile ("trials/09/" ++ s)
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def nodes (m : Machine) := Json.arr <| m.nodes.toArray.map fun n =>
  Json.mkObj [("report",toJson n.report),("edges", toJson (n.edges.map fun e => (e.reply,e.next)))]

def sample (name : String) (m : Machine) (r : Record) (rows : List Row) (src : String) : IO Json := do
  let out ← get (release r m rows)
  return Json.mkObj [("key",toJson name),("menu",toJson m.menu),("values",toJson out.rows),
    ("codes",toJson out.codes),("original",nodes m),("states",nodes out.table),("source",toJson src)]

def main : IO Unit := do
  let mut data := #[]
  for (name,base,office) in [("both","units","units"),("four","units","units"),
      ("payroll","leave","payroll"),("queue","queue","queue"),
      ("file","../07/grant","file"),("amend","../07/grant","amend"),
      ("balancesOnly","units","ack"),("answerOnly","units","ack"),("silent","queue","silent")] do
    let rules ← read (base ++ ".rules")
    let record ← read (base ++ ".record")
    let doc ← read (office ++ ".office")
    let ctx ← get (readRecord record)
    let src := rules ++ "\n" ++ record ++ "\n" ++ doc
    if base == "units" then
      let which := if name == "balancesOnly" then "both" else if name == "answerOnly" then "four" else name
      let view ← read (which ++ ".view")
      let d ← get (Law.Groups.load rules record doc view)
      data := data.push (← sample name d.machine ctx d.office.rows (src ++ "\n" ++ view))
    else
      let d ← get (Law.Office.load rules record doc)
      data := data.push (← sample name d.machine ctx d.rows src)
  IO.println (Json.arr data).compress
