import Law.Alternatives
import Law.Edits

open Law.Rel

private def get (v : Except String α) : IO α :=
  match v with
  | .ok x => pure x
  | .error s => throw (IO.userError s)

private def expect (v : Bool) (s : String) : IO Unit :=
  unless v do throw (IO.userError s)

private def desk : IO Unit := do
  let rules ← IO.FS.readFile "trials/04/desk.rules"
  let record ← IO.FS.readFile "trials/04/desk.record"
  let d ← get (load rules)
  let r ← get (readRecord record)
  let rs ← get (evaluate d r)
  let cube ← get (evaluate d {r with limits := []})
  let credited := "delivery credited"
  let ben : Atom := ⟨credited,["letter","Ada","Ben"]⟩
  let ada : Atom := ⟨credited,["letter","Ada","Ada"]⟩
  let left : Answers := [("A",false),("B",true)]
  let right : Answers := [("A",true),("B",false)]
  expect (rs.map Row.answers == [left,right] &&
    rs.map Row.outcomes == [[ben],[ada]]) "direct recipient table"
  expect (cube.map Row.outcomes == [[],[ben],[ada],[ada,ben]]) "independent table"
  expect (rs.all (anyFor credited) && !rs.all (supports ben) &&
    !rs.all (supports ada)) "witness order"
  let some w ← get (contrast rs (supports ben)) | throw (IO.userError "no pair")
  expect (distance w.yes w.no == 2) "single flip impossible"
  let implied ← get (evaluate d {r with limits := r.limits ++ [.implies "A" "B"]})
  expect (implied.map Row.answers == [left]) "implication"
  for extra in ["Exactly 2 of \"A\", \"B\"", "If \"A\" then \"missing\"",
      "No \"sent by\" for \"letter\", \"Ada\"",
      "No \"sent by\" for \"Ada\", \"letter\"",
      "Open \"B\" on \"sent by\" for \"letter\", \"Ben\""] do
    let bad ← get (readRecord (record ++ extra))
    expect ((evaluate d bad).toOption.isNone) "accepted a broken record"
  expect ((evaluate d {r with closed := []}).toOption.isNone) "implicit negative"
  let sr := rules.replace "  require \"delivered to\" for \"notice\", \"recipient\""
    "  require \"delivered to\" for \"notice\", \"sender\""
  expect ((load sr).toOption.isNone) "recipient swap escaped roles"
  let wrong ← get (load sr .sorts)
  let mistaken ← get (evaluate wrong r)
  expect (mistaken.map Row.outcomes == [[],[ada,ben]]) "recipient swap consequence"
  let reused := rules.replace "  require \"sent by\""
    "  require \"has an account\" for \"sender\"\n  require \"sent by\""
  expect ((load reused).toOption.isNone) "expected overrestriction"
  let reuse ← get (load reused .sorts)
  expect ((← get (evaluate reuse r)).map Row.outcomes == [[ben],[ada]]) "legitimate reuse"
  let renamed := rules.replace "\"delivered to\" for \"notice\", \"recipient\""
    "\"delivered to\" for \"notice\", \"sender\""
  let uniform ← get (load renamed)
  expect ((← get (evaluate uniform r)).map Row.outcomes == [[],[ada,ben]]) "consistent mistake"
  let reversed ← get (readRecord (record
    |>.replace "Yes \"sent by\" for \"letter\", \"Ada\"" "Yes \"sent by\" for \"letter\", \"Ben\""))
  expect ((← get (evaluate d reversed)).all fun row =>
    row.outcomes.all fun a => a.args[1]? == some "Ben") "data identity unchecked"
  let swappedData ← get (readRecord (record.replace "for \"letter\", \"Ada\"\nOpen \"B\""
    "for \"letter\", \"middle\"\nOpen \"B\"" |>.replace "for \"letter\", \"Ben\"\nYes"
    "for \"letter\", \"Ada\"\nYes" |>.replace "\"middle\"" "\"Ben\""))
  expect ((← get (evaluate d swappedData)).map Row.outcomes == [[ada],[ben]]) "value swap"
  let unbound := rules.replace "  require \"has an account\" for \"recipient\"\n" "" |>.replace
    "  require \"delivered to\" for \"notice\", \"recipient\"\n" ""
  for policy in [Policy.roles, .sorts] do
    expect ((load unbound policy).toOption.isNone) "unbound head"
  expect (d.body.render ++ "\n" == rules) "round trip"
  let old ← IO.FS.readFile "trials/04/desk.law"
  let file ← get (Law.Inquiry.parse (← IO.FS.readFile "trials/04/desk.case"))
  for (source,target) in [(old,rs),(old.replace "reached Ben" "reached Ada",mistaken)] do
    let book ← get (Law.Draft.load source)
    let rows ← get (Law.Inquiry.rows book.book file)
    let filtered := rows.filter fun x => (x.values.filter Prod.snd).length == 1
    let actual := filtered.map fun x => x.fired.map Law.Rule.source
    let reference := target.map fun row => row.outcomes.map fun a =>
      if a == ada then "Desk A" else "Desk B"
    expect (actual == reference) "named comparison"
  IO.println (mutations d.body)
  IO.println "Desk matched direct records and named clauses. Distinct roles can coincide."
  IO.println "Pinned roles rejected a wrong edit and a useful reuse. Consistent misdeclaration and two value errors escaped."

/-- For each of eight valuations choose absent, present without support or
    present with support. Independent calculation uses integer XOR. -/
private def allTables : IO Unit := do
  let keys := ["a","b","c"]
  let cube := (Law.Inquiry.completions keys).zipIdx
  let mut varies := 0
  let mut needsSeveral := 0
  for k in [1:6561] do
    let code := fun i => k / 3^i % 3
    let rows := cube.filterMap fun (a,i) =>
      if code i == 0 then none else
      some (Row.mk a (if code i == 2 then [⟨"s",[],⟨"q",[]⟩⟩] else []))
    let mut best := 4
    for i in [0:8] do
      for j in [0:8] do
        if code i == 2 && code j == 1 then
          best := min best ((List.range 3).filter ((i ^^^ j).testBit ·)).length
    match ← get (contrast rows (anyFor "q")) with
    | none => expect (best == 4) "missed a disagreement"
    | some w =>
      expect (distance w.yes w.no == best) "wrong minimum"
      varies := varies+1
      if best > 1 then needsSeveral := needsSeveral+1
  IO.println s!"6560 nonempty tables. {varies} vary. {needsSeveral} require multiple changes."

#print axioms Law.Rel.injective
#print axioms Law.Rel.common_implies_some
#print axioms Law.Rel.certify

def main : IO Unit := do
  desk
  allTables
