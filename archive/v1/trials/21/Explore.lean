import Law.AuditReport
import Lean.Data.Json

open Law.Book Lean

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main : IO Unit := do
  let book ← IO.FS.readFile "examples/compatibility/notice.book"
  let mut cases := #[]
  for mask in [:8] do
    let mut text := book
    for (key,i) in ["notice required","paper barred","email barred"].zipIdx do
      if !mask.testBit i then
        text := text.replace ("Yes \"" ++ key ++ "\"") ("No \"" ++ key ++ "\"")
    let d ← get (Surface.read text)
    let plans ← get (Planning.search d)
    let (message,_) := Surface.planReport .en plans
    let (direct,_) := Surface.conflictReport .en d (← get d.conflicts)
    let rows := plans.candidates.map fun c =>
      Json.mkObj [("choices", toJson (c.choices.filterMap fun (name,xs) =>
        if xs.isEmpty then none else some name)), ("failed", toJson (c.grounds.map (·.label)).eraseDups)]
    cases := cases.push (Json.mkObj [("source",toJson text),("rows",toJson rows),
      ("message",toJson message),("direct",toJson direct)])
  IO.println (Json.arr cases).compress
