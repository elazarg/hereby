import Law.AuditReport

open Law.Book Law.Book.Impact Law.Rel Law.Draft

private def get (e : Except String α) : IO α := do
  match e with
  | .ok a => return a
  | .error msg => throw (IO.userError msg)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def rejects (e : Except String α) (why : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("expected " ++ why))
  expect (msg.contains why) msg

private def read (path : String) : IO Checked := do
  get (Surface.read (← IO.FS.readFile path))

private def gate : IO Unit := do
  let d ← read "experiments/impact/gate.book"
  let ada : Atom := ⟨"admit",["Ada"]⟩
  let s ← get (study d ⟨none,.ground ada⟩ none 2)
  expect (s.trials.length == 36) "missing gate trials"
  let [joint] := s.trials.filter (s.joint decision) | throw (IO.userError "expected one joint withdrawal")
  let .evaluated after := joint.after | throw (IO.userError "joint change needs a result")
  expect (joint.removed.map (·.atom.name) == ["pass","invitation"] &&
    decision s.before == [.yes] && decision after == [.no]) "redundant support"
  let singles := s.trials.take 8
  let changed := singles.filter fun t => match t.after with
    | .evaluated r => !sameEvidence s.before r && decision r == [.yes]
    | _ => false
  expect (changed.length == 2) "changed direct grounds"
  expect (singles.countP (fun t => t.after matches .rejected _) == 1) "invalid singleton became a decision"
  expect (singles.countP (fun t => t.after matches .failed _) == 3) "missing lookup became absence"
  let narrow ← get (focusedStudy d ada)
  expect (narrow.trials.countP (fun t => t.after matches .failed _) == 1) "unrelated lookup"
  let bo ← get (study d ⟨none,.ground ⟨"admit",["Bo"]⟩⟩)
  let some barred := bo.trials.find? (fun t => t.removed.any (·.atom.name == "barred"))
    | throw (IO.userError "missed a negative blocker")
  let .evaluated released := barred.after | throw (IO.userError "blocked")
  expect (decision bo.before == [.no] && decision released == [.yes]) "withdrawal enabled admission"
  rejects (withdraw d [⟨none,ada,true⟩]) "distinct explicit"
  rejects (withdraw d (joint.removed ++ joint.removed)) "distinct explicit"
  let he ← get (Surface.articles d .he)
  let other ← get (Surface.read he.text)
  expect (premises d == premises other) "editing changed across languages"
  IO.println "Gate · paired support, negative blocker, changed grounds, invalid source and missing inputs"

private def offices : IO Unit := do
  let d ← read "experiments/impact/office.book"
  let a : Atom := ⟨"valid",["A"]⟩
  rejects (d.query a) "no finding"
  rejects d.run "no finding"
  expect ((← get (d.focus a)) == [(some 1,.absent)]) "office A"
  let [(_, .supported _)] ← get (d.focus ⟨"missing",["A"]⟩) | throw (IO.userError "guarded negative")
  rejects (d.focus ⟨"valid",["B"]⟩) "no finding"
  rejects (d.focus ⟨"valid",["C"]⟩) "outside offices"
  let openA ← get (withdraw d [⟨none,⟨"filed",["A"]⟩,false⟩])
  rejects (openA.focus a) "no finding"
  let noHolder ← get (withdraw d [⟨none,⟨"appointed",["Ada","A"]⟩,true⟩])
  let [(_, .uncovered [some key])] ← get (noHolder.focus a) | throw (IO.userError "lost coverage key")
  expect (key == ⟨"one holder",["A"]⟩) "wrong group"
  IO.println "Office · unrelated cell skipped, same-key missing cells still fail, coverage retained"

private def families : IO Unit := do
  let watch ← read "experiments/quantification/watch.book"
  let q ← get (Question.parse "every reading supports exactly 1 \"on watch\" over \"roster\"")
  let family ← get (study watch q)
  expect ((premises watch).length == 2 && decision family.before == [.yes]) "hypothetical inputs"
  for trial in family.trials do
    let .evaluated r := trial.after | throw (IO.userError "family failed")
    expect (decision r == [.no] && r.answers.votes.length == 2) "shared premise or changed alternatives"
  rejects (withdraw watch [⟨some 1,⟨"assigned",["Ada"]⟩,true⟩]) "distinct explicit"
  rejects (watch.focus ⟨"always on watch",["Ada"]⟩) "before the register"
  let d ← read "experiments/calculations/flight.book"
  let decisionRule : Atom := ⟨"launch",["Kite"]⟩
  let original ← get (d.query decisionRule)
  let removed ← get (withdraw d [⟨some 1,⟨"reading",["Kite","Ada","5"]⟩,true⟩])
  let result ← get (removed.focus decisionRule)
  expect (result == (← get (removed.query decisionRule)) && result.tail == original.tail &&
    result.head?.map (·.2.verdict) == some .unresolved) "wrong scope or unchecked member"
  IO.println "Families · fixed alternatives, shared edits, local withdrawal and loss of settlement"

