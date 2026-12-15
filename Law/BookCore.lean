import Law.Library
import Law.Anchors
import Law.Coverage

/-! One document. Rules, then evidence. Generated alternatives and explicitly
    listed accounts share the rule notation but retain different counting rights. -/
namespace Law.Book
open Law.Rel Law.Draft

structure Register where
  spec : Handoff.Interface
  after : Block
  deriving Repr, DecidableEq

structure Source where
  roles : Env
  dependencies : List Dependency
  localFacts : List Fact
  views : List Selection
  per : Block
  register : Option Register
  final : Option Block
  fund : Option Balance.Schedule
  evidence : Fields.File
  readings : List Across.Reading
  deriving Repr, DecidableEq

def Source.facts (d : Source) := d.dependencies.flatMap Dependency.findings ++ d.localFacts

/-- Local order is significant. At each boundary exhaust the imports whose
    exact input signatures have become available, including transitive clients.
    Each successful pass removes at least one import. -/
def Source.link (d : Source) : Block × List Dependency := Id.run do
  let mut ready := []
  let mut pending := d.dependencies
  let mut out := []
  for next in [none] ++ (d.per.flatMap Definition.expand).map some do
    if let some defn := next then
      ready := defn.head :: ready
      out := out ++ [defn]
    for _ in [:pending.length] do
      let (now,later) := pending.partition fun dep => dep.provided.all ready.contains
      if now.isEmpty then break
      let added := (now.flatMap Dependency.definitions).flatMap Definition.expand
      ready := added.map Definition.head ++ ready
      out := out ++ added
      pending := later
  return (out,pending)

def Source.definitions (d : Source) : Block := d.link.1

/-- Keep action names internal to the relational interpreter. The evidence
    writer uses the same grammar as the rule author, with values in the slots. -/
private def actionRows (print : Bool) (inputs : List Atom) (text : String) : String := Id.run do
  let mut out := #[]
  for line in text.splitOn "\n" do
    let mut result := line
    if line.startsWith "Field " then
      if let [lhs,rhs] := split line " in " then
        let parts := split rhs " fixing "
        let key := parts.headD ""
        let tail := (rhs.dropPrefix key).toString
        if print then
          if let some sig := inputs.find? (fun a => quote a.name == key) then
            if let some act := Action.ofAtom? sig then result := lhs ++ " in " ++ act.text ++ tail
        else if let some act := Action.parse? key then
          result := lhs ++ " in " ++ quote act.atom.name ++ tail
    for pre in ["Yes ","No ","Complete "] do
      if line.startsWith pre then
        let rest := (line.dropPrefix pre).toString
        if print then
          if pre == "Complete " then
            if let some a := inputs.find? (fun a => quote a.name == rest) then
              if let some act := Action.ofAtom? a then result := pre ++ act.text
          else if let some a := atom? rest then result := pre ++ signatureText a
        else if let some act := Action.parse? rest then
          result := pre ++ (if pre == "Complete " then quote act.atom.name else act.atom.text)
    out := out.push result
  return String.intercalate "\n" out.toList

def Source.text (d : Source) := String.intercalate "\n\n" <|
  [String.intercalate "\n" ("Roles" :: d.roles.map (fun (r,t) => "  " ++ quote r ++ " from " ++ quote t)),
   String.intercalate "\n" (["Findings"] ++
     d.dependencies.map Dependency.text ++
     d.localFacts.map Fact.text ++ d.views.map Selection.text),
   "In each reading\n" ++ render d.per] ++
  d.register.toList.flatMap (fun r => ["Register\n" ++ r.spec.text,"After the register\n" ++ render r.after]) ++
  d.final.toList.map (fun ds => "Across readings\n" ++ render ds) ++
  d.fund.toList.map Balance.Schedule.text ++ (["Evidence\n" ++ d.evidence.text] ++
  d.readings.map Across.Reading.text).map (actionRows true (d.facts.map Fact.sig))

private def strip (label s : String) : Except String String := do
  unless s.startsWith (label ++ "\n") do throw ("expected " ++ label)
  return (s.dropPrefix (label ++ "\n")).toString

private def parseSection (label s : String) : Except String Block := do
  parseBlock ((← strip label s).splitOn "\n")

