import Law.Layers

/-! Optional evaluation of complete finite record tables. Fall back to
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
def candidates (p : Program) (f : Frame) (tables : Tables) (r : Rel.Rule) : Option (List Env) := do
  guard (r.tests.all (total p f tables))
  let mut inputs := []
  for g in r.tests do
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

/-- Consume only raw, checked records and settled layers. No arbitrary
    callbacks, selections, external calculations or recursive steps. -/
def run? (plan : Layers.Checked .sorts) (r : Record) : Option (List Hit) := do
  let .plain first ← plan.stages.head? | none
  guard (r.disputed.isEmpty && first.body.views.isEmpty)
  let () ← (r.check first.body).toOption
  let mut tables : Tables := r.closed.map fun name =>
    (name,r.fixed.filterMap fun (a,yes) => if yes && a.name == name then some a.args else none)
  let mut hits := #[]
  for stage in plan.stages do
    let .plain doc := stage | none
    let p := doc.body
    guard (p.views.isEmpty && p.scoped r.frame)
    let [out] := p.outputs | none
    let ask : Lookup := fun a => do
      let some rows := tables.lookup a.name | throw ("incomplete table " ++ a.name)
      return rows.contains a.args
    let mut rows := #[]
    for rule in p.rules do
      for env in ← candidates p r.frame tables rule do
        let tests ← (rule.tests.mapM (checkGuard p r.frame ask env)).toOption
        if tests.all id then
          let fact ← (ground env rule.result).toOption
          hits := hits.push ⟨rule.label,env,fact⟩
          rows := rows.push fact.args
    tables := (out.name,rows.toList.eraseDups) :: tables
  return hits.toList

end Law.Indexed
