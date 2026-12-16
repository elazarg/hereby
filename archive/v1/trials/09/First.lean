import Law.Transfer
open Law.Continuations Law.Rel Law.Office

def read (s : String) := IO.FS.readFile ("trials/09/" ++ s)
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def expect (ok : Bool) (why : String) : IO Unit := unless ok do throw (IO.userError why)

structure Test where
  id : String
  agreed : Names
  refused : Bool
  paid : Names
  incurred : Names
  unpaid : Names
  preserved : Names
  hana : Nat
  enough : Bool

def tests : List Test := [
  ⟨"1L",[],true,[],[],[],[],5,true⟩,
  ⟨"1R",["HA"],false,[],["HA"],["HA"],[],5,true⟩,
  ⟨"2L",["HA","HB"],false,["HA"],["HA","HB"],["HB"],[],4,true⟩,
  ⟨"2R",["HA","HB"],false,["HA","HB"],["HA","HB"],[],[],3,false⟩,
  ⟨"3L",["HA"],false,["HA","HB"],["HA"],[],["HB"],4,true⟩,
  ⟨"3R",["HA","HB"],false,["HA","HB"],["HA","HB"],[],[],3,false⟩,
  ⟨"4L",["HA","HB"],false,["HB","HA"],["HA","HB"],[],[],3,false⟩,
  ⟨"4R",["HA","HB"],false,["HB","MA"],["HA","HB"],["HA"],["MA"],4,true⟩,
  ⟨"5L",["HA","HB"],false,["HB"],["HA","HB"],["HA"],[],4,true⟩,
  ⟨"5R",["HC","HB"],false,["HB"],["HB","HC"],["HC"],[],4,true⟩,
  ⟨"5L+",["HA","HB"],false,["HB","HA"],["HA","HB"],[],[],3,false⟩,
  ⟨"5R+",["HC","HB"],false,["HB","HA"],["HB","HC"],["HC"],["HA"],4,true⟩]

def expected (name : String) (codes : Names) := codes.map fun c =>
  Atom.text ⟨name,[if c.startsWith "M" then "Mo" else "Hana",(c.drop 1).toString]⟩

def walk (m : Machine) (i : Nat) (xs : Names) : IO Nat := do
  let mut cur := i
  for x in xs do
    let e := m.act cur ("pay " ++ x)
    expect (e.reply == some "recorded") "rejected transfer"
    cur := e.next
  return cur

def run (payroll : Bool) : IO Unit := do
  let name := if payroll then "payroll" else "leave"
  let src ← read (name ++ ".office")
  let d ← get (Law.Office.load (← read "leave.rules") (← read "leave.record") src)
  expect (src == d.doc.text ++ "\n") "noncanonical source"
  let m := d.machine
  let some c := m.certify | throw (IO.userError "inconclusive")
  let out ← get (Law.Transfer.publish (m.shrink c.tests))
  let table := Law.Transfer.render out.table
  if !payroll then expect (table ++ "\n" == (← read "leave.table")) "stale export"
  let n ← get (Law.Transfer.decode table)
  let send := m.code c.tests
  IO.println s!"{name} — {m.nodes.length} files, {(m.states.map m.see).eraseDups.length} reports, {n.nodes.length} states"
  let mut cut := []
  for x in tests do
    let start := (if x.refused then [] else ["unrefused HA"]) ++ x.agreed.map ("yes " ++ ·)
    let some i := d.rows.findIdx? fun r => r.answers.all fun (k,b) => b == start.contains k
      | throw (IO.userError s!"no file {x.id}")
    let j ← walk n (send i) x.paid
    let days := [s!"\"Hana days left\" count {x.hana}", "\"Mo days left\" count 5"]
    let facts := expected "duty incurred" x.incurred ++ expected "still owed" x.unpaid ++
      expected "protected transfer" x.preserved
    let report := n.see j
    expect (report == (if payroll then facts else []) ++ days) s!"{x.id} output {report}"
    let some h := ((report.reverse[1]?.getD "").splitOn " ").getLast?.bind String.toNat?
      | throw (IO.userError "missing count")
    expect (decide (h ≥ 4) == x.enough) "reader comparison"
    if x.id == "5L" || x.id == "5R" then cut := cut ++ [j]
    if x.id == "5L+" || x.id == "5R+" then
      let some saved := cut[if x.id == "5L+" then 0 else 1]? | throw (IO.userError "missing state")
      expect ((← walk n saved ["HA"]) == j) "next day"
    IO.println s!"{x.id} state {j} — {String.intercalate " / " report}"
  let [l,r] := cut | throw (IO.userError "missing handoff")
  expect (l != r && (n.see l == n.see r) == !payroll) "wrong distinction"
  expect ((n.act l "pay HB").reply.isNone) "double transfer"

def main : IO Unit := do
  run true
  run false
  IO.println "All five pairs matched. Four-day comparison performed in Lean outside the DSL."
