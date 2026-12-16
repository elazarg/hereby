import Law.Book.Source
import Law.Anchors
import Law.Coverage

/-! Compile evidence, register stages and summaries into a checked execution plan. -/
namespace Law.Book
open Law.Rel Law.Draft

def checkKeys (keys : List Columns.Key) (r : Record) : Except String Unit := do
  if keys.isEmpty then return
  let positive := r.fixed.filterMap fun (a,yes) => if yes then some a else none
  for k in keys do k.check positive

private def columns (s : Source) (p : Program) (r : Record) : Except String Unit := do
  for f in s.facts do
    if let some role := f.single then
      let q : Columns.Single := ⟨role,f.sig.name,f.sig.args.erase role⟩
      q.check p r

private def chooseReadings (s : Source) (allowed : Names) (generated : List Fields.Reading) :
    Except String (List Fields.Reading) := do
  if s.readings.isEmpty then do
    if !allowed.isEmpty && s.evidence.fields.isEmpty then throw "list a reading or supply fields"
    pure generated
  else do
    unless s.evidence.fields.isEmpty do throw "choose either fields or named readings"
    unless unique (s.readings.map Across.Reading.name) do throw "duplicate reading"
    pure (s.readings.map fun r => Fields.Reading.mk [(r.name,[])] r.facts)

/-- Explicit rows, a field product, or one fixed record. No implicit
    cross-product between two representations of uncertainty. -/
def accounts (s : Source) (p : Program) (keys : List Columns.Key := []) : Except String (Record × List Fields.Reading) := do
  let (base,generated) ← Fields.compile p s.evidence
  let allowed := (s.facts.filter Fact.varies).map (·.sig.name)
  let rows ← chooseReadings s allowed generated
  rows.zipIdx.forM fun (row,i) => do
    unless row.facts.all (fun (a,_) => allowed.contains a.name) do
      throw s!"Reading {i+1} changes a fixed finding"
    let r := {base with fixed := base.fixed ++ row.facts}
    match r.check p *> columns s p r *> checkKeys keys r with
    | .error e => throw s!"Reading {i+1} — {e}"
    | .ok _ => pure ()
  return (base,rows)

structure Window where
  spec : Law.Register.Spec
  key : Atom
  program : Program
  plan : Layers.Checked .sorts
  coverage : Coverage.Policy
  carried : List Atom

structure Final where
  links : List Across.Link
  program : Program
  plan : Layers.Checked .sorts
  coverage : Coverage.Policy

/-- Construct one import per distinct scope and relation. The names are
    internal and chosen fresh, even if the source deliberately imitates them. -/
def summaries (s : Source) (ds : Block) (outputs : List Atom) (reserved : Names)
    (policy : Coverage.Policy := []) :
    Except String Final := do
  let mut requested : List (String × Across.Scope) := []
  for d in ds do
    for clause in d.clauses do
      for t in clause.tests do
        let .test _ call := t | continue
        let some scope := call.scope | continue
        requested := requested ++ [(call.relation,scope)]
  -- A query about absence needs coverage even when no author mentions
  -- the guard in the final block. Append implicit links after explicit ones.
  -- Guards are unconditional by Coverage.check, so one pass suffices.
  let guards := policy.filterMap fun req => do
    guard (requested.any (·.1 == req.subject.name))
    return ((← req.guard).name, Across.Scope.every)
  let mut links : List Across.Link := []
  let mut imported : List Atom := []
  let mut used := reserved
  for (name,scope) in (requested ++ guards).eraseDups do
    if scope == .majority && s.readings.isEmpty then throw "majority requires an explicit list of readings"
    let some a := outputs.find? (·.name == name)
      | throw ("expected a per-reading result for " ++ quote name)
    let choices := (List.range (used.length+1)).map fun i => s!"summary {i+1}"
    let some key := choices.find? (!used.contains ·) | throw "cannot allocate a summary"
    links := links ++ [⟨a.name,scope,key⟩]
    imported := imported ++ [{a with name := key}]
    used := key :: used
  let fixed := s.fixed
  let views := s.views.filter fun v => fixed.any (·.name == v.relation)
  let q ← lower s.roles (fixed ++ imported) ds views links
  let scopedCoverage := Coverage.summaries policy links
  return ⟨links,q,← Layers.check .sorts q,← Coverage.check q scopedCoverage links ds⟩