/-- Both the article reader and the core reader resolve the same imports. -/
def declarationsWith (catalog : List Interface) (r f : String) : Except String (Env × List Dependency × Names) := do
  let roles ← ((← strip "Roles" r).splitOn "\n").mapM fun line => do
    let ["  ",x," from ",t,""] := line.splitOn "\"" | throw ("bad role " ++ line)
    unless validName x && validName t do throw "invalid role or domain"
    return (x,t)
  let lines := (← strip "Findings" f).splitOn "\n"
  let requests := lines.takeWhile (·.startsWith "  import ")
  -- Check the complete contract before role substitution and provider binding.
  let deps ← requests.mapM fun line => dependency catalog roles line fun i => do
    if let some (contract,_) := Library.calculations.find? (·.1.key == i.key) then
      unless i == contract do throw ("calculation contract mismatch for " ++ i.key)
  let forms := (deps.flatMap Dependency.forms).eraseDups
  unless (forms.map fun f => (f.language,f.sentence)).eraseDups.length == forms.length do throw "ambiguous imported action forms"
  return (roles,deps,lines.drop requests.length)

def decodeWith (catalog : List Interface) (s : String) : Except String Source := do
  let r :: f :: p :: more := s.splitOn "\n\n" | throw "need Roles, Findings and In each reading"
  let (roles,deps,lines) ← declarationsWith catalog r f
  let fs ← (lines.takeWhile fun l => !l.startsWith "In ").mapM fact
  unless unique ((deps.flatMap Dependency.findings ++ fs).map (·.sig.name)) do
    throw "duplicate finding in imports or local declarations"
  let views ← (lines.drop fs.length).mapM (fun l => needSome "invalid earliest view" (selection? l))
  let per ← parseSection "In each reading" p
  let mut rest := more
  let mut reg := none
  let mut last := none
  let mut fund := none
  if (rest.headD "").startsWith "Register\n" then
    let w :: q :: tail := rest | throw "need rules after register"
    reg := some ⟨← Handoff.parse (← strip "Register" w),← parseSection "After the register" q⟩
    rest := tail
  if (rest.headD "").startsWith "Across readings\n" then
    last := some (← parseSection "Across readings" (rest.headD ""))
    rest := rest.drop 1
  if (rest.headD "").startsWith "Under " then
    fund := some (← Balance.parse (rest.headD ""))
    rest := rest.drop 1
  let e :: rows := rest | throw "missing evidence"
  let file ← Fields.decode (actionRows false [] (← strip "Evidence" e))
  let src := Source.mk roles deps fs views per reg last fund file (← rows.mapM (fun row => Across.parseReading (actionRows false [] row)))
  unless src.text == s do throw "use the canonical order, indentation and spacing"
  return src

def Source.inputs (s : Source) := s.facts.map Fact.sig
def Source.computed (s : Source) := s.dependencies.flatMap Dependency.computed
def Source.fixed (s : Source) := (s.facts.filter (!·.varies)).map Fact.sig

private def columns (s : Source) (p : Program) (r : Record) : Except String Unit := do
  for f in s.facts do
    if let some role := f.single then
      let q : Columns.Single := ⟨role,f.sig.name,f.sig.args.erase role⟩
      q.check p r

/-- Explicit rows, a field product, or one fixed record. No implicit
    cross-product between two representations of uncertainty. -/
def accounts (s : Source) (p : Program) : Except String (Record × List Fields.Reading) := do
  let (base,generated) ← Fields.compile p s.evidence
  let allowed := (s.facts.filter Fact.varies).map (·.sig.name)
  let rows ← if s.readings.isEmpty then do
      if !allowed.isEmpty && s.evidence.fields.isEmpty then throw "list a reading or supply fields"
      pure generated
    else do
      unless s.evidence.fields.isEmpty do throw "choose either fields or named readings"
      unless unique (s.readings.map Across.Reading.name) do throw "duplicate reading"
      pure (s.readings.map fun r => Fields.Reading.mk [(r.name,[])] r.facts)
  for (row,i) in rows.zipIdx do
    unless row.facts.all (fun (a,_) => allowed.contains a.name) do
      throw s!"Reading {i+1} changes a fixed finding"
    let r := {base with fixed := base.fixed ++ row.facts}
    match r.check p *> columns s p r with
    | .error e => throw s!"Reading {i+1} — {e}"
    | .ok _ => pure ()
  return (base,rows)

structure Window where
  spec : Law.Register.Spec
  key : Atom
  program : Program
  plan : Layers.Checked .sorts
  coverage : Coverage.Policy

/-- An event table exports exactly the trigger roles and its time.
    Bindings from a different rule are never used to reconstruct the key. -/
def window (s : Source) (p : Program) (base : Record) (reg : Register) : Except String Window := do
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
  let q ← lower s.roles (p.inputs ++ [w.effect]) reg.after p.views
  return ⟨w,key,q,← Layers.check .sorts q,← Coverage.check q [] (defs := reg.after)⟩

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
  let mut links : List Across.Link := []
  let mut imported : List Atom := []
  let mut used := reserved
  for d in ds do
    for clause in d.clauses do
      for t in clause.tests do
        let .test _ call := t | continue
        let some scope := call.scope | continue
        if links.any (fun l => l.relation == call.relation && l.scope == scope) then continue
        if scope == .majority && s.readings.isEmpty then throw "majority requires an explicit list of readings"
        let some a := outputs.find? (·.name == call.relation)
          | throw ("expected a per-reading result for " ++ quote call.relation)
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
  prior : Layers.Checked .sorts
  available : Names
  outputs : List Atom
  evaluate : Library.Evaluator

