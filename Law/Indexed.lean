import Law.Layers
import Law.Relations.Bindings

/-! Indexed evaluation of finite relations with known membership on each call. Fall back to
    Layers.Checked.run on any failed precondition, including resource bounds.
    Only positive premises restrict the search. The ordinary guard evaluator
    checks every surviving binding, including exclusions. -/
namespace Law.Indexed
open Law.Rel

/-- Positive rows for joins. Presence alone does not license a negative
    read. The store checks the footprint of each call before pruning. -/
abbrev Tables := List (String × List Names)

private def domain (p : Program) (f : Frame) (x : String) : Option Names := do
  f.domains.lookup (← p.roles.lookup x)

/-- A pruned assignment must not be able to raise an eager validation error.
    Validate comparison domains even when the first positive table is empty. -/
private def total (p : Program) (f : Frame) (tables : Tables) (g : Guard) : Bool := Id.run do
  let allValues := fun x test => (domain p f x).any (fun xs => xs.all test)
  let timed := fun x => (p.roles.lookup x).any fun d =>
    allValues x (fun v => (f.times.lookup (d,v)).isSome)
  let numeric := fun x => allValues x (fun v => (quantity v).toOption.isSome)
  match g with
  | .ask _ a | .aggregate (.count ..) a => return (tables.lookup a.name).isSome
  | .aggregate (.total _ _ w k) a =>
    let some weights := domain p f w | return false
    let some keys := domain p f k | return false
    return (tables.lookup a.name).isSome && weights.length * keys.length ≤ 65536 &&
      g.quantities?.any (fun c => c.roles.all numeric)
  | .same .. => return true
  | .before _ x y | .within _ x y => return timed x && timed y
  | .literal x v => return (domain p f x).any (·.contains v)
  | .numeric c => return c.roles.all numeric

/-- Index the next relation by the roles already bound. Repeated roles
    inside a single call are equated before forming the index. -/
private def join (left : Array Env) (known : Names) (args : Names) (rows : List Names) :
    Option (Array Env) := do
  let shared := args.filter known.contains
  let fresh := args.eraseDups.filter (!known.contains ·)
  let mut index : Std.HashMap Names (Array Env) := {}
  for row in rows do
    let env := args.zip row
    unless Bindings.fits args row do continue
    let key ← shared.mapM (env.lookup ·)
    let part ← fresh.mapM fun x => do return (x,← env.lookup x)
    index := index.insert key ((index.getD key #[]).push part)
  let mut out := #[]
  for env in left do
    let key ← shared.mapM (env.lookup ·)
    for part in index.getD key #[] do
      if out.size >= 65536 then return ← none
      out := out.push (env ++ part)
  return out

/-- Enumerate a subset of the reference product, in the same order.
    Domain rank restores witness order independently of join or input order. -/
def candidates (p : Program) (f : Frame) (tables : Tables) (r : Rel.Rule)
    (deferred : Option String := none) : Option (List Env) := do
  -- A checked induction step records the recursive cell as an obligation.
  -- Its variables stay in r.vars, but the cell cannot prune this join.
  let tests := r.tests.filter fun
    | .ask true a => deferred != some a.name
    | _ => true
  guard (tests.all (total p f tables))
  let mut inputs := []
  for g in tests do
    let .ask true a := g | continue
    let rows ← tables.lookup a.name
    inputs := (a.args,rows) :: inputs
  let mut known := []
  let mut work := #[[]]
  for (args,rows) in inputs.mergeSort (fun a b => a.2.length <= b.2.length) do
    work ← join work known args rows
    if work.isEmpty then return []
    known := args ++ known
  let mut columns := []
  for x in r.vars do
    let values ← domain p f x
    if !known.contains x then
      work ← join work known [x] (values.map fun v => [v])
    let ranks := Std.HashMap.ofList values.zipIdx
    columns := columns ++ [(x,values.length,ranks)]
  let mut ordered := #[]
  for env in work do
    let mut rank := 0
    let mut binding := []
    for (x,size,ranks) in columns do
      let v ← env.lookup x
      rank := rank * size + (← ranks[v]?)
      binding := (x,v) :: binding
    ordered := ordered.push (rank,binding.reverse)
  return (ordered.toList.mergeSort (fun a b => a.1 <= b.1)).map Prod.snd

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

/-- Keep both signs for open relations. The positive rows alone drive
    joins. Derived relations and closed inputs have total membership. -/
private structure Store where
  tables : Tables := []
  index : Std.HashMap String (Std.HashSet Names) := {}
  explicit : Std.HashMap String (Std.HashSet Names) := {}

private def Store.add (s : Store) (name : String) (rows : List Names)
    (supplied : Option (Std.HashSet Names) := none) : Store := Id.run do
  let mut keys : Std.HashSet Names := {}
  let mut ordered := #[]
  for row in rows do
    if keys.contains row then continue
    keys := keys.insert row
    ordered := ordered.push row
  let explicit := match supplied with
    | none => s.explicit.erase name
    | some cells => s.explicit.insert name cells
  return ⟨(name,ordered.toList) :: s.tables,s.index.insert name keys,explicit⟩

private def Store.lookup (s : Store) : Lookup := fun a => do
  let some rows := s.index[a.name]? | throw ("unknown table " ++ a.name)
  if let some cells := s.explicit[a.name]? then
    unless cells.contains a.args do throw s!"no finding for {a.text}"
  return rows.contains a.args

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

/-- The eager evaluator reads each call at every assignment, including
    losing branches and bound aggregate columns. Its footprint has one
    coordinate per distinct actual role. Record.check ensures the supplied
    rows are distinct and in-domain. Only rows fitting this call count.
    A view may additionally inspect other clock values at a positive cell.
    Validate those reads with the original view and the raw signed lookup. -/
private def Store.covers (s : Store) (p : Program) (f : Frame) (a : Atom) : Bool := Id.run do
  if let some cells := s.explicit[a.name]? then
    let roles := a.args.eraseDups
    let mut size := 1
    for x in roles do
      let some xs := domain p f x | return false
      size := size * xs.length
    if cells.size < size then return false
    if roles.length != a.args.length then
      let mut matched := 0
      for row in cells do
        if Bindings.fits a.args row then matched := matched + 1
      if matched != size then return false
  if p.views.any (·.relation == a.name) then
    let some rows := s.tables.lookup a.name | return false
    for row in rows do
      if Bindings.fits a.args row then
        if (viewed p f s.lookup ⟨a.name,row⟩).toOption.isNone then return false
  return true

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
