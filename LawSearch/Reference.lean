import LawSearch.Observations

namespace Law.Observations
open Law

structure Report where
  records : Nat
  summaries : Nat
  difference : Option Difference

/-- Take one representative for each complete reply. Every later record
    must agree with its representative on the entire promise. This uses
    one enumeration budget across all requested outputs and assumptions. -/
def Task.check (t : Task) : Except String Report := do
  let (_,rows) ← t.model.enumerate t.ports fun on s =>
    (on,t.summary.filter s.read,t.questions.filter s.read)
  let mut seen : Std.HashMap (List Wire) (List Parameter × List Wire) := ∅
  let mut difference := none
  for (on,signal,answer) in rows do
    match seen[signal]? with
    | none => seen := seen.insert signal (on,answer)
    | some (first,expected) =>
      if difference.isNone && expected != answer then
        difference := some (← t.replay first on)
  return ⟨rows.length,seen.size,difference⟩

def Report.render (r : Report) : String :=
  let counts := s!"admitted settings {r.records} · distinct summaries {r.summaries}"
  counts ++ "\n" ++ match r.difference with
    | some d => d.render
    | none => if r.records == r.summaries then "preserved · no settings merged" else "preserved"

end Law.Observations
