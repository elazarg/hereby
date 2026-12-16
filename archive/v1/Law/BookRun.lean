import Law.BookCore
import Law.Indexed

namespace Law.Book
open Law.Rel Law.Draft

structure Cutoff where
  now : Nat
  through : Nat

structure Trace where
  reports : List Law.Register.Report
  shared : List Atom
  outcomes : Option (List Hit)
  statement : Option Balance.Statement
  deriving Repr, DecidableEq

private def extend (base : Lookup) (names : Names) (hits : List Hit) : Lookup :=
  fun a => if names.contains a.name then pure (hits.any (·.conclusion == a)) else base a

/-- Validate an evaluator's entire output before exposing the first tuple,
    including before using the absence of a result as a negative premise. -/
def Calculation.validateHits (outputs : List Atom) (p : Program) (frame : Frame)
    (hits : List Hit) : Except String Unit := do
  for h in hits do
    let a := h.conclusion
    let some sig := outputs.find? (·.name == a.name)
      | throw ("undeclared calculation output " ++ a.name)
    unless sig.args.length == a.args.length do throw ("wrong calculation arity for " ++ a.name)
    for (role,x) in sig.args.zip a.args do
      let domain ← p.domain role
      unless ((frame.domains.lookup domain).getD []).contains x do
        throw s!"calculation output {a.name} has {x} outside {domain}"

private def Plan.evaluate (p : Plan) (r : Record) (scope : Option Layers.Selection) : Except String (List Hit × Lookup) := do
  let mut ctx := Indexed.Context.start p.program r scope
  let mut inputs := ctx.lookup
  let mut hits := []
  for boundary in p.boundaries do
    let (earlier,next) ← ctx.run boundary.prior
    hits := hits ++ earlier
    ctx := next
    let producer := boundary.calculation
    unless producer.outputs.any ((scope.getD {}).includes ·.name) do continue
    let computed ← producer.evaluate r ctx.lookup hits
    Calculation.validateHits producer.outputs p.program r.frame computed
    hits := hits ++ computed
    let names := producer.outputs.map Atom.name
    -- The explanation reader replays ordinary definitions from scratch.
    -- Only computed tuples belong in its separate input lookup.
    inputs := extend inputs names computed
    ctx := ctx.extend names (computed.map Hit.conclusion)
  let (more,_) ← ctx.run p.first
  return (hits ++ more,inputs)

/-- Check dynamic inputs too. No consumer receives even a partial result
    when two different payloads share a declared identity. -/
def Plan.initialWith (p : Plan) (r : Record) (scope : Option Layers.Selection) : Except String (List Hit × Lookup) := do
  checkKeys p.inputKeys r
  let (hits,base) ← p.evaluate r scope
  if !p.resultKeys.isEmpty then
    let rows := hits.map Hit.conclusion
    for k in p.resultKeys do k.check rows
  return (hits,base)

/-- Without calculation boundaries, the successful initial trace is
    exactly the trace returned by the relational context. Key checks
    may reject that trace but cannot modify it. -/
theorem Plan.initial_trace {p : Plan} {r : Record} {scope : Option Layers.Selection}
    {hits : List Hit} {ask : Lookup} (plain : p.boundaries = [])
    (ok : p.initialWith r scope = .ok (hits,ask)) :
    ∃ next, (Indexed.Context.start p.program r scope).run p.first = .ok (hits,next) := by
  unfold initialWith at ok
  simp only [Indexed.bind_ok] at ok
  obtain ⟨_,_,⟨hs,base⟩,eval,rest⟩ := ok
  have eq : (hs,base) = (hits,ask) := by
    split at rest
    · rw [Indexed.bind_ok] at rest
      obtain ⟨_,_,eq⟩ := rest
      cases eq; rfl
    · cases rest; rfl
  cases eq
  unfold evaluate at eval
  simp only [plain,List.forIn_nil,Indexed.bind_ok] at eval
  obtain ⟨_,init,⟨xs,next⟩,run,eq⟩ := eval
  cases init; cases eq
  exact ⟨next,run⟩

def Plan.initial (p : Plan) (r : Record) := p.initialWith r none

def Plan.read (p : Plan) (cut : Option Cutoff) (row : Fields.Reading) :
    Except String Law.Register.Report := do
  let r := {p.base with fixed := p.base.fixed ++ row.facts}
  let (hits,_) ← p.initial r
  let some w := p.middle | return ⟨row,[],some hits⟩
  let some t := cut | throw "give an observation time and register coverage"
  let (checks,absence) ← Handoff.scan w.spec w.key p.program.roles r (Layers.tuples hits) t.now t.through
  let some facts := absence | return ⟨row,checks,none⟩
  if !Law.Register.settled checks then return ⟨row,checks,none⟩
  let names := w.carried.map Atom.name
  let prior := hits.filter fun h => names.contains h.conclusion.name
  let ctx := Indexed.Context.start p.program r
  let settled := ctx.extend (w.spec.effect.name :: names) (facts ++ prior.map Hit.conclusion)
  let (more,_) ← settled.run w.plan
  return ⟨row,checks,some (prior ++ more)⟩

