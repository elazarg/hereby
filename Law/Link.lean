import Law.Model
import Lean.Util.SCC

/-!
The linker checks a closed collection of grounded tables. No missing cell
silently becomes false. Components are scheduled by dependency, independent
of paragraph order. Negative and counting edges require a settled cell.
-/
namespace Law

/-- A strict edge cannot be internal to a recursive component. -/
structure Read where
  cell : Atom
  strict : Bool
  deriving DecidableEq, Hashable

def Test.strictBelow (op : Test) (strict : Bool) : Bool :=
  match op with | .any | .all => strict | _ => true

def reads (strict : Bool) : Expr Atom → List Read
  | .lit _ => []
  | .var a => [⟨a,strict⟩]
  | .neg q => reads true q
  | .group op _ q =>
    (List.ofFn fun i => reads (op.strictBelow strict) (q i)).flatten

def Definition.deps (d : Definition) : List Read :=
  d.coverage.toList.map (fun a => ⟨a,true⟩) ++
    d.rules.flatMap fun r => reads false r.body

/-- All heads of one relation. Even the empty extension has a definition
    for each legal key. -/
structure Table where
  name : String
  cells : List Definition

/-- Edges point to prerequisites. Tarjan's algorithm emits a component
    after all its external dependencies. Input cells are already settled. -/
private def schedule (ds : List Definition) : Except String Circuit := do
  let cells := Std.HashMap.ofList (ds.map fun d => (d.head,d))
  let graph := Std.HashMap.ofList (ds.map fun d =>
    (d.head, d.deps.filter fun r => cells.contains r.cell))
  let deps := fun a => graph.getD a []
  let components := Lean.SCC.scc (ds.map Definition.head) (fun a => (deps a).map (·.cell))
  let mut code := #[]
  for component in components do
    let internal := Std.HashSet.ofList component
    let mut recursive := false
    for a in component do
      for r in deps a do
        unless internal.contains r.cell do continue
        if r.strict then
          throw s!"cycle through negation, coverage or aggregate from {a} to {r.cell}"
        recursive := true
    let members ← component.mapM fun a => do
      let some d := cells[a]? | throw s!"unknown component member {a}"
      return d
    code := code ++ (stratum members recursive).toArray
  return code.toList

private def Definition.specialize (known : Atom → Option Bool) (d : Definition) : Definition :=
  let guard := d.coverage.bind known
  let rules := d.rules.map fun r =>
    {r with body := if guard == some false then .lit false else r.body.specialize known}
  {d with rules, coverage := if guard == some true then none else d.coverage}

/-- Distinct input declarations and exhaustive output tables allow a check
    of every reference before any scenario is chosen. -/
def link (facts : List (Atom × Expr Parameter)) (tables : List Table) :
    Except String Model := do
  let ds := tables.flatMap Table.cells
  let mut available : Std.HashSet Atom := ∅
  for a in facts.map Prod.fst ++ ds.map Definition.head do
    if available.contains a then throw s!"more than one definition of {a}"
    available := available.insert a
  let names := tables.map Table.name
  unless names.Nodup do throw "repeated output table"
  for (a,_) in facts do
    if names.contains a.name then throw s!"cannot supply derived input {a}"
  for t in tables do
    for d in t.cells do
      unless d.head.name == t.name do throw s!"misplaced head {d.head}"
      for k in d.coverage do
        unless available.contains k do throw s!"missing coverage key {k}"
      for r in d.rules do
        unless r.origin.head == d.head do throw s!"misplaced clause {r.origin.label}"
        for a in r.body.vars do
          unless available.contains a do throw s!"under {r.origin.label}, missing {a}"
  let grounds := ds.flatMap fun d => d.rules.map Rule.origin
  unless (Std.HashSet.ofList grounds).size == grounds.length do throw "duplicate ground application"
  let initial := facts.map fun (a,e) =>
    Assignment.mk (Wire.cell a) (e.subst fun p => .var (.param p))
  let fixed := Std.HashMap.ofList (facts.filterMap fun (a,e) => do
    let .lit b := e | none
    return (a,b))
  let program ← schedule (ds.map (Definition.specialize (fun a => fixed[a]?)))
  return {circuit := initial ++ program, outputs := ds.map Definition.head, grounds}

end Law