/-- Run only after local providers, before any clause consuming computed tuples. -/
structure Calculation where
  reads : Names
  outputs : List Atom
  evaluate : Record → Lookup → List Hit → Except String (List Hit)

structure Boundary where
  prior : Layers.Checked .sorts
  available : Names
  calculation : Calculation

/-- Registered evaluators speak the original interface vocabulary. Supply
    only this instance's inputs and translate its results back before validation. -/
private def scopedEvaluator (i : Interface) (dep : Dependency) (run : Library.Evaluator) :
    Library.Evaluator := fun record ask => do
  let some n := dep.qualifier | return ← run record ask
  let key := qualifyKey (some n)
  let inputs := i.exports.map fun f => (key f.sig.name,f.sig.name)
  let localRecord : Record := {
    frame := record.frame
    closed := record.closed.filterMap (fun k => inputs.lookup k)
    fixed := record.fixed.filterMap fun (a,v) => do
      return ({a with name := ← inputs.lookup a.name},v) }
  let localAsk : Lookup := fun a => do
    unless inputs.any (·.2 == a.name) do throw ("undeclared calculation input " ++ a.name)
    ask {a with name := key a.name}
  let hits ← run localRecord localAsk
  return hits.map fun h =>
    {h with label := qualify (some n) h.label, conclusion := {h.conclusion with name := key h.conclusion.name}}

/-- Insert a producer at the first boundary where all its inputs are
    available. Ordinary definitions retain their order. A forward read of
    a calculation is legal only once its dependencies have been evaluated. -/
def schedule (s : Source) (p : Program) (first : Layers.Checked .sorts)
    (policy : Coverage.Policy) : Except String (List Boundary × Layers.Checked .sorts) := do
  if s.computed.isEmpty then return ([],first)
  let mut pending : List Calculation := []
  for dep in s.dependencies.filter (!·.computed.isEmpty) do
    let some (contract,evaluate) := Library.calculations.find? (·.1.key == dep.request.relation)
      | throw "unknown calculation"
    for sig in dep.provided do Coverage.requireTotal policy sig.name "calculation input"
    pending := pending ++ [⟨(dep.provided ++ dep.findings.map Fact.sig).map Atom.name,dep.computed,
      fun r ask _ => scopedEvaluator contract dep evaluate r ask⟩]
  for c in s.calculations do
    c.validate p (p.outputs ++ s.computed) policy
    pending := pending ++ [⟨c.dependencies policy,c.outputs,c.run p policy⟩]
  let mut known := s.inputs.map Atom.name
  let mut plan := #[]
  let mut start := 0
  for i in [:p.outputs.length+1] do
    for _ in [:pending.length] do
      let (ready,later) := pending.partition fun producer => producer.reads.all known.contains
      if ready.isEmpty then break
      for producer in ready do
        let prior := (first.stages.drop start).take (i-start)
        let names := ((p.outputs.drop start).take (i-start)).map Atom.name
        plan := plan.push (Boundary.mk ⟨prior⟩ names producer)
        known := known ++ producer.outputs.map Atom.name
        start := i
      pending := later
    if let some out := p.outputs[i]? then
      for r in p.rules.filter (·.result.name == out.name) do
        for g in r.tests do
          if let some (_,a) := g.read? then
            unless a.name == out.name || known.contains a.name do
              throw ("unknown or unavailable calculation " ++ a.name ++ " under " ++ r.label)
      known := out.name :: known
  unless pending.isEmpty do throw "cyclic or unavailable calculation dependency"
  return (plan.toList,⟨first.stages.drop start⟩)

structure Plan where
  program : Program
  first : Layers.Checked .sorts
  boundaries : List Boundary
  middle : Option Window
  last : Option Final
  base : Record
  rows : List Fields.Reading
  coverage : Coverage.Policy
  inputKeys : List Columns.Key
  resultKeys : List Columns.Key

/-- Direct reads of each per-reading result, in evaluation order. Only
    induction can introduce a self-edge. Execution checks and the reader
    use this same graph, including implicit reads of coverage evidence. -/
