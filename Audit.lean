import Law.Earliest
import Law.Edits

open Law.Rel

private def get (v : Except String α) : IO α :=
  match v with
  | .ok x => pure x
  | .error msg => throw (IO.userError msg)

private def outcomeSet (rs : List Row) := rs.map Row.outcomes
private def equalSets (xs ys : List Atom) :=
  xs.all (ys.contains ·) && ys.all (xs.contains ·)

private def edits (d : Document .roles) (r : Record) : IO Unit := do
  let original := outcomeSet (← get (evaluate d r))
  IO.println (mutations d.body)
  for relation in [true,false] do
    let mut changed := 0
    let mut same := 0
    let mut failed := 0
    for (isRel,q) in changes d.body do
      unless isRel == relation do continue
      if (q.validate .sorts).toOption.isNone then continue
      let other ← get (publish .sorts q)
      match evaluate other r with
      | .error _ => failed := failed+1
      | .ok rs =>
        let new := outcomeSet rs
        if original.length == new.length && (original.zip new).all (fun (x,y) => equalSets x y)
        then same := same+1
        else changed := changed+1
    let kind := if relation then "Relation" else "Comparison"
    IO.println s!"{kind} edits admitted by sorts — {changed} changed answers, {same} unchanged here, {failed} evaluation errors."

private def review (d : Law.Earliest.Checked) (r : Record) : IO Unit := do
  let before ← get (evaluate d.doc r)
  let after ← get (Law.Earliest.evaluate d r)
  IO.println s!"{after.length} admissible records."
  for view in d.views do IO.println view.text
  for (a,b) in before.zip after do
    if !b.answers.isEmpty then IO.println (assignment b.answers)
    for x in a.hits do
      if !b.hits.contains x then
        IO.println s!"  Removed support from {x.label} — {x.conclusion.text}"
        IO.println ("    " ++ String.intercalate ", " (x.binding.map fun (k,v) => k ++ " = " ++ v))
    for x in b.hits do IO.println s!"  {x.label} supports {x.conclusion.text}"
    if b.hits.isEmpty then IO.println "  No supported result."
  for out in d.doc.body.outputs do
    IO.println (← get (report after ("Some tuple for " ++ out.name) (anyFor out.name)))
    for a in ((after.flatMap Row.outcomes).filter (·.name == out.name)).eraseDups do
      IO.println (← get (report after ("  " ++ a.text) (supports a)))

def main (args : List String) : IO Unit := do
  match args with
  | ["check",file] =>
    let d ← get (Law.Earliest.load (← IO.FS.readFile file))
    IO.println d.spec.render
  | [action,file,record] =>
    let s ← IO.FS.readFile file
    let r ← get (readRecord (← IO.FS.readFile record))
    if action == "review" then review (← get (Law.Earliest.load s)) r
    else if action == "edits" then edits (← get (Law.Rel.load s)) r
    else throw (IO.userError "expected review or edits")
  | _ => throw (IO.userError "audit check RULES | review RULES RECORD | edits ORIGINAL_RULES RECORD")
