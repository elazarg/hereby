import Law.Expansion
import Law.Trace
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

/-- Check uniqueness in one pass without comparing every pair of applications. -/
def freshTargets [BEq α] [Hashable α] : List α → Std.HashSet α → Bool
  | [], _ => true
  | x :: xs, seen => !seen.contains x && freshTargets xs (seen.insert x)

/-- Check the component handed to code generation, independently of how
    the graph algorithm found its members or classified the loop. -/
def checkedStratum (ds : List Definition) (recursive : Bool) : Except String Circuit :=
  let heads := ds.map Definition.head
  let applications := ds.flatMap fun d => d.rules.map Rule.origin
  let localHeads := Std.HashSet.ofList heads
  if freshTargets heads ∅ then
    if freshTargets applications ∅ then
      if ds.all (fun d => d.deps.all fun r =>
          !localHeads.contains r.cell || (recursive && !r.strict)) then
        .ok (stratum ds recursive)
      else .error "unstratified component"
    else .error "repeated application in component"
  else .error "repeated head in component"

/-- All heads of one relation. Even the empty extension has a definition
    for each legal key. -/
structure Table where
  name : String
  cells : List Definition

/-- Private intermediate questions. A clause reference asks about one
    ground head, including all witnesses for that clause alone. -/
inductive Question where
  | across (all : Bool) (sources : Option (List Atom)) (body : Expr Atom) (reports : List (Atom × Atom))
  | applies (label : String) (head : Atom)

def Question.key (n : Nat) : Atom := ⟨"",[toString n]⟩

/-- An observation of an earlier stratum. A whole-record scope binds
    unsettled inputs. An explicit list binds just those identities. -/
structure Gate where
  question : Expr Wire
  -- No source list means every relevant record parameter.
  hidden : Option (List Parameter) := some []
  all : Bool := true
  reports : List (Wire × Wire) := []

private def Question.resolve (facts : Std.HashMap Atom (Expr Parameter))
    (cells : Std.HashMap Atom Definition) (known : Atom → Option Bool)
    (q : Question) (references : Nat) (limits : Expansion.Limits) : Evaluation (Gate × Nat) := do
  match q with
  | .across all sources body reports =>
    let hidden ← sources.mapM fun inputs => do
      if inputs.isEmpty then throw (.invalid .linking "across needs at least one input")
      let mut names := []
      for a in inputs do
        if cells.contains a then throw (.invalid .linking s!"across expects an input, found {a}")
        let some e := facts[a]? | throw (.invalid .linking s!"missing {a}")
        for p in e.vars do
          if p matches .fixed .. then continue
          unless p.isFinding do throw (.invalid .linking s!"across expects a finding at {a}")
          unless names.contains p do names := p :: names
      return names
    return (⟨(body.specialize known).subst (fun k => .var (.cell k)),hidden,all,
      reports.map (Prod.map Wire.cell Wire.cell)⟩,references)
  | .applies label head =>
    let some d := cells[head]? | throw (.invalid .linking s!"expected a defined relation for {head}")
    let hits := d.rules.filter (·.origin.label == label)
    if hits.isEmpty then throw (.invalid .linking s!"no clause {label} for {head}")
    -- A single source address can stand for many witness applications.
    -- Charge the whole disjunction before constructing it for this use.
    let total := hits.foldl (fun n r => n + Expansion.applicationNodes d r) (references+1)
    (Expansion.check .linking "clause reference nodes" total limits.references).mapError
      (Failure.under s!"applies {label} to {head}")
    return ({question := .any (hits.map fun r => (d.application r).value)},total)

private def Gate.deps (g : Gate) : List Read :=
  (g.question.vars ++ g.reports.flatMap fun (a,b) => [a,b]).filterMap fun k => do
    let .cell a := k | none
    return ⟨a,true⟩

/-- Instructions emitted so far, their cost, and an index of the latest
    write to each register for the scopes that follow. -/
structure Expansion.Buffer where
  code : Array (Assignment Wire) := #[]
  used : Expansion.Replay := {}
  trace : Program.Trace code := .empty

def Expansion.Buffer.append (b : Expansion.Buffer) (more : Array (Assignment Wire)) :
    Expansion.Buffer :=
  ⟨b.code ++ more,b.used,b.trace.extend more⟩