/-- Run through the last per-reading stage. Later rules and settlement
    cannot invalidate an answer already available at this boundary. -/
def Plan.reports (p : Plan) (cut : Option Cutoff) : Except String (List Law.Register.Report) := do
  if p.middle.isNone && cut.isSome then throw "this document has no register"
  p.rows.zipIdx.mapM fun (row,i) => do
    match p.read cut row with
    | .error msg => throw s!"Reading {i+1} — {msg}"
    | .ok v => return v

/-- Fixed inputs are queried from the shared record. No account's varying
    facts are read by the final rules, even in a single-account file. -/
def Plan.conclusions (p : Plan) (rows : List Law.Register.Report) :
    Except String (List Atom × Option (List Hit)) := do
  let some last := p.last | return ([],none)
  if Law.Register.blocked rows then return ([],none)
  let summary ← Across.carry last.links rows
  let ctx := Indexed.Context.start p.program p.base
  let final := ctx.extend (last.links.map (·.name)) summary
  let (hits,_) ← final.run last.plan
  return (summary,some hits)

def Certified.run {catalog} (d : Certified catalog) (cut : Option Cutoff := none) : Except String Trace := do
  let rows ← d.plan.reports cut
  let (summary,outcomes) ← d.plan.conclusions rows
  let some hits := outcomes | return ⟨rows,summary,none,none⟩
  let statement ← d.source.fund.mapM (Balance.settle · (Layers.tuples hits))
  return ⟨rows,summary,some hits,statement⟩

/-- Only the vocabulary of an explanation varies. Keep the same iteration,
    witness selection and result ordering in all presentations. -/
structure ReportWords where
  action : Action → String := Action.text
  reading : String := "Reading"
  across : String := "Across readings"
  under : String := "under"
  regarding : String := "for"
  withWitness : String := "with"
  empty : String := "No results"
  waiting : String := "Awaiting a settled register"
  pending : String := "Unresolved"
  status : Law.Window.Status → String := Law.Window.Status.text
  fund : String := "Under"
  fromAmount : String := "from"
  refund : String := "Return"
  noSelection : String := "none"

private def describe (w : ReportWords) (a : Atom) :=
  match Action.ofAtom? a with
  | some act => w.action act
  | none => quote a.name ++ " " ++ w.regarding ++ " " ++ namesText a.args

def hitLines (w : ReportWords) (hits : List Hit) (sigs : List Atom) : List String := Id.run do
  let mut lines := []
  for h in hits do
    let slots := (sigs.find? (·.name == h.conclusion.name)).map Atom.args |>.getD []
    let hidden := h.binding.filter fun (k,_) => !slots.contains k
    let reason := if hidden.isEmpty then "" else " " ++ w.withWitness ++ " " ++ String.intercalate ", "
      (hidden.map fun (k,v) => k ++ " = " ++ quote v)
    lines := lines ++ ["  " ++ describe w h.conclusion ++ " " ++ w.under ++ " " ++ quote h.label ++ reason]
  return lines

def Trace.render {catalog} (t : Trace) (d : Certified catalog) (w : ReportWords) : String := Id.run do
  let p := d.plan
  let sigs := d.source.computed ++ p.program.outputs ++ p.middle.toList.flatMap (·.program.outputs)
  let mut lines := []
  for (r,i) in t.reports.zipIdx do
    let title := match d.source.readings[i]? with
      | some row => quote row.name
      | none => if r.evidence.selected.isEmpty then toString (i+1) else
          String.intercalate " / " (r.evidence.selected.map fun (key,xs) =>
            quote key ++ " = " ++ if xs.isEmpty then w.noSelection else namesText xs)
    lines := lines ++ [w.reading ++ " " ++ title]
    for x in r.checks do
      let effect := if x.status == .applies then " → " ++ describe w x.subject else ""
      lines := lines ++ ["  " ++ describe w x.trigger ++ " — " ++ w.status x.status ++ effect]
    match r.results with
    | none => lines := lines ++ ["  " ++ w.waiting]
    | some [] => lines := lines ++ ["  " ++ w.empty]
    | some hs => lines := lines ++ hitLines w hs sigs
  if let some step := p.last then
    lines := lines ++ [w.across]
    match t.outcomes with
    | none => lines := lines ++ ["  " ++ w.pending]
    | some [] => lines := lines ++ ["  " ++ w.empty]
    | some hs => lines := lines ++ hitLines w hs step.program.outputs
  if let (some fund,some stmt) := (d.source.fund,t.statement) then
    lines := lines ++ [w.fund ++ " " ++ quote fund.label ++ s!" {w.fromAmount} {fund.amount} {fund.unit}"] ++
      stmt.entries.map (fun e => s!"  {describe w e.onResult} — {e.amount}") ++
      [s!"  {w.refund} {stmt.returned}"]
  return String.intercalate "\n" lines

def Trace.text {catalog} (t : Trace) (d : Certified catalog) : String := t.render d {}

end Law.Book
