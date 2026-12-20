import Interaction

/-! A small GDL-II-style execution convention for ordinary books.
    A position is one named value. Each role chooses one action. All
    actions read the same position, then the book gives one new position
    and a set of percepts for each role. No new syntax or evaluator. -/
open Law
namespace Interaction.Protocol

structure Position where
  name : String
  terminal : Bool
  menus : List (String × List String)
  outcomes : List String
  deriving BEq, Repr

abbrev Joint := List (String × String)
abbrev Stage := Layer Position String String (List String)

structure Edge where
  source : String
  joint : Joint
  target : Position
  signals : List (String × List String)
  deriving BEq, Repr

structure Machine where
  initial : Position
  positions : List Position
  edges : List Edge

def Machine.start (m : Machine) : Stage := Layer.start [m.initial]

def Machine.moves (m : Machine) (l : Stage) (h : l.Point) :
    List (Move Position String String (List String)) :=
  m.edges.filterMap fun e => do
    guard (e.source == h.state.name)
    return ⟨e.target, fun r => (e.joint.lookup r).getD "", fun r => (e.signals.lookup r).getD []⟩

/-- These names are local conventions of this adapter. Refuse a
    static fact where the runner must supply an entire table. -/
private def checkInterface (b : Book) : Except String Unit := do
  let c ← b.elaborate
  let ports : List (String × List String) := [
    ("current",["Position"]), ("does",["Role","Action"]),
    ("initial",["Position"]), ("available",["Role","Action"]),
    ("terminal",[]), ("outcome",["Result"]), ("successor",["Position"]),
    ("sees",["Role","Signal"])]
  let dynamic := ["current","does"]
  for (name,sorts) in ports do
    let some s := c.interface.find? (·.name == name) | throw s!"missing port {name}"
    let mode := if dynamic.contains name then some InputMode.openRows else none
    unless s.roles.map Prod.snd == sorts && s.mode == mode do
      throw s!"expected {if mode.isSome then "open input" else "definition"} {name}({String.intercalate "," sorts})"
  let cost ← Evaluation.text c.preflight
  unless b.assumptions.isEmpty && cost.questions == 0 &&
      b.relations.all (·.coverage.isNone) do
    throw "the protocol pilot excludes assumptions, across, applies and coverage guards"
  let record ← b.record
  unless record.length == cost.inputs do throw "missing required input to the protocol"
  for (a,e) in record do
    if dynamic.contains a.name then
      let .var (.pending cell) := e | throw s!"the protocol supplies {a}"
      unless cell == a do throw s!"the protocol supplies {a}"
    else if !e.vars.isEmpty then throw s!"unsettled external input {a}"

/-- Time separation is a dependency check on the linked circuit.
    Indirect reads through auxiliaries count too. -/
private def checkReads (m : Model) (names inputs : List String) : Except String Unit := do
  let ports := (m.outputs.filter fun a => names.contains a.name).map Wire.cell
  for p in m.parameters ports do
    if let .pending a := p then
      if inputs.contains a.name then continue
    throw s!"{String.intercalate "/" names} cannot depend on {p} here"

private def combinations (p : Position) (remaining : Nat) : Except String (List Joint) := do
  if p.terminal then return []
  let mut partials : List Joint := [[]]
  for (r,as) in p.menus.reverse do
    if as.isEmpty then throw s!"no move for {r} at {p.name}"
    if as.length * partials.length > remaining then throw s!"edge budget exceeded at {p.name}"
    partials := as.flatMap fun a => partials.map ((r,a) :: ·)
  return partials

/-- Check all declared positions, including unreachable ones. Only the
    initial position and successive joint moves generate histories. -/
def compile (b : Book) (maxEdges : Nat) (repeal : List String := []) :
    Except String Machine := do
  checkInterface b
  let m ← b.build
  let opts : Options := {repeal}
  m.checkOptions opts
  checkReads m ["initial"] []
  checkReads m ["available","terminal","outcome"] ["current"]
  let names ← b.domain "Position"
  let roles ← b.domain "Role"
  let actions ← b.domain "Action"
  -- Equal percept sets must agree even if a second edition reorders its roster.
  let signals := (← b.domain "Signal").mergeSort
  let results ← b.domain "Result"
  let run := fun (position : Option String) (moves : Joint) =>
    let state := m.run fun
      | .pending ⟨"current",[p]⟩ => position == some p
      | .pending ⟨"does",[r,a]⟩ => moves.lookup r == some a
      | param => opts.base param
    fun name args => state (.cell ⟨name,args⟩)
  let opening := run none []
  let positions := names.map fun p =>
    let here := run (some p) []
    let menus := roles.map fun r => (r,actions.filter fun a => here "available" [r,a])
    Position.mk p (here "terminal" []) menus (results.filter fun q => here "outcome" [q])
  let [initial] := positions.filter fun p => opening "initial" [p.name]
    | throw "expected exactly one initial position"
  let mut edges := #[]
  for p in positions do
    for joint in ← combinations p (maxEdges - edges.size) do
      let step := run (some p.name) joint
      let [target] := positions.filter fun t => step "successor" [t.name]
        | throw s!"expected exactly one successor at {p.name} for {repr joint}"
      let seen := roles.map fun r => (r, signals.filter fun s => step "sees" [r,s])
      edges := edges.push (Edge.mk p.name joint target seen)
  return ⟨initial,positions,edges.toList⟩

end Interaction.Protocol