private def earliest : IO Unit := do
  let d ← get (Surface.read r#"Roles
  "file" from "files"
  "arrival" from "times"

Findings
  fixed "receipt" for "file", "arrival"
In "receipt" keep earliest "arrival" per "file"

In each reading
  "selected" for "file", "arrival"
    under "Copy" if "receipt"

Evidence
Domain "files" contains "F"
Domain "times" contains "X", "Y"
At 1 in "times" place "X"
At 2 in "times" place "Y"
Complete "receipt"
Yes "receipt" for "F", "X"
Yes "receipt" for "F", "Y""#)
  let s ← get (focusedStudy d ⟨"selected",["F","Y"]⟩)
  let first :: _ := s.trials | throw (IO.userError "no trials")
  let .evaluated r := first.after | throw (IO.userError "no result")
  expect (decision s.before == [.no] && decision r == [.yes]) "earliest did not refresh"
  IO.println "Time · withdrawal restores a previously filtered receipt"

private def keys : IO Unit := do
  let d ← get (Surface.read r#"Roles
  "account" from "accounts"
  "receipt" from "receipts"

Findings
  fixed "submitted" for "account", "receipt"
  fixed "active" for "account"
  key "posted" for "receipt"

In each reading
  "posted" for "account", "receipt"
    under "Post" if "submitted"
  "open" for "account"
    under "Active" if "active"
  "paid" for "account"
    under "Payment" if exactly 1 distinct "receipt" in "posted"

Evidence
Domain "accounts" contains "A", "B", "C"
Domain "receipts" contains "1", "2"
Complete "submitted"
Complete "active"
Yes "active" for "A"
Yes "submitted" for "A", "1"
Yes "submitted" for "B", "2"
Yes "submitted" for "C", "2""#)
  -- A global key on a required relation must hold even outside A.
  rejects d.run "conflicting payloads"
  rejects (d.focus ⟨"paid",["A"]⟩) "conflicting payloads"
  let [(_, .supported _)] ← get (d.focus ⟨"open",["A"]⟩) | throw (IO.userError "unrelated result")
  let edited ← get (withdraw d [⟨none,⟨"submitted",["C","2"]⟩,true⟩])
  let [(_, .supported _)] ← get (edited.focus ⟨"paid",["A"]⟩) | throw (IO.userError "repaired result")
  IO.println "Keys · checked the whole selected relation and skipped an unrelated invalid result"

private def paths : IO Unit := do
  let d ← read "examples/subsidiaries.book"
  let links := (premises d).filter (·.reading == some 3)
  let target := Atom.mk "subsidiary relationship" ["A","D"]
  let observe := fun (doc : Checked) => do
    let full ← doc.query target
    unless (← doc.focus target) == full do throw "wrong selected path"
    let some (_,a) := full[2]? | throw "missing third reading"
    return a.verdict
  let s ← get (experiment d observe (edits links 4))
  expect (s.before == .yes && s.trials.length == 15) "path subsets"
  for t in s.trials do
    let broken := fun x => t.removed.any (·.atom.args.contains x)
    let lost := broken "B" && broken "C"
    expect (t.after == .evaluated (if lost then .no else .yes)) "independent path oracle"
    expect (s.joint id t == (lost && t.removed.length == 2)) "nonminimal path cut"
  IO.println "Control · four minimal cuts, all 15 nonempty deletions verified independently"

/-- Compare the entire Answer, including ordered hits, witness bindings
    and missing keys. Cache the full stage once for all ground questions. -/
private def compareAll (d : Checked) : IO Nat := do
  let p := d.plan
  let reference ← get <| p.rows.mapM fun row => do
    return (← p.initial {p.base with fixed := p.base.fixed ++ row.facts}).1
  let mut n := 0
  for a in p.program.outputs ++ d.source.computed do
    for env in ← get (bindRoles p.program p.base.frame a.args a.name) do
      let target ← get (ground env a)
      let expected := reference.zipIdx.map fun (hits,i) =>
        (some (i+1),Answer.classify p.coverage target hits)
      expect ((← get (d.focus target)) == expected) ("slice differs at " ++ target.text)
      n := n + expected.length
  return n

private def matrix : IO Unit := do
  let header := r#"Roles
  "x" from "points"
  "y" from "points"
  "z" from "points"

Findings
  varying "edge" for "x", "y"

In each reading
  "link" for "x", "y"
    under "Seen" if "edge"
  "loop" for "x"
    under "Returns" if "link" using "x" as "y"
  "single" for "x"
    under "One exit" if exactly 1 distinct "y" in "link"
  "reachable" for "x", "z"
    under "Direct" if "link" using "z" as "y"
    under "Via another" for some "y"
      if "link" and "link" using "y" as "x" using "z" as "y" and not "loop"

Evidence
Domain "points" contains "a", "b", "c"
Complete "edge""#
  let mut readings := #[header]
  for mask in [:512] do
    let mut lines := #["Reading " ++ quote (toString mask)]
    let points := ["a","b","c"]
    for (x,i) in points.zipIdx do
      for (y,j) in points.zipIdx do
        if mask.testBit (3*i+j) then lines := lines.push ("Yes " ++ (Atom.mk "edge" [x,y]).text)
    readings := readings.push (String.intercalate "\n" lines.toList)
  let all ← get (Surface.read (String.intercalate "\n\n" readings.toList))
  let count ← compareAll all
  expect (count == 12288) "incomplete graph sweep"
  IO.println s!"Graphs · {count} focused answers agree over all 512 three-vertex graphs"
  let mut n := 0
  for path in ["experiments/impact/gate.book","experiments/calculations/flight.book",
      "experiments/calculations/ledger.book","examples/subsidiaries.book",
      "experiments/quantification/watch.book"] do
    n := n + (← compareAll (← read path))
  IO.println s!"Books · {n} answers including ordered witnesses, induction, computed tuples and guards"

def main : IO Unit := do
  gate
  offices
  families
  earliest
  keys
  paths
  matrix
