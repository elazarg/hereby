import Law.Units
import Law.Transcript
import Law.Fields
open Law.Continuations Law.Rel Law.Groups Law.Routes Law.Units

def read (s : String) := IO.FS.readFile ("trials/09/" ++ s)
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def expect (ok : Bool) (why : String) : IO Unit := unless ok do throw (IO.userError why)
def yes (r : Answers) (k : String) := r.lookup k == some true
def count (x : Bool) := if x then 1 else 0

def key (xs : Answers) :=
  let y := yes xs
  [y "unrefused HA" && !y "pay HA", !y "pay HB", !y "pay MA", y "yes HA" && y "yes HB"]

def checkUnits (d : Study) (name initial : String) (g : Plan) : IO Unit := do
  let rs := d.office.rows
  let byRow := fun i => rs[i]?.getD ⟨[],[]⟩
  let m := d.machine
  let book : Account := {
    stock := fun i => g.members (byRow i).hits
    charge := fun i a => Id.run do
      let row := byRow i
      let code := (a.drop 4).toString
      if (m.act i a).reply.isSome && code.startsWith initial && yes row.answers ("yes " ++ code) then
        return some (code.drop 1).toString
      return none
  }
  expect (valid m book) ("unit identity " ++ name)
  for i in m.states do
    let y := yes (byRow i).answers
    let bill := ["A","B","C"].filter fun u =>
      y ("yes " ++ initial ++ u) && y ("pay " ++ initial ++ u)
    expect (book.stock i == ["A","B","C","D","E"].filter (fun u => !bill.contains u)) "stock"
  IO.println s!"{name} — {rs.length * m.menu.length} transitions preserve every unit or debit exactly the matching unit."

def checkMo (both : Study) (rules record office v : String) : IO Unit := do
  let more ← get (Law.Groups.load rules
    (record ++ "Open \"yes MA\" on \"agreed written request\" for \"Mo\", \"A\"\n") office v)
  let [hg,mg] := more.plans | throw (IO.userError "plans")
  checkUnits more "Hana" "H" hg
  checkUnits more "Mo" "M" mg
  let some i := more.office.rows.findIdx? (fun r => yes r.answers "yes MA" && !yes r.answers "pay MA")
    | throw (IO.userError "no positive Mo example")
  let j := (more.machine.act i "pay MA").next
  expect ((more.machine.see j).any (·.endsWith "— 4") &&
    more.machine.nodes.length == 2*both.machine.nodes.length) "Mo remains constant"

def protection : IO Unit := do
  let test := fun (s : String) => do
    let doc ← get (Law.Rel.load s)
    let rs ← get (Law.Rel.evaluate doc (← get (readRecord (← read "protection.record"))))
    return rs.map fun r => (yes r.answers "error",yes r.answers "request",anyFor "protected under 28B 2" r)
  let source ← read "protection.rules"
  let out ← test source
  expect (out.length == 4 && out.all (fun (e,r,b) => b == (e && !r))) "independent inputs"
  for line in ["  require \"paid out incorrectly\"","  exclude \"requested this payment\""] do
    let changed := (source.splitOn "\n").filter (!·.startsWith line)
    let results ← test (String.intercalate "\n" changed)
    expect (((out.zip results).filter fun (a,b) => a != b).length == 1) "missing guard survived"
  IO.println "Independent error and request inputs — one protected combination of four. Both omissions detected."

def earlier : IO Unit := do
  let old ← get (Law.Rel.load (← read "../05/gdpr.rules"))
  let f := (← get (Law.Fields.load (← read "../05/gdpr.fields"))).file
  let [q] ← get (Law.Groups.parse ((← read "recipients.view").dropSuffix "\n").toString)
    | throw (IO.userError "query")
  let g ← get (prepare old.body (← get (readRecord f.base)).frame q)
  let rs ← get (Law.Fields.evaluate old f)
  expect ((rs.map fun r => g.members (r.hits ++ r.hits)) == [["A","B"],["A"],["B"]]) "older field"
  expect (g.members [] == []) "empty"
  expect ((prepare old.body (← get (readRecord f.base)).frame {q with fixed := q.fixed.take 1}).toOption.isNone)
    "silent pooling"
  IO.println "Trial 05 — 2, 1, 1 distinct recipients, unchanged by duplicate derivations. Empty group counts zero."