private def Gate.emit (g : Gate) (target : Atom) (allowed : Expr Parameter)
    (limits : Expansion.Limits) (buffer : Expansion.Buffer) : Evaluation Expansion.Buffer := do
  let ⟨code,used,trace⟩ := buffer
  let direct := fun cost (trace : Program.Trace code) => do
    let body := if g.reports.all (fun (a,b) => a == b) then g.question else
      Alternatives.test g.all (Alternatives.agreement g.reports Expr.var) g.question
    let total ← Expansion.Replay.add cost 0 0 body.nodeCount limits
    return Expansion.Buffer.append ⟨code,total,trace⟩ #[⟨.cell target,body⟩]
  if g.hidden == some [] then return ← direct used trace
  -- A left-hand report is read here. Only the right-hand reports and
  -- the body must be replayed. The scheduler still checks both sides.
  let ports := g.question.vars ++ g.reports.map Prod.snd
  let (part,trace) := trace.slice ports
  let used ← used.scan part.steps.length limits
  let hidden := match g.hidden with
    | some ps => ps
    | none => Alternatives.recordParameters part allowed
  if hidden.isEmpty then return ← direct used trace
  Decision.checkSize hidden.length .scope
  let count := 2^hidden.length
  -- Substituting a wire by a wire or literal preserves tree size. Measure
  -- the guard and test with a single alternative, including report equality.
  let agreement := Alternatives.agreement g.reports Expr.var
  let guard := Expr.all [allowed.subst (fun p => .var (.param p)),agreement]
  let test := Alternatives.test g.all guard g.question
  let nodes := count * (Circuit.nodes part.steps + test.nodeCount) + 1
  let total ← used.add count (count * part.steps.length) nodes limits
  let scope := code.size
  let out := Alternatives.batch scope hidden part.steps (Decision.settings hidden) #[]
  let q := Alternatives.reduce scope g.all hidden allowed g.question g.reports
  return Expansion.Buffer.append ⟨code,total,trace⟩ (out.push ⟨.cell target,q⟩)

/-- Keep a quantifier once, at its dependency boundary. A backend
    can interpret it without generating a circuit per alternative. -/
inductive Stage where
  | writes (steps : Circuit)
  | scope (target : Atom) (gate : Gate)

structure Schedule where
  stages : List Stage
  outputs : List Atom
  grounds : List Ground
  admissible : Expr Parameter
  provisions : List String

def Stage.emit (allowed : Expr Parameter) (limits : Expansion.Limits)
    (buffer : Expansion.Buffer) : Stage → Evaluation Expansion.Buffer
  | .writes steps => return buffer.append steps.toArray
  | .scope a g => g.emit a allowed limits buffer

/-- Reference interpretation. Replay only the prefix needed by a scope.
    The resulting program is also the portable, unquantified format. -/
def Schedule.expandWith (s : Schedule) (limits : Expansion.Limits := {}) :
    Evaluation (Model × Expansion.Replay) := do
  let buffer ← s.stages.foldlM (Stage.emit s.admissible limits) {}
  return (⟨buffer.code.toList,s.outputs,s.grounds,s.admissible,s.provisions⟩,buffer.used)

def Schedule.expandChecked (s : Schedule) : Evaluation Model := s.expandWith.map Prod.fst

def Schedule.expand (s : Schedule) := Evaluation.text s.expandChecked

namespace Schedule

/-- A graph algorithm proposes only keys and recursion bits. The emitter
    recovers the actual rules from the settled tables at those keys. -/
abbrev Plan := List (List Atom × Bool)

def member (cells : Std.HashMap Atom Definition) (a : Atom) : Option Definition :=
  cells[a]?.filter fun d => d.head == a && d.rules.all (fun r => r.origin.head == a)

def gate (extra : Std.HashMap Atom Gate) : List Atom → Option (Atom × Gate)
  | [a] => extra[a]?.map (a, ·)
  | _ => none

/-- Reports read both registers. A scope may read parameters and earlier
    cells, including other questions, but never private replay registers. -/
def permitted (available : Std.HashSet Atom) (target : Atom) : Wire → Bool
  | .cell a => a != target && available.contains a
  | .param _ => true
  | _ => false

