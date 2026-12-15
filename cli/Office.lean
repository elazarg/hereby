import Law.Transfer
open Law.Continuations Law.Transfer Law.Office Law.Rel

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def report (xs : List String) : IO Unit := for line in xs do IO.println line

def main (args : List String) : IO Unit := do
  if let "use" :: pub :: start :: path := args then
    let m ← get (decode ((← IO.FS.readFile pub).dropSuffix "\n").toString)
    let some i := start.toNat? | throw (IO.userError "expected a state number")
    report (← get (explain m i path))
    return
  let cmd :: rules :: record :: file :: more := args |
    throw (IO.userError "office check|audit|export RULES RECORD OFFICE [extra slots] or use TABLE STATE [actions]")
  let study ← get (Law.Office.load (← IO.FS.readFile rules) (← IO.FS.readFile record)
    (← IO.FS.readFile file))
  if cmd == "check" && more.isEmpty then return ← IO.println study.doc.text
  let m := study.machine
  let some c := m.certify | throw (IO.userError "no certificate, search inconclusive")
  let publicDoc ← get (publish (m.shrink c.tests))
  if cmd == "export" && more.isEmpty then return ← IO.println (render publicDoc.table)
  unless cmd == "audit" do throw (IO.userError "invalid command or argument")
  let xs := study.rows.map Row.answers
  unless unique more && more.all (fun k => (xs.headD []).any (·.1 == k)) do
    throw (IO.userError "expected distinct slot names")
  let key := fun s => m.see s ++ [display ((xs[s]?.getD []).filter fun a => more.contains a.1)]
  IO.println s!"{xs.length} private files, visible reports {(m.states.map m.see).eraseDups.length}, {publicDoc.table.nodes.length} states needed"
  let send := m.code c.tests
  for (x,i) in xs.zipIdx do IO.println s!"  {display x} → state {send i}"
  let ok := Machine.adequate c key
  match m.collision c.tests key with
  | none =>
    unless ok do throw (IO.userError "no witness recovered")
    IO.println "Report and selected slots suffice for all listed actions."
  | some (s,t,q) =>
    if ok then throw (IO.userError "invalid witness")
    IO.println ("Report and selected slots lose a distinction. Try " ++ namesText q)
    for i in [s,t] do
      IO.println (display (xs[i]?.getD []))
      report (← get (explain publicDoc.table (send i) q))
