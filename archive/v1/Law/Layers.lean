import Law.Framework
import Law.Induction
import Law.Relations.Bindings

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

def compileStage (policy : Policy) (stage : Program) (out : Atom) (allowSteps : Bool) :=
  if allowSteps && stage.rules.any (fun r => !(Induction.calls out.name r).isEmpty) then
    (Induction.check policy stage out).map Stage.inductiveRule
  else (publish policy stage).map Stage.plain

def buildStages (policy : Policy) (p : Program) (allowSteps : Bool) :
    List Atom → List Atom → Except String (List (Stage policy))
  | _, [] => .ok []
  | inputs, out :: more => do
    let rs := p.rules.filter (·.result.name == out.name)
    if rs.isEmpty then throw ("no producer for " ++ out.name)
    let stage := { p with inputs, outputs := [out], rules := rs }
    let current ← compileStage policy stage out allowSteps
    return current :: (← buildStages policy p allowSteps (inputs ++ [out]) more)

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
  return ⟨← buildStages policy p allowSteps p.inputs p.outputs⟩

def compile (p : Program) := check .roles p

/-- A focused run requests whole relations or individual ground cells.
    The default request is unrestricted. -/
structure Selection where
  whole : String → Bool := fun _ => true
  cells : List Atom := []

def Selection.only (cells : List Atom) : Selection := ⟨fun _ => false,cells.eraseDups⟩

def Selection.includes (d : Selection) (name : String) :=
  d.whole name || d.cells.any (·.name == name)

def Selection.allows (d : Selection) (a : Atom) :=
  d.whole a.name || d.cells.contains a

def Selection.choices (d : Selection) (head : Atom) :=
  d.cells.filterMap fun cell =>
    if cell.name == head.name && cell.args.length == head.args.length then
      some (head.args.zip cell.args) else none

def Selection.assign (d : Selection) : Assignments := fun p f r => do
  if d.whole r.result.name then return ← Rel.bind p f r
  let choices := d.choices r.result
  let cs ← bindColumns p f r.label r.result.args r.vars choices.length
  return Bindings.restrict cs choices

def Stage.document : Stage policy → Document policy
  | .plain doc => doc
  | .inductiveRule step => step.doc

def Stage.outputs (stage : Stage policy) := stage.document.body.outputs.map Atom.name

def Stage.evaluate (plain recursive : Assignments) (frame : Frame) (base : Lookup) :
    Stage policy → Except String (List Hit)
  | .plain doc => Rel.runWith plain doc frame base
  | .inductiveRule step => (step.instancesWith recursive frame base).map Induction.close

/-- Publish the completed relation, including the empty relation. Repeated
    grounds stay in the trace and supply a single membership answer. -/
def rows (hits : List Hit) (name : String) : List Names :=
  hits.filterMap fun h => if h.conclusion.name == name then some h.conclusion.args else none

def extend (base : Lookup) (names : Names) (hits : List Hit) : Lookup :=
  names.foldl (fun ask name =>
    let facts := rows hits name
    fun a =>
      if name == a.name then .ok (facts.contains a.args) else ask a) base

def evaluateStages (plain recursive : Assignments) (f : Frame) :
    List (Stage policy) → Lookup → Array Hit → Except String (List Hit × Lookup)
  | [], ask, hits => .ok (hits.toList,ask)
  | stage :: rest, ask, hits => do
    let more ← stage.evaluate plain recursive f ask
    evaluateStages plain recursive f rest (extend ask stage.outputs more) (hits ++ more.toArray)

def runStages (plain recursive : Assignments) (f : Frame) (stages : List (Stage policy))
    (base : Lookup) (hits : Array Hit) :=
  (evaluateStages plain recursive f stages base hits).map Prod.fst

/-- A skipped cell is unavailable, even in a relation for which some
    other cells were computed. This also protects negative reads. -/
def Selection.publish (d : Selection) (ask : Lookup) (names : Names) (hits : List Hit) : Lookup :=
  let next := extend ask names hits
  fun a => if names.contains a.name && !d.allows a then
    .error ("outside selection " ++ a.text)
  else next a

def Selection.evaluate (d : Selection) (f : Frame) (ask : Lookup) (stage : Stage policy) :=
  if stage.document.body.rules.any (fun r => d.includes r.result.name) then
    stage.evaluate d.assign Rel.bind f ask
  else .ok []

def Selection.walk (d : Selection) (f : Frame) :
    List (Stage policy) → Lookup → Array Hit → Except String (List Hit × Lookup)
  | [], ask, hits => .ok (hits.toList,ask)
  | stage :: rest, ask, hits => do
    let more ← d.evaluate f ask stage
    d.walk f rest (d.publish ask stage.outputs more) (hits ++ more.toArray)

def Checked.runWith (selection : Selection) (plan : Checked policy) (frame : Frame) (base : Lookup) :=
  (selection.walk frame plan.stages base #[]).map Prod.fst

def Checked.run (plan : Checked policy) (frame : Frame) (base : Lookup) :=
  runStages bind bind frame plan.stages base #[]

/-- The public interface for the next stage is a relation. Keep all the
    witnesses in the trace, but a repeated witness cannot multiply a fact. -/
def tuples (hits : List Hit) := (hits.map Hit.conclusion).eraseDups

end Law.Layers
