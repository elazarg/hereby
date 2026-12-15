import Law.Transcript
import Law.Routes
open Law.Continuations Law.Rel Law.Routes

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main (args : List String) : IO Unit := do
  if let "use" :: path :: start :: actions := args then
    let some s := start.toNat? | throw (IO.userError "expected state number")
    for line in ← get (Law.Transcript.read (← IO.FS.readFile path) s actions) do IO.println line
    return
  let cmd :: rules :: record :: office :: view :: rest := args |
    throw (IO.userError "groups export|audit|check RULES RECORD OFFICE VIEW or route RULES RECORD OFFICE FROM TO")
  let r ← IO.FS.readFile rules
  let f ← IO.FS.readFile record
  let o ← IO.FS.readFile office
  let load := fun file => do
    get (Law.Groups.load r f o (← IO.FS.readFile file))
  let d ← load view
  if cmd == "check" && rest.isEmpty then return ← IO.println (Law.Groups.render d.requests)
  let record ← get (readRecord f)
  let a ← get (release record d.machine d.office.rows)
  if cmd == "route" then
    let [target] := rest | throw (IO.userError "expected one destination view")
    let b ← load target
    let out ← get (route a (← get (release record b.machine b.office.rows)))
    for (dst,src) in out.zipIdx do IO.println s!"State {src} becomes {dst}"
    return
  if cmd == "export" && rest.isEmpty then return ← IO.println (Law.Transfer.render a.table)
  unless cmd == "audit" && rest.isEmpty do throw (IO.userError "invalid command or arguments")
  IO.println s!"{a.rows.length} files, visible reports {(a.table.nodes.map Node.report).eraseDups.length}, {a.table.nodes.length} states needed"
  for (x,i) in a.rows.zip a.codes do IO.println s!"  {Law.Office.display x} → state {i}"