private def dependencyGraph (program : Program) (boundaries : List Boundary) : List (String × Names) := Id.run do
  let rules := fun name =>
    let clauses := program.rules.filter (·.result.name == name)
    let inputs := clauses.flatMap fun r => r.tests.filterMap fun g => g.read?.map (·.2.name)
    (name,inputs.eraseDups)
  let mut graph := []
  let mut used := 0
  for b in boundaries do
    let producer := b.calculation
    graph := graph ++ b.available.map rules ++ producer.outputs.map fun a => (a.name,producer.reads.eraseDups)
    used := used + b.available.length
  return graph ++ (program.outputs.drop used).map fun a => rules a.name

def Plan.dependencies (p : Plan) := dependencyGraph p.program p.boundaries

/-- Include consumers of any affected result. Coverage edges can point
    back across the ordinary evaluation order. -/
def dependentResults (graph : List (String × Names)) (seeds : Names) : Names := Id.run do
  let mut reached := seeds
  for _ in [:graph.length] do
    let count := reached.length
    for (name,reads) in graph do
      if reads.any reached.contains then reached := reached.insert name
    if reached.length == count then break
  return reached

/-- An event table exports exactly the trigger roles and its time.
    Bindings from a different rule are never used to reconstruct the key. -/
def window (s : Source) (p : Program) (base : Record) (reg : Register)
    (graph : List (String × Names)) (policy : Coverage.Policy) : Except String Window := do
  let w := reg.spec.window
  if Action.reserved w.effect.name then throw "reserved action name in register effect"
  let some key := p.inputs.find? (·.name == w.anchor) | throw "unknown register trigger"
  unless base.closed.contains w.anchor && unique key.args && key.args.contains w.first &&
      key.args.contains w.last && w.first != w.last do throw "need complete triggers with two bounds"
  if p.views.any (·.relation == w.anchor) then throw "cannot filter register triggers"
  unless unique w.effect.args && w.effect.args.all key.args.contains &&
      (reg.spec.mode != .separate || w.effect.args == key.args) do throw "invalid register key"
  let some event := p.outputs.find? (·.name == w.event) | throw "unknown event"
  unless event.args == key.args ++ [w.clock] && unique event.args do throw "wrong event key"
  for rule in p.rules.filter (·.result.name == w.event) do
    unless rule.tests.contains (.ask true key) do throw "an event must match its trigger"
  -- The event table describes raw candidates, possibly beyond the cutoff.
  -- Keep it and its consumers local. Other results retain their original
  -- coverage keys when the settled register extends the environment.
  let dependencies := graph ++ policy.filterMap fun req => do
    return (req.subject.name,[(← req.guard).name])
  let hidden := dependentResults dependencies [w.event]
  let carried := (p.outputs ++ s.computed).filter (!hidden.contains ·.name)
  let initial := policy.filter (!hidden.contains ·.subject.name)
  let q ← lower s.roles (s.inputs ++ carried ++ [w.effect]) reg.after p.views
  let coverage ← Coverage.check q initial (defs := reg.after) (earlier := carried)
  return ⟨w,key,q,← Layers.check .sorts q,coverage,carried⟩

private def signatures (s : Source) : Except String (Block × List Atom) := do
  let (linked,pending) := s.link
  for dep in pending do
    for sig in dep.provided do
      unless linked.any (·.head == sig) do
        throw ("missing, incompatible or cyclic provider for " ++ sig.text ++
          " in " ++ dep.request.relation)
  let blocks := s.definitions ++ s.register.toList.flatMap Register.after ++ s.final.toList.flatten
  let sigs := s.inputs ++ s.computed ++ blocks.map Definition.head ++ s.register.toList.map (·.spec.window.effect)
  unless unique (sigs.map Atom.name) && sigs.all (fun a => unique a.args) do
    throw "need distinct relation names and distinct roles within each signature"
  let labels := (blocks.flatMap Definition.clauses).map Clause.label ++ s.fund.toList.map Balance.Schedule.label
  unless unique labels do throw "duplicate clause name"
  for dep in s.dependencies do
    if (!dep.definitions.isEmpty || !dep.computed.isEmpty) && dep.findings.any (fun f => s.views.any (·.relation == f.sig.name)) then
      throw "cannot filter evidence used by imported rules"
  if s.views.any (fun v => s.computed.any (·.name == v.relation)) then
    throw "cannot filter computed tuples"
  return (linked,sigs)

