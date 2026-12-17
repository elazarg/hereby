import Law.Alternatives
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

/-- Private intermediate questions. A clause reference asks about one
    ground head, including all witnesses for that clause alone. -/
inductive Question where
  | across (all : Bool) (sources : List Atom) (body : Expr Atom)
  | applies (label : String) (head : Atom)

def Question.key (n : Nat) : Atom := ⟨"",[toString n]⟩

private structure Gate where
  question : Expr Wire
  hidden : List Parameter := []
  all : Bool := true

private def Question.resolve (facts : Std.HashMap Atom (Expr Parameter))
    (cells : Std.HashMap Atom Definition) (known : Atom → Option Bool)
    (q : Question) : Except String Gate := do
  match q with
  | .across all sources body =>
    if sources.isEmpty then throw "across needs at least one input"
    let mut hidden := []
    for a in sources do
      if cells.contains a then throw s!"across expects an input, found {a}"
      let some e := facts[a]? | throw s!"missing {a}"
      for p in e.vars do
        unless p.isFinding do throw s!"across expects a finding at {a}"
        unless hidden.contains p do hidden := p :: hidden
    if hidden.length > 16 then throw s!"across needs {hidden.length} findings, enumeration limit is 16"
    return ⟨(body.specialize known).subst (fun k => .var (.cell k)),hidden,all⟩
  | .applies label head =>
    let some d := cells[head]? | throw s!"expected a defined relation for {head}"
    let hits := d.rules.filter (·.origin.label == label)
    if hits.isEmpty then throw s!"no clause {label} for {head}"
    return {question := .any (hits.map fun r => (d.application r).value)}

private def Gate.deps (g : Gate) : List Read :=
  g.question.vars.filterMap fun k => do
    let .cell a := k | none
    return ⟨a,true⟩

/-- Work backwards from the requested ports. Keep writes by occurrence,
    since the same cell may be updated in each round of a fixed point. -/
private def prerequisites (code : Array (Assignment Wire)) (q : Expr Wire) : Circuit := Id.run do
  let mut live := Std.HashSet.ofList q.vars
  let mut steps := []
  for h : i in [:code.size] do
    let s := code[code.size - i - 1]'(by have : i < code.size := h.upper; omega)
    unless live.contains s.target do continue
    steps := s :: steps
    live := live.erase s.target
    for k in s.value.vars do live := live.insert k
  return steps

private def Gate.emit (g : Gate) (target : Atom) (allowed : Expr Parameter)
    (code : Array (Assignment Wire)) : Array (Assignment Wire) := Id.run do
  if g.hidden.isEmpty then return code.push ⟨.cell target,g.question⟩
  let steps := prerequisites code g.question
  let scope := code.size
  let mut out := code
  for on in Decision.settings g.hidden do
    out := out ++ (Alternatives.replay scope g.hidden on steps).toArray
  let q := Alternatives.reduce scope g.all g.hidden allowed g.question
  return out.push ⟨.cell target,q⟩

/-- Edges point to prerequisites. Tarjan's algorithm emits a component
    after all its external dependencies. Input cells are already settled. -/
private def schedule (ds : List Definition) (cells : Std.HashMap Atom Definition)
    (gates : List (Atom × Gate)) (initial : Circuit) (allowed : Expr Parameter) : Except String Circuit := do
  let extra := Std.HashMap.ofList gates
  let nodes := (ds.map fun d => (d.head,d.deps)) ++ gates.map fun (a,g) => (a,g.deps)
  let graph := Std.HashMap.ofList (nodes.map fun (a,rs) =>
    (a, rs.filter fun r => cells.contains r.cell || extra.contains r.cell))
  let deps := fun a => graph.getD a []
  let components := Lean.SCC.scc (nodes.map Prod.fst) (fun a => (deps a).map (·.cell))
  let mut code := initial.toArray
  for component in components do
    let internal := Std.HashSet.ofList component
    let mut recursive := false
    for a in component do
      for r in deps a do
        unless internal.contains r.cell do continue
        if r.strict then
          throw s!"cycle through negation, coverage, aggregate or question from {a} to {r.cell}"
        recursive := true
    if let [a] := component then
      if let some g := extra[a]? then
        code := g.emit a allowed code
        continue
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
def link (facts : List (Atom × Expr Parameter)) (tables : List Table)
    (questions : Array Question := #[]) (admissible : Expr Parameter := .lit true) :
    Except String Model := do
  let ds := tables.flatMap Table.cells
  let mut available : Std.HashSet Atom := ∅
  let keys := (List.range questions.size).map Question.key
  for a in facts.map Prod.fst ++ ds.map Definition.head ++ keys do
    if available.contains a then throw s!"more than one definition of {a}"
    available := available.insert a
  for q in questions do
    if let .across _ _ body := q then
      for a in body.vars do
        unless available.contains a do throw s!"missing {a} inside across"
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
  let known := fun a => fixed[a]?
  let settled := ds.map (Definition.specialize known)
  let cells := Std.HashMap.ofList (settled.map fun d => (d.head,d))
  let inputs := Std.HashMap.ofList facts
  let gates ← (keys.zip questions.toList).mapM fun (a,q) => do
    return (a,← q.resolve inputs cells known)
  let circuit ← schedule settled cells gates initial admissible
  return {circuit, outputs := ds.map Definition.head, grounds, admissible}

end Law
