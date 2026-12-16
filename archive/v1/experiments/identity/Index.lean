import Law.AuditReport
import Law.Explanation

/-! Compare ordered, multiplicity-preserving traces with the exhaustive interpreter. -/
open Law.Book Law.Rel

private def get (v : Except String α) : IO α := do
  match v with
  | .ok a => return a
  | .error msg => throw (IO.userError msg)

private def check (ok : Bool) (msg : String) : IO Unit :=
  unless ok do throw (IO.userError msg)

private def compareTrace (raw : String) : IO Unit := do
  let d ← get (Surface.read raw)
  let p := d.plan
  for row in p.rows do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let expected ← get (p.first.run r.frame (r.lookup []))
    let some actual := Law.Indexed.run? p.first r | throw (IO.userError "unexpected fallback")
    check (actual == expected) "different witnesses or order"

private def graphs : IO Unit := do
  let base := r#"Roles
  "x" from "points"
  "y" from "points"
  "z" from "points"

Findings
  varying "edge" for "x", "y"

In each reading
  "loop" for "x"
    under "Reflexive edge" if "edge" using "x" as "y"
  "two steps" for "x", "z"
    under "Intermediate vertex" for some "y" if "edge" and "edge" using "y" as "x" using "z" as "y"
  "reachable" for "x", "z"
    under "Direct" if "edge" using "z" as "y"
    under "Indirect" if "two steps" and not "loop"

Evidence
Domain "points" contains "b", "a"
Complete "edge""#
  let mut cases := #[base]
  for mask in [:16] do
    let mut lines := #["Reading " ++ Law.Draft.quote (toString mask)]
    for (pair,i) in [["a","a"],["a","b"],["b","a"],["b","b"]].zipIdx do
      if mask.testBit i then lines := lines.push ("Yes " ++ Atom.text ⟨"edge",pair⟩)
    cases := cases.push (String.intercalate "\n" lines.toList)
  compareTrace (String.intercalate "\n\n" cases.toList)

private def fallback : IO Unit := do
  let base := r#"Roles
  "x" from "points"
  "y" from "points"

Findings
  fixed "edge" for "x", "y"
  fixed "listed" for "x"

In each reading
  "earlier" for "x", "y"
    under "Blocked" if "edge" and "listed" and "x" precedes "y"

Evidence
Domain "points" contains "1", "bad"
At 1 in "points" place "1"
Complete "edge"
Complete "listed""#
  -- Numeric domains are checked at load. Inject the bad value into a
  -- fresh runtime record to exercise the independent index precondition.
  let malformed := (← get (Surface.read base)).plan.base
  for (raw,record,why) in [(base,none,"missing time"),
      ((base.replace "precedes" "is less than").replace "bad" "2",some malformed,"natural quantity"),
      ((base.replace "precedes" "differs from").replace "\nComplete \"listed\"" "",none,"no finding")] do
    let d ← get (Surface.read raw)
    let p := d.plan
    let r := record.getD p.base
    check (Law.Indexed.run? p.first r).isNone "pruned error"
    let .error msg := p.first.run r.frame (r.lookup []) | throw (IO.userError "missing error")
    let .error actual := p.initial r | throw (IO.userError "hidden error")
    check (actual == msg && actual.contains why) actual

private def pages : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "experiments/identity/orders.book"))
  let some row := (← get (Explanation.initial d))[3]? | throw (IO.userError "reading")
  let label := "Competing assignments"
  let mut got := []
  let mut offset := 0
  for _ in [:8] do
    let page ← get (Explanation.page d 4 label offset 3)
    got := got ++ page.attempts
    let some next := page.nextOffset | break
    offset := next
  check (got == row.attempts.filter (·.hit.label == label)) "paged diagnostics disagree"
  for (reading,start,size) in [(0,0,1),(1,9,1),(1,0,0)] do
    let .error _ := Explanation.page d reading label start size | throw (IO.userError "invalid page")

def main : IO Unit := do
  for file in ["experiments/identity/orders.book","experiments/identity/grants.book",
      "experiments/limits/orders.book","examples/applicability/election.book",
      "experiments/turns/lantern.book","experiments/evidence/revocation.book"] do
    compareTrace (← IO.FS.readFile file)
  graphs
  fallback
  pages
  IO.println "Indexed evaluation · traces agree on 6 books and all 16 binary graphs, errors and pages preserved"