private def calculation (s : Source) (first : Layers.Checked .sorts) :
    Except String (Option Calculation × Layers.Checked .sorts) := do
  if s.computed.isEmpty then return (none,first)
  let [dep] := s.dependencies.filter (!·.computed.isEmpty)
    | throw "expected a single calculation"
  let some (_,evaluate) := Library.calculations.find? (·.1.key == dep.request.relation)
    | throw "unknown calculation"
  let mut n := 0
  for (d,j) in s.definitions.zipIdx do
    if dep.provided.contains d.head then n := j+1
  let prior := s.definitions.take n
  -- Lower without computed signatures to rule out direct and indirect cycles.
  discard <| lower s.roles s.inputs prior s.views
  let step : Calculation := ⟨⟨first.stages.take n⟩,prior.map (·.head.name),dep.computed,
    evaluate⟩
  return (some step,⟨first.stages.drop n⟩)

structure Plan where
  program : Program
  first : Layers.Checked .sorts
  step : Option Calculation
  middle : Option Window
  last : Option Final
  base : Record
  rows : List Fields.Reading
  coverage : Coverage.Policy

def compile (s : Source) : Except String Plan := do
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
  let p ← lower s.roles (s.inputs ++ s.computed) s.definitions s.views
  let first ← Layers.check .sorts p (allowSteps := true)
  let coverage ← Coverage.check p (← Coverage.declarations s.dependencies) (defs := linked)
  for dep in s.dependencies.filter (!·.computed.isEmpty) do
    for sig in dep.provided do Coverage.requireTotal coverage sig.name "calculation input"
  let (step,first) ← calculation s first
  -- Computed relations are never writable evidence, even through generated fields.
  let (base,rows) ← accounts s {p with inputs := s.inputs}
  let middle ← s.register.mapM (window s p base)
  if let some w := middle then
    Coverage.requireTotal coverage w.spec.event "register absence"
  let firstOrigins ← Layers.anchors base.frame p (Layers.inputs p.inputs)
  -- Event candidates can include future entries. Only the assessed effect
  -- crosses the register, with its roles taken from a real trigger.
  let (results,origins,resultCoverage) ← match middle with
    | none => pure (p.outputs ++ s.computed,firstOrigins,coverage)
    | some w => do
      let clocks := (firstOrigins.lookup w.spec.event).getD []
      unless clocks.contains w.spec.clock || p.singleton base.frame w.spec.clock do
        throw ("register witness " ++ quote w.spec.clock ++ " needs a singleton domain or positive evidence")
      let q := w.program
      pure (q.outputs,← Layers.anchors base.frame q (Layers.inputs q.inputs),w.coverage)
  let last ← s.final.mapM (fun ds => summaries s ds results (sigs.map Atom.name) resultCoverage)
  if let some step := last then
    for fund in s.fund.toList do
      for item in fund.items do Coverage.requireTotal step.coverage item.onResult.name "deduction"
    let imported := step.links.map fun l => (l.name,(origins.lookup l.relation).getD [])
    discard <| Layers.anchors base.frame step.program (Layers.inputs s.fixed ++ imported)
  if let some fund := s.fund then
    let some step := last | throw "a single fund requires final results across readings"
    fund.validate step.program base.frame
  return ⟨p,first,step,middle,last,base,rows,coverage⟩

structure Certified (catalog : List Interface) where
  source : Source
  plan : Plan
  recovery : decodeWith catalog source.text = .ok source
  compiled : compile source = .ok plan

def Source.checkWith (s : Source) (catalog : List Interface) : Except String (Certified catalog) := do
  match h : decodeWith catalog s.text with
  | .error e => throw e
  | .ok other =>
    if eq : other = s then
      match c : compile s with
      | .error e => throw e
      | .ok plan => return ⟨s,plan,by rw [eq] at h; exact h,c⟩
    else throw "recovery failed"

def loadWith (catalog : List Interface) (input : String) : Except String (Certified catalog) := do
  (← decodeWith catalog (← unflow (input.dropSuffix "\n").toString)).checkWith catalog

theorem Certified.injective {catalog} {x y : Certified catalog} (h : x.source.text = y.source.text) : x.source = y.source := by
  have e := x.recovery
  rw [h,y.recovery] at e
  exact (Except.ok.inj e).symm

end Law.Book
