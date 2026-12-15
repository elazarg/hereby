import Law.Framework
import Law.Induction

/-! Each declared result is a complete relation before later clauses can
    observe it. Induction is local to one explicitly enabled layer. -/
namespace Law.Layers
open Law.Rel

inductive Stage (policy : Policy) where
  | plain (doc : Document policy)
  | inductiveRule (step : Induction.Step policy)

structure Checked (policy : Policy) where
  stages : List (Stage policy)

abbrev Plan := Checked .roles

/-- The order is the order of declarations. Later results are unavailable.
    Only the per-reading book compiler opts into positive induction. -/
def check (policy : Policy) (p : Program) (allowSteps := false) : Except String (Checked policy) := do
  unless p.policy == some policy && !p.outputs.isEmpty do
    throw "expected the declared checking policy and at least one result"
  unless unique (p.rules.map Rule.label) &&
      unique ((p.inputs ++ p.outputs).map Atom.name) do throw "duplicate relation or label"
  unless p.rules.all (fun r => p.outputs.contains r.result) do throw "undeclared result or wrong roles"
  unless p.views.all (fun v => p.inputs.any (·.name == v.relation)) do
    throw "select among original findings only"
  let mut inputs := p.inputs
  let mut stages := []
  for out in p.outputs do
    let rs := p.rules.filter (·.result.name == out.name)
    if rs.isEmpty then throw ("no producer for " ++ out.name)
    let stage := { p with inputs, outputs := [out], rules := rs }
    if allowSteps && rs.any (fun r => !(Induction.calls out.name r).isEmpty) then
      stages := stages ++ [.inductiveRule (← Induction.check policy stage out)]
    else
      stages := stages ++ [.plain (← publish policy stage)]
    inputs := inputs ++ [out]
  return ⟨stages⟩

def compile (p : Program) := check .roles p

def Checked.run (plan : Checked policy) (frame : Frame) (base : Lookup) : Except String (List Hit) := do
  let mut hits : List Hit := []
  let mut known : Names := []
  for stage in plan.stages do
    let lookup : Lookup := fun a =>
      if known.contains a.name then pure (hits.any (·.conclusion == a)) else base a
    let (doc,hs) ← match stage with
      | .plain doc => pure (doc,← Law.Rel.run doc frame lookup)
      | .inductiveRule s => pure (s.doc,Induction.close (← s.instances frame lookup))
    hits := hits ++ hs
    known := known ++ doc.body.outputs.map Atom.name
  return hits

/-- The public interface for the next stage is a relation. Keep all the
    witnesses in the trace, but a repeated witness cannot multiply a fact. -/
def tuples (hits : List Hit) := (hits.map Hit.conclusion).eraseDups

end Law.Layers