private def laterStages (s : Source) (sigs : List Atom) (p : Program) (base : Record)
    (boundaries : List Boundary) (coverage : Coverage.Policy) :
    Except String (Option Window × Option Final) := do
  let middle ← s.register.mapM fun reg => window s p base reg (dependencyGraph p boundaries) coverage
  if let some w := middle then
    Coverage.requireTotal coverage w.spec.event "register absence"
  -- Empty groups yield counts too. A computed number supplies its value
  -- but cannot establish existence of the group that was enumerated.
  let calculated := s.calculations.flatMap fun c => c.outputs.map fun a =>
    (a.name,[a.args.filter (!c.groups.contains ·)])
  let anchors := fun (inputs : List Atom) =>
    calculated ++ Layers.inputs (inputs.filter fun a => (calculated.lookup a.name).isNone)
  let firstOrigins ← Layers.anchors base.frame p (anchors p.inputs)
  -- Carried outputs keep their original witness guarantees.
  let (results,origins,resultCoverage) ← match middle with
    | none => pure (p.outputs ++ s.computed,firstOrigins,coverage)
    | some w => do
      let clocks := (firstOrigins.lookup w.spec.event).getD [[]]
      unless clocks.all (·.contains w.spec.clock) || p.singleton base.frame w.spec.clock do
        throw ("register witness " ++ quote w.spec.clock ++ " needs a singleton domain or positive evidence")
      let q := w.program
      let prior := Layers.inputs [w.spec.effect] ++ firstOrigins
      pure (q.outputs ++ w.carried,← Layers.anchors base.frame q prior,w.coverage)
  let last ← s.final.mapM (fun ds => summaries s ds results (sigs.map Atom.name) resultCoverage)
  if let some step := last then
    for fund in s.fund.toList do
      for item in fund.items do Coverage.requireTotal step.coverage item.onResult.name "deduction"
    let imported := step.links.map fun l => (l.name,(origins.lookup l.relation).getD [[]])
    discard <| Layers.anchors base.frame step.program (Layers.inputs s.fixed ++ imported)
  if let some fund := s.fund then
    let some step := last | throw "a single fund requires final results across readings"
    fund.validate step.program base.frame
  -- Every domain used in arithmetic is a column of natural quantities.
  -- Validate it once, including unused entries and stages behind a register.
  let programs := [p] ++ middle.toList.map Window.program ++ last.toList.map Final.program
  let mut units := []
  for c in s.calculations do
    if let .number .. := c.formula then
      let some k := c.head.args.getLast? | throw "missing result column"
      units := (← p.domain k) :: units
  for program in programs do
    for test in program.rules.flatMap Rule.tests do
      if let some c := test.quantities? then units := (← program.quantityDomain c) :: units
  for unit in units.eraseDups do
    let some values := base.frame.domains.lookup unit | throw ("missing domain " ++ unit)
    for x in values do
      if (quantity x).toOption.isNone then throw s!"expected a natural quantity in {unit}: {x}"
  return (middle,last)

def compile (s : Source) : Except String Plan := do
  let (linked,sigs) ← signatures s
  let p ← lower s.roles (s.inputs ++ s.computed) s.definitions s.views
  let first ← Layers.check .sorts p (allowSteps := true)
  let coverage ← Coverage.check p ((← Coverage.declarations s.dependencies) ++ s.calculationCoverage) (defs := linked)
  let (boundaries,first) ← schedule s p first coverage
  -- Computed relations are never writable evidence, even through generated fields.
  let specs := (s.dependencies.flatMap Dependency.keys ++ s.localKeys).eraseDups
  let keys ← specs.mapM (Columns.Key.resolve (p.inputs ++ p.outputs))
  let (inputKeys,resultKeys) := keys.partition fun k => s.inputs.any (·.name == k.spec.name)
  let (base,rows) ← accounts s {p with inputs := s.inputs} inputKeys
  let (middle,last) ← laterStages s sigs p base boundaries coverage
  return ⟨p,first,boundaries,middle,last,base,rows,coverage,inputKeys,resultKeys⟩

end Law.Book