def stage (cells : Std.HashMap Atom Definition) (extra : Std.HashMap Atom Gate)
    (available : Std.HashSet Atom) (names : List Atom) (recursive : Bool) :
    Except String Stage :=
  match gate extra names with
  | some (a,g) =>
    let ports := g.question.vars ++ g.reports.flatMap fun (x,y) => [x,y]
    if !recursive && !cells.contains a && ports.all (permitted available a) then .ok (.scope a g)
    else .error "invalid scope dependency"
  | none =>
    match names.mapM (member cells) with
    | none => .error "unknown or misplaced component member"
    | some ds =>
      if ds.all (fun d => !extra.contains d.head && d.deps.all fun r => available.contains r.cell) then
        match checkedStratum ds recursive with
        | .ok code => .ok (.writes code)
        | .error msg => .error msg
      else .error "missing or late component prerequisite"

/-- Check each proposed component at emission. Every read must already
    have a producer or pass the local recursion check. Inputs count as
    producers and may themselves be request roots. -/
def emit (cells : Std.HashMap Atom Definition) (extra : Std.HashMap Atom Gate)
    (roots : List Atom) (seen : Std.HashSet Atom) (plan : Plan) (acc : List Stage) :
    Except String (List Stage) :=
  match plan with
  | [] =>
    if roots.all seen.contains then .ok acc.reverse
    else .error "missing schedule root"
  | (names,recursive) :: rest =>
    if names.isEmpty || names.any seen.contains then .error "empty or repeated component"
    else
      let next := seen.insertMany names
      match stage cells extra next names recursive with
      | .error msg => .error msg
      | .ok step => emit cells extra roots next rest (step :: acc)

def inputs (facts : List (Atom × Expr Parameter)) : Circuit :=
  facts.map fun (a,e) => Assignment.mk (Wire.cell a) (e.subst fun p => .var (.param p))

def check (cells : Std.HashMap Atom Definition) (extra : Std.HashMap Atom Gate)
    (facts : List (Atom × Expr Parameter)) (roots : List Atom) (plan : Plan) :
    Except String (List Stage) :=
  let names := facts.map Prod.fst
  if freshTargets names ∅ && names.all (fun a => !cells.contains a && !extra.contains a) then
    emit cells extra roots (.ofList names) plan [.writes (inputs facts)]
  else .error "repeated input in schedule"

end Schedule

/-- Tarjan orders prerequisites first. Traverse that order backwards to
    propagate demand through whole components. Check every edge, even in
    components outside the request, before materializing any replays. -/
private def schedule (ds : List Definition) (cells : Std.HashMap Atom Definition)
    (gates : List (Atom × Gate)) (facts : List (Atom × Expr Parameter))
    (targets : Option (Std.HashSet Atom)) (limits : Expansion.Limits) : Evaluation (List Stage) := do
  let extra := Std.HashMap.ofList gates
  let nodes := (ds.map fun d => (d.head,d.deps)) ++ gates.map fun (a,g) => (a,g.deps)
  let graph := Std.HashMap.ofList (nodes.map fun (a,rs) =>
    (a, rs.filter fun r => cells.contains r.cell || extra.contains r.cell))
  let deps := fun a => graph.getD a []
  let keys := nodes.map Prod.fst
  let components := Lean.SCC.scc keys (fun a => (deps a).map (·.cell))
  let mut needed := targets.getD ∅
  let mut plan := []
  for component in components.reverse do
    let keep := targets.isNone || component.any needed.contains
    let internal := Std.HashSet.ofList component
    let mut recursive := false
    for a in component do
      for r in deps a do
        if internal.contains r.cell then
          if r.strict then
            throw (.invalid .linking s!"cycle through negation, coverage, aggregate or question from {a} to {r.cell}")
          recursive := true
        else if keep && targets.isSome then
          needed := needed.insert r.cell
    if keep then plan := (component,recursive) :: plan
  let roots := targets.map Std.HashSet.toList |>.getD keys
  -- Charge only the ordinary strata actually emitted. The checked plan
  -- still validates the order before producing the expanded instructions.
  let mut work := Expansion.Ordinary.inputs facts
  work.check limits
  for (names,recursive) in plan do
    if let some rows := names.mapM (Schedule.member cells) then
      work := work.add rows recursive
      (work.check limits).mapError (Failure.under (names.head?.map Atom.text |>.getD "component"))
  Evaluation.validate .linking (Schedule.check cells extra facts roots plan)

