import Law.AuditReport

/-! Replay the last case-only edition and the current penal model with the
    same compiler. Compare actual hits before any reporting or deduplication. -/
open Law.Rel Law.Book

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def read (old : Bool) (file : String) : IO String := do
  let path := "examples/il/penal/" ++ file
  if old then return ← IO.Process.run {cmd := "git", args := #["show","826c8fd:" ++ path]}
  IO.FS.readFile path

private def loadModel (old : Bool) : IO Checked := do
  let src := (← read old "penal.ruleset").trimAsciiEnd.toString ++ "\n\n" ++ (← read old "cases.evidence")
  get (Surface.read src)

private def removeConstants (h : Hit) : Hit :=
  {h with binding := h.binding.filter fun (x,_) => !["סף גיל","סף חודשים","סף דקה"].contains x}

def main : IO Unit := do
  let old ← loadModel true
  let current ← loadModel false
  unless old.source.readings == current.source.readings do throw (IO.userError "changed cases")
  let before := (← get old.run).reports
  let after := (← get current.run).reports
  unless before.length == after.length && before.length == 45 do throw (IO.userError "missing reports")
  let mut count := 0
  for (a,b) in before.zip after do
    let some hits := a.results | throw (IO.userError "missing baseline")
    unless some (hits.map removeConstants) == b.results do
      throw (IO.userError s!"changed hit near offset {count}")
    count := count + hits.length
  IO.println s!"Penal model · {before.length} cases and {count} hits agree after erasing threshold bindings"
