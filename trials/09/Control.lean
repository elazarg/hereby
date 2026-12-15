import Law.Transfer
import Law.Probes
import Law.Archive

open Law.Continuations Law.Office Law.Rel

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)
def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)
def read (s : String) := IO.FS.readFile ("trials/" ++ s)
def fails (x : Except String α) := match x with | .error _ => true | _ => false

def paths (menu : List String) : Nat → List Script
  | 0 => [[]]
  | n+1 => [] :: menu.flatMap fun a => (paths menu n).map (a :: ·)

def test (base name : String) (k : Nat) : IO Study := do
  let office ← read s!"09/{name}.office"
  let d ← get (Law.Office.load (← read (base ++ ".rules")) (← read (base ++ ".record")) office)
  expect (d.doc.text ++ "\n" == office) "canonical"
  let m := d.machine
  let some c := m.certify | throw (IO.userError "no certificate")
  let send := m.code c.tests
  let out ← get (Law.Transfer.publish (m.shrink c.tests))
  let publicTable ← get (Law.Transfer.decode (Law.Transfer.render out.table))
  expect (publicTable.nodes.length == k) "size"
  let all := paths m.menu 4
  for i in m.states do
    for q in all do
      expect (m.trace i q == publicTable.trace (send i) q) "serialization"
  let seen := (m.states.map m.see).eraseDups.length
  IO.println s!"{name} — {m.nodes.length} files, reports {seen}, {k} states, {all.length * m.nodes.length} replays"
  return d

def oldReceipt : IO Unit := do
  let d ← get (Law.Earliest.load (← read "08/notice.rules"))
  let answer := fun ts => do
    let x := Law.Probes.Example.mk true false ts
    let [r] ← get (Law.Earliest.evaluate d (← get (readRecord x.record)))
      | throw (IO.userError "multiple rows")
    pure (anyFor "withdrawal succeeds" r)
  let mut results := []
  for ts in [[2,3,5],[2,4,5],[3,5],[4,5]] do results := results ++ [← answer ts]
  expect (results == [false,false,false,true]) "withdraw first receipt"
  IO.println "Trial 08 — same endpoint profile, different result after deleting receipt A."

def oldGrant : IO Unit := do
  let source ← read "07/grant.rules"
  let base ← read "07/grant.record"
  let statements ← read "07/grant.statements"
  let text := String.intercalate "\n" ((statements.splitOn "\n").take 4) ++
    "\nRetract \"One\" by \"Office\" recorded 2 effective from 1"
  let mut early := []
  let mut counts := []
  for bound in ["Exactly 1 of \"timely\", \"resident\"","Exactly 1 of \"timely\""] do
    let s ← get (Law.Archive.prepare source (base ++ bound) text)
    early := early ++ [Law.Testimony.describe (← get (s.atTime 1 1))]
    let later ← get (s.atTime 1 2)
    counts := counts ++ [(later.retained.filter (anyFor "grant")).length]
  expect (early.eraseDups.length == 1 && counts == [0,1]) "same attributed report"
  IO.println "Trial 07 — same complete printed review. Retracting One exposes 0 versus 1 granting record."

#print axioms Law.Continuations.Machine.replay
#print axioms Law.Continuations.Machine.adaptive
#print axioms Law.Continuations.Machine.Certificate.least
#print axioms Law.Continuations.Machine.adequate_iff
#print axioms Law.Office.injective
#print axioms Law.Transfer.injective

def main : IO Unit := do
  oldReceipt
  oldGrant
  let grant ← test "07/grant" "file" 3
  let m := grant.machine
  let some c := m.certify | throw (IO.userError "grant")
  let code := m.code c.tests
  expect ((m.states.map code) == [0,1,0,2] && !Machine.adequate c m.see) "old file"
  let pub := Law.Transfer.render (m.shrink c.tests)
  expect (pub ++ "\n" == (← read "09/public.table")) "saved"
  let extended ← test "07/grant" "amend" 4
  let some e := extended.machine.certify | throw (IO.userError "amend")
  expect (!Machine.adequate e (fun i => [toString (code i)])) "changed action menu"
  discard <| test "07/grant" "desk" 4
  let study ← test "09/queue" "queue" 8
  let m := study.machine
  let some c := m.certify | throw (IO.userError "queue")
  let key := fun labels i => [display (((study.rows[i]?.map Row.answers).getD []).filter
    fun a => (labels : Names).contains a.1)]
  for slots in [["queued","ready"],["secret","queued","ready"]] do
    expect (Machine.adequate c (key slots) == (slots.length == 3)) "slots"
  let some (i,j,qs) := m.collision c.tests (key ["queued","ready"]) | throw (IO.userError "witness")
  expect (qs == ["step","step","inspect"] && m.trace i qs != m.trace j qs &&
    (paths m.menu 2).all (fun q => m.trace i q == m.trace j q)) "depth"
  IO.println "The queue first separates on step, step, inspect. It never needs the paper-copy bit."
  let base ← read "07/grant.record"
  let r ← read "07/grant.rules"
  let f ← read "09/file.office"
  for x in [f ++ "On \"accept filing\"\n  reply \"again\"\n",f.replace "timely" "ghost",
      f.replace "timely\" to yes" "timely\" to no\n  set \"timely\" to yes",
      f.replace "to yes" "to always", f.replace "grant" "ghost"] do
    expect (fails (Law.Office.load r base x)) "bad edit"
  expect (fails (Law.Office.load r (base ++ "Exactly 1 of \"timely\", \"resident\"") f))
    "constraint broken"
  for line in [pub.replace "enter 0" "enter 9",pub.replace "State 1" "State 0",
    pub.replace "reply \"recorded\" and enter 2" "refuse and enter 2"] do
    expect (fails (Law.Transfer.decode line)) "table"
  IO.println "Rejected six unsafe document edits and three malformed tables."