private def Definition.specialize (known : Atom → Option Bool) (d : Definition) : Definition :=
  let guard := d.coverage.bind known
  let rules := d.rules.map fun r =>
    {r with body := if guard == some false then .lit false else r.body.specialize known}
  {d with rules, coverage := if guard == some true then none else d.coverage}

private def validateTables (facts : List (Atom × Expr Parameter)) (tables : List Table)
    (questions : Array Question) (targets : Option (List Atom)) (dependencies : List Atom) :
    Except String (List Definition × List Atom × List Ground) := do
  let ds := tables.flatMap Table.cells
  let mut available : Std.HashSet Atom := ∅
  let keys := (List.range questions.size).map Question.key
  for a in facts.map Prod.fst ++ ds.map Definition.head ++ keys do
    if available.contains a then throw s!"more than one definition of {a}"
    available := available.insert a
  for q in questions do
    if let .across _ _ body reports := q then
      for a in reports.flatMap (fun (x,y) => [x,y]) do
        unless available.contains a do throw s!"missing {a} in matching reports"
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
  let heads := Std.HashSet.ofList (ds.map Definition.head)
  for a in targets.getD [] do
    unless heads.contains a do throw s!"unknown result {a}"
  -- A quantity may read an input or private question directly. These
  -- are demanded registers, never additional public definitions.
  for a in dependencies do
    unless available.contains a do throw s!"missing {a}"
  return (ds,keys,grounds)

/-- Distinct input declarations and exhaustive output tables allow a check
    of every reference before any scenario is chosen. A request narrows
    the exported heads and applications only after validating the book. -/
def scheduleTablesChecked (facts : List (Atom × Expr Parameter)) (tables : List Table)
    (questions : Array Question := #[]) (admissible : Expr Parameter := .lit true)
    (targets : Option (List Atom) := none) (dependencies : List Atom := [])
    (limits : Expansion.Limits := {}) : Evaluation Schedule := do
  let (ds,keys,grounds) ← Evaluation.validate .linking
    (validateTables facts tables questions targets dependencies)
  let fixed := Std.HashMap.ofList (facts.filterMap fun (a,e) => do
    let .lit b := e | none
    return (a,b))
  let known := fun a => fixed[a]?
  let settled := ds.map (Definition.specialize known)
  let cells := Std.HashMap.ofList (settled.map fun d => (d.head,d))
  let inputs := Std.HashMap.ofList facts
  -- With no varying input or possible provider, record replacement is
  -- the identity. Detect this once instead of slicing the entire prefix
  -- at every ground question. Provision switches survive replacement.
  let fixedRecord := fixed.size == facts.length && settled.all (·.coverage.isNone) &&
    admissible.vars.isEmpty
  let mut references := 0
  let mut gates := #[]
  for a in keys, q in questions do
    let (g,n) ← q.resolve inputs cells known references limits
    references := n
    gates := gates.push (a,if fixedRecord then {g with hidden := some []} else g)
  let selected := targets.map Std.HashSet.ofList
  let roots := selected.map fun keep => keep.insertMany dependencies
  let stages ← schedule settled cells gates.toList facts roots limits
  let outputs := ds.map Definition.head
  if let some keep := selected then
    return {
      stages, admissible
      outputs := outputs.filter keep.contains
      grounds := grounds.filter (fun g => keep.contains g.head)
      provisions := (grounds.map Ground.label).eraseDups}
  return ⟨stages,outputs,grounds,admissible,[]⟩

def scheduleTables (facts : List (Atom × Expr Parameter)) (tables : List Table)
    (questions : Array Question := #[]) (admissible : Expr Parameter := .lit true)
    (targets : Option (List Atom) := none) (dependencies : List Atom := []) :=
  Evaluation.text (scheduleTablesChecked facts tables questions admissible targets dependencies)

def link (facts : List (Atom × Expr Parameter)) (tables : List Table)
    (questions : Array Question := #[]) (admissible : Expr Parameter := .lit true)
    (targets : Option (List Atom) := none) : Except String Model := do
  (← scheduleTables facts tables questions admissible targets).expand

end Law
