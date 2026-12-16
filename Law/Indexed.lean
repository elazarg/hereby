import Law.Layers
import Law.Indexed.Rule

/-! Indexed evaluation of finite relations with known membership on each call. Fall back to
    Layers.Checked.run on any failed precondition, including resource bounds.
    Only positive premises restrict the search. The ordinary guard evaluator
    checks every surviving binding, including exclusions. -/
namespace Law.Indexed
open Law.Rel

/-- Preserve the reference scan's choice of the first ready instance.
    Each ground is queued once. A newly supported tuple releases all its
    dependants once, irrespective of how many grounds prove the tuple. -/
private def close (rules : List Induction.Instance) : Option (List Hit) := do
  let instances := rules.toArray
  let mut ready : Std.TreeSet Nat := {}
  let mut blocked : Std.HashMap Names (Array Nat) := {}
  for (r,i) in rules.zipIdx do
    match r.needs with
    | [] => ready := ready.insert i
    | [a] =>
      guard (a.name == r.head.name)
      blocked := blocked.insert a.args ((blocked.getD a.args #[]).push i)
    | _ => return ← none
  let mut hits := #[]
  for _ in [:instances.size] do
    let some i := ready.min? | break
    ready := ready.erase i
    let r ← instances[i]?
    hits := hits.push r.source
    if let some waiting := blocked[r.head.args]? then
      blocked := blocked.erase r.head.args
      for j in waiting do ready := ready.insert j
  return hits.toList

private def inputs (p : Program) (r : Record) : Option Store := do
  guard r.disputed.isEmpty
  let () ← (r.check p).toOption
  let mut s : Store := {}
  for a in p.inputs do
    let facts := r.fixed.filter (·.1.name == a.name)
    let supplied := if r.closed.contains a.name then none
      else some (Std.HashSet.ofList (facts.map (·.1.args)))
    s := s.add a.name (facts.filterMap fun (x,b) => if b then some x.args else none) supplied
  return s

private def Store.stage? (s : Store) (f : Frame) (stage : Layers.Stage .sorts) :
    Option (List Hit) := do
  let deferred := match stage with
    | .plain _ => none
    | .inductiveRule step => some step.premise
  let select : Assignments := fun p frame rule => do
    for g in rule.tests do
      let some (_,a) := g.read? | continue
      unless deferred == some a.name || s.covers p frame a do throw "incomplete read"
    needSome "index unavailable" (candidates p frame s.tables rule deferred)
  match stage with
  | .plain doc => (Rel.runWith select doc f s.lookup).toOption
  | .inductiveRule step => close (← (step.instancesWith select f s.lookup).toOption)

/-- Keep completed layers if one stage needs the reference evaluator.
    In particular an error in a late, incomplete input must not force a
    successful sparse join back through an oversized product. -/
private def Store.walk (s : Store) (f : Frame) (plan : Layers.Checked .sorts)
    (fallback : Bool) : Except String (List Hit × Store) := do
  let mut current := s
  let mut hits := #[]
  for stage in plan.stages do
    let name ← match stage with
      | .plain doc => do
        let [out] := doc.body.outputs | throw "expected one output per layer"
        pure out.name
      | .inductiveRule step => pure step.result
    let more ← match current.stage? f stage with
      | some xs => pure xs
      | none => do
        unless fallback do throw "index unavailable"
        let one : Layers.Checked .sorts := ⟨[stage]⟩
        one.run f current.lookup
    hits := hits ++ more.toArray
    current := current.add name (more.map (·.conclusion.args))
  return (hits.toList,current)

/-- Strictly indexed execution for differential tests. -/
def run? (plan : Layers.Checked .sorts) (r : Record) : Option (List Hit) := do
  let first ← plan.stages.head?
  let raw := match first with
    | .plain doc => doc.body
    | .inductiveRule step => {step.doc.body with
        inputs := step.doc.body.inputs.filter (·.name != step.premise)}
  let store ← inputs raw r
  return (← (store.walk r.frame plan false).toOption).1

/-- A reading has a single membership environment as its layers run.
    Focused evaluations keep the caller's assignment selection. A partial
    set of focused hits must never be installed as a complete index. -/
structure Context where
  private mk ::
  private frame : Frame
  private store : Option Store
  private selection : Layers.Selection
  lookup : Lookup

def Context.start (p : Program) (r : Record) (scope : Option Layers.Selection := none) : Context :=
  let store := if scope.isSome then none else inputs p r
  ⟨r.frame,store,scope.getD {},r.lookup []⟩

/-- Install each named relation, even one with no successful rows.
    The caller validates calculated rows before crossing this boundary. -/
def Context.extend (ctx : Context) (names : Names) (rows : List Atom) : Context := Id.run do
  if let some store := ctx.store then
    let mut s := store
    for name in names do
      s := s.add name (rows.filterMap fun a => if a.name == name then some a.args else none)
    return {ctx with store := some s, lookup := s.lookup}
  return {ctx with lookup := fun a =>
    if names.contains a.name then pure (rows.contains a) else ctx.lookup a}

def Context.run (ctx : Context) (plan : Layers.Checked .sorts) :
    Except String (List Hit × Context) := do
  if let some s := ctx.store then
    let (hits,next) ← s.walk ctx.frame plan true
    return (hits,{ctx with store := some next, lookup := next.lookup})
  let hits ← plan.runWith ctx.selection ctx.frame ctx.lookup
  let names := plan.stages.flatMap fun
    | .plain doc => doc.body.outputs.map Atom.name
    | .inductiveRule step => [step.result]
  return (hits,ctx.extend names (hits.map Hit.conclusion))

end Law.Indexed
