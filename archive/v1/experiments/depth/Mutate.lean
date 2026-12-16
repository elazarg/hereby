import Law.AuditReport
import Lean.Data.Json

/-! Delete exactly one explicit conjunct at a time, keeping the heading
    and witness list fixed. Never edit library code or the corpus.
    Only the query names, never the expected answers, select the comparison. -/
open Law.Book Law.Rel Lean

private def atom (a : Atom) := a.name :: a.args

private def select (queries : Names) (hs : List Hit) : List Atom :=
  (Law.Layers.tuples hs).filter (fun a => queries.contains a.name)

private def difference (before after : List Atom) : Option Json :=
  let removed := before.filter (!after.contains ·)
  let added := after.filter (!before.contains ·)
  if removed.isEmpty && added.isEmpty then none else
    some (Json.mkObj [("lost",toJson (removed.map atom)),("gained",toJson (added.map atom))])

private structure Probe where
  reading : String
  removed : Option Atom
  record : Record
  expected : List Atom

private def examples (d : Checked) (qs : Names) : Except String (List Probe × List Probe × Nat) := do
  let p := d.plan
  let mut original := #[]
  let mut fewer := #[]
  let mut rejected := 0
  -- Every input is closed. Leave mandatory single-valued columns intact.
  let optional := (d.source.facts.filter (·.single.isNone)).map (·.sig.name)
  for (row,title) in p.rows.zip d.source.readings do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let (hs,_) ← p.initial r
    original := original.push ⟨title.name,none,r,select qs hs⟩
    for (a,yes) in r.fixed do
      if !yes || !optional.contains a.name then continue
      let smaller := {r with fixed := r.fixed.erase (a,true)}
      match p.initial smaller with
      | .error _ => rejected := rejected + 1
      | .ok (hits,_) => fewer := fewer.push ⟨title.name,some a,smaller,select qs hits⟩
  return (original.toList,fewer.toList,rejected)

private def compareRows (d : Checked) (qs : Names) (rows : List Probe) : Except String (Option Json) := do
  for row in rows do
    let (hs,_) ← d.plan.initial row.record
    if let some diff := difference row.expected (select qs hs) then
      return some (Json.mkObj [("reading",toJson row.reading),("fact",toJson (row.removed.map atom)),
        ("difference",diff)])
  return none

private def evaluate (s : Source) (qs : Names) (orig fewer : List Probe) : String × Json :=
  match s.check with
  | .error msg => ("invalid",toJson msg)
  | .ok d =>
    match compareRows d qs orig with
    | .error msg => ("error",toJson msg)
    | .ok (some diff) => ("authored",diff)
    | .ok none =>
      match compareRows d qs fewer with
      | .error msg => ("deletion error",toJson msg)
      | .ok (some diff) => ("deletion",diff)
      | .ok none => ("survives",Json.null)

private def mutate (d : Checked) (qs : Names) : Except String Json := do
  let (orig,fewer,rejected) ← examples d qs
  let mut results := #[]
  for defn in d.source.per do
    let clauses := defn.clauses ++ defn.performance.toList.flatMap Performance.routes
    for clause in clauses do
      if clause.tests.length < 2 then continue
      for (test,i) in clause.tests.zipIdx do
        let change := fun (c : Clause) => if clause.label == c.label then
          {c with tests := c.tests.eraseIdx i} else c
        let per := d.source.per.map fun b =>
          {b with clauses := b.clauses.map change, performance :=
            b.performance.map fun pf => {pf with routes := pf.routes.map change}}
        let (status,witness) := evaluate {d.source with per} qs orig fewer
        results := results.push <| Json.mkObj [("label",toJson clause.label),("index",toJson i),
          ("condition",toJson test.text),("status",toJson status),("witness",witness)]
  return Json.mkObj [("deletions",toJson fewer.length),("rejected",toJson rejected),("edits",Json.arr results)]

def main (args : List String) : IO Unit := do
  for pair in args do
    let .ok ((path,qs) : String × Names) := Json.parse pair >>= fromJson?
      | throw (IO.userError "expected a path and query names")
    match Surface.read (← IO.FS.readFile path) >>= (mutate · qs) with
    | .error e => throw (IO.userError (path ++ " — " ++ e))
    | .ok out => IO.println out.compress
