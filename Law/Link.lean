import Law.Model

/-!
The linker checks a closed collection of grounded tables. No missing cell
silently becomes false. Components are scheduled by dependency, independent
of paragraph order. Negative and counting edges require a finished table.
-/
namespace Law

/-- A strict edge needs the entire extension of the relation. -/
structure Read where
  name : String
  strict : Bool
  deriving DecidableEq, Hashable

private def reads (strict : Bool) : Expr Atom → List Read
  | .lit _ => []
  | .var a => [⟨a.name,strict⟩]
  | .neg q => reads true q
  | .group op _ q =>
    let later := match op with | .any | .all => strict | _ => true
    (List.ofFn fun i => reads later (q i)).flatten

private def Definition.deps (d : Definition) : List Read :=
  d.coverage.toList.map (fun a => ⟨a.name,true⟩) ++
    d.rules.flatMap fun r => reads false r.body

/-- All heads of one relation. Even the empty extension has a definition
    for each legal key. -/
structure Table where
  name : String
  cells : List Definition

private def closure (graph : List (String × List Read)) (seed : String) := Id.run do
  let mut seen := [seed]
  for _ in [:graph.length] do
    let old := seen
    for n in old do
      for r in (graph.lookup n).getD [] do
        seen := seen.insert r.name
    if seen.length == old.length then break
  return seen

/-- Select a component whose dependencies are all internal or complete. -/
private def schedule (tables : List Table) : Except String Circuit := do
  let graph := tables.map fun t =>
    (t.name, (Std.HashSet.ofList (t.cells.flatMap Definition.deps)).toList)
  let reach := graph.map fun (n,_) => (n, closure graph n)
  let reaches := fun n m => ((reach.lookup n).getD []).contains m
  let mut remaining := tables
  let mut code := #[]
  for _ in [:tables.length] do
    if remaining.isEmpty then break
    let some root := remaining.find? fun t =>
      remaining.all fun u => !reaches t.name u.name || reaches u.name t.name
      | throw "cannot schedule definitions"
    let (next,later) := remaining.partition fun t => reaches root.name t.name
    let names := next.map Table.name
    let mut recursive := false
    for n in names do
      for r in (graph.lookup n).getD [] do
        unless names.contains r.name do continue
        if r.strict then throw s!"cycle through negation, coverage or aggregate from {n} to {r.name}"
        recursive := true
    code := code ++ (stratum (next.flatMap Table.cells) recursive).toArray
    remaining := later
  return code.toList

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
  -- A fixed positive certificate rules out the provider branch in every
  -- scenario. Drop it only after checking every key and clause above.
  let certified := Std.HashSet.ofList (facts.filterMap fun (a,e) =>
    if e matches .lit true then some a else none)
  let specialize := fun (d : Definition) =>
    {d with coverage := d.coverage.filter (!certified.contains ·)}
  let tables := tables.map fun t => {t with cells := t.cells.map specialize}
  return ⟨initial ++ (← schedule tables), ds.map Definition.head, grounds⟩

end Law