def reader : IO Unit := do
  let mut before := []
  let mut after := []
  for t in ["a.table","b.table"] do
    let src ← read t
    let m ← get (Law.Transfer.decode (src.dropSuffix "\n").toString)
    before := before ++ [← get (Law.Transfer.explain m 0 ["go"])]
    after := after ++ [← get (Law.Transcript.read src 0 ["go"])]
    expect ((Law.Transcript.read (src.replace "go" "go\u2028") 0 []).toOption.isNone) "line break"
  expect (before.eraseDups.length == 2 && after.eraseDups.length == 2) "transcript collision"
  IO.println "Both readers now distinguish the two transcripts with explicit report labels."

#print axioms Law.Groups.injective
#print axioms Law.Groups.member_iff
#print axioms Law.Groups.no_double_count
#print axioms Law.Units.once
#print axioms Law.Routes.commute

def main : IO Unit := do
  reader
  earlier
  protection
  let r ← read "units.rules"
  let f ← read "units.record"
  let o ← read "units.office"
  let v ← read "both.view"
  let t ← read "four.view"
  let both ← get (Law.Groups.load r f o v)
  let four ← get (Law.Groups.load r f o t)
  for x in [t.replace "4 " "04 ",t.replace "4 " "-1 ",t.replace "Hana" "Unknown",
      t.replace "employee" "portion",t.replace "days left" "transferred",t ++ t,
      t.replace " with \"employee\" set to \"Hana\"" ""] do
    expect ((Law.Groups.load r f o x).toOption.isNone) "invalid group accepted"
  let [hg,mg] := both.plans | throw (IO.userError "expected two counts")
  checkUnits both "Hana" "H" hg
  checkUnits both "Mo" "M" mg
  checkMo both r f o v
  let old ← get (Law.Office.load (← read "leave.rules") (← read "leave.record") (← read "payroll.office"))
  let mutant ← get (Law.Office.load
    ((← read "leave.rules").replace "  require \"no written refusal\" for \"employee\", \"portion\"\n" "")
    (← read "leave.record") (← read "payroll.office"))
  expect (mutant.machine == old.machine) "specialization"
  IO.println "Omitting the refusal check survives all 80 first files and their edges."
  let fixed ← get (readRecord f)
  let a ← get (release (← get (readRecord (← read "leave.record"))) old.machine old.rows)
  let b ← get (release fixed both.machine both.office.rows)
  let c ← get (release fixed four.machine four.office.rows)
  expect ([a.table.nodes.length,b.table.nodes.length,c.table.nodes.length] == [80,30,16]) "state counts"
  let swapped := {c with bindings := (c.bindings.map Prod.fst).reverse.zip (c.bindings.map Prod.snd)}
  expect ((route c swapped).toOption.isNone) "labels silently reassigned"
  let ab ← get (route a b)
  let bc ← get (route b c)
  let ac ← get (route a c)
  expect (ab.map (send bc) == ac && (route b a).toOption.isNone && (route c b).toOption.isNone) "conversion"
  expect (Law.Transfer.render c.table ++ "\n" == (← read "four.table")) "export"
  expect (send ab 66 == 24 && send ab 42 == 14 && send bc 24 == 10 && send bc 14 == 6) "case five"
  IO.println "80 payroll → 30 balance → 16 threshold states. Direct conversion agrees. Both reversals fail."
  let m := four.machine
  let keys := c.rows.map key
  expect (keys.eraseDups.length == 16) "unused code"
  for i in m.states do
    let x := c.rows[i]?.getD []
    let y := yes x
    let n := 5 - count (y "yes HA" && y "pay HA") - count (y "yes HB" && y "pay HB")
    let bits := key x
    expect (m.see i == [(four.requests.head?.map Query.text |>.getD "") ++ " — " ++
      (if n ≥ 4 then "yes" else "no")]) "threshold"
    expect (both.machine.see i == (both.plans.zip [n,5]).map fun (g,k) => g.query.text ++ " — " ++ toString k)
      "counts"
    for j in m.states do
      expect ((bits == keys[j]?.getD []) == (c.codes[i]? == c.codes[j]?)) "four flags"
    for (action,p) in m.menu.zipIdx do
      let e := m.act i action
      expect (e.reply.isSome == bits[p]?.getD false && keys[e.next]? == some (bits.set p false))
        "four flag transition"
  IO.println "All 6400 ordered pairs agree with the four proposed flags. Checked 240 flag updates."
  IO.println "Case 5 resumes from payroll 66 and 42, balances 24 and 14, threshold 10 and 6."
