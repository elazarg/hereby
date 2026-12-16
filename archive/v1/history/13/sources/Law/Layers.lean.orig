import Law.Framework

/-! Finite, acyclic composition. Each declared result is a complete relation
    before later clauses can observe it. Within a layer use the same checked
    interpreter as the standalone rule language. -/
namespace Law.Layers
open Law.Rel

structure Checked (policy : Policy) where
  stages : List (Document policy)

abbrev Plan := Checked .roles

/-- Forward references, including negative ones, fail the ordinary input check.
    The order is the order of Result declarations, not of rule labels. -/
def check (policy : Policy) (p : Program) : Except String (Checked policy) := do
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
    let doc ← publish policy { p with inputs, outputs := [out], rules := rs }
    stages := stages ++ [doc]
    inputs := inputs ++ [out]
  return ⟨stages⟩

def compile := check .roles

def Checked.run (plan : Checked policy) (frame : Frame) (base : Lookup) : Except String (List Hit) := do
  let mut hits : List Hit := []
  let mut known : Names := []
  for stage in plan.stages do
    let lookup : Lookup := fun a =>
      if known.contains a.name then pure (hits.any (·.conclusion == a)) else base a
    let hs ← Law.Rel.run stage frame lookup
    hits := hits ++ hs
    known := known ++ stage.body.outputs.map Atom.name
  return hits

/-- The public interface for the next stage is a relation. Keep all the
    witnesses in the trace, but a repeated witness cannot multiply a fact. -/
def tuples (hits : List Hit) := (hits.map Hit.conclusion).eraseDups

end Law.Layers
