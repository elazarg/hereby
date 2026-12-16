import Law.Layers

/-! Indexed evaluation of finite tables with known membership. Fall back to
    Layers.Checked.run on any failed precondition, including resource bounds.
    Only positive premises restrict the search. The ordinary guard evaluator
    checks every surviving binding, including exclusions. -/
namespace Law.Indexed
open Law.Rel

/-- A successful lookup of a table means that *all* its rows are known.
    A table with no tuples and a missing table are different. -/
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
    unless env.all (fun (x,v) => env.lookup x == some v) do continue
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

/-- Keep deterministic rows for joins and a membership index for guards.
    A table may be available because it was declared Complete or because
    every cell was explicitly supplied. The latter count relies on
    Record.check having verified domains, arities and uniqueness. -/
private structure Store where
  tables : Tables := []
  index : Std.HashMap String (Std.HashSet Names) := {}

private def Store.add (s : Store) (name : String) (rows : List Names) : Store := Id.run do
  let mut keys : Std.HashSet Names := {}
  let mut ordered := #[]
  for row in rows do
    if keys.contains row then continue
    keys := keys.insert row
    ordered := ordered.push row
  return ⟨(name,ordered.toList) :: s.tables,s.index.insert name keys⟩

private def Store.lookup (s : Store) : Lookup := fun a => do
  let some rows := s.index[a.name]? | throw ("incomplete table " ++ a.name)
  return rows.contains a.args

private def inputs (p : Program) (r : Record) : Option Store := do
  guard (r.disputed.isEmpty && p.views.isEmpty)
  let () ← (r.check p).toOption
  let mut s : Store := {}
  for a in p.inputs do
    let facts := r.fixed.filter (·.1.name == a.name)
    unless r.closed.contains a.name do
      let sizes ← a.args.mapM fun role => (domain p r.frame role).map List.length
      if facts.length != sizes.prod then continue
    s := s.add a.name (facts.filterMap fun (x,b) => if b then some x.args else none)
  return s

/-- Use the same guard evaluator and induction grounder as ordinary runs.
    Any incomplete read or failed precondition requests the reference path. -/
def run? (plan : Layers.Checked .sorts) (r : Record) : Option (List Hit) := do
  let first ← plan.stages.head?
  let raw := match first with
    | .plain doc => doc.body
    | .inductiveRule step => {step.doc.body with
        inputs := step.doc.body.inputs.filter (·.name != step.premise)}
  let mut store ← inputs raw r
  let mut hits := #[]
  for stage in plan.stages do
    let deferred := match stage with
      | .plain _ => none
      | .inductiveRule step => some step.premise
    let select : Assignments := fun p frame rule =>
      needSome "index unavailable" (candidates p frame store.tables rule deferred)
    let (name,more) ← match stage with
      | .plain doc => do
        let [out] := doc.body.outputs | none
        guard doc.body.views.isEmpty
        pure (out.name,← (Rel.runWith select doc r.frame store.lookup).toOption)
      | .inductiveRule step => do
        guard step.doc.body.views.isEmpty
        let instances ← (step.instancesWith select r.frame store.lookup).toOption
        pure (step.result,← close instances)
    hits := hits ++ more.toArray
    store := store.add name (more.map (·.conclusion.args))
  return hits.toList

end Law.Indexed
