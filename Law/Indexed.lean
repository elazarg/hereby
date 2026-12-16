import Law.Indexed.Compiler

/-! Indexed evaluation with per-layer fallback. Both paths publish the
    completed tables, keeping all occurrences in the ordered trace. -/
namespace Law.Indexed
open Law.Rel

/-- Strictly indexed execution for differential tests. -/
def run? (plan : Layers.Checked .sorts) (r : Record) : Option (List Hit) := do
  let first ← plan.stages.head?
  let store ← inputs (original first) r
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
  let names := plan.stages.flatMap Layers.Stage.outputs
  return (hits,ctx.extend names (hits.map Hit.conclusion))

/-- Compare strict indexed execution with any assignment source that
    supplies complete products. This includes the uncapped specification. -/
theorem run_strict {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {hits : List Hit} {assign : Assignments}
    (compiled : Layers.check .sorts p steps = .ok plan)
    (complete : ∀ st ∈ plan.stages, Complete assign st.document.body r.frame)
    (ran : run? plan r = some hits) :
    Layers.runStages assign assign r.frame plan.stages (r.lookup []) #[] = .ok hits := by
  unfold run? at ran
  cases h : plan.stages.head? with
  | none => simp [h] at ran
  | some first =>
    cases built : inputs (original first) r with
    | none => simp [h,built] at ran
    | some s =>
      obtain ⟨nd,valid⟩ := inputs_valid built
      obtain ⟨stages,head⟩ := checked compiled
      obtain ⟨roles,decls⟩ := head first h
      have correct (st) (hs : st ∈ plan.stages) : s.Valid st.document.body r.frame :=
        valid.advance ((stages st hs).1.trans roles.symm) (by rw [decls]; exact (stages st hs).2)
      cases walk : s.walk r.frame plan false with
      | error => simp [h,built,walk,Except.toOption] at ran
      | ok result =>
        have eq := walk_eq nd correct complete (fallback := false) #[]
          (.inr ⟨result,walk⟩)
        unfold Store.walk at walk
        rw [walk,inputs_lookup built] at eq
        simp [h,built,walk,Store.walk,Except.toOption] at ran
        rw [Layers.runStages,← eq,← ran]
        rfl

theorem run_exhaustive {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {hits : List Hit} (compiled : Layers.check .sorts p steps = .ok plan)
    (ran : run? plan r = some hits) :
    Layers.runStages exhaustive exhaustive r.frame plan.stages (r.lookup []) #[] = .ok hits :=
  run_strict compiled (fun _ _ => exhaustive_complete _ _) ran

def Fits (plan : Layers.Checked .sorts) (f : Frame) :=
  ∀ st ∈ plan.stages, WithinBudget st.document.body f

theorem run_reference {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {hits : List Hit} (compiled : Layers.check .sorts p steps = .ok plan)
    (fits : Fits plan r.frame) (ran : run? plan r = some hits) :
    plan.run r.frame (r.lookup []) = .ok hits :=
  run_strict compiled (fun st hs => bind_complete (fits st hs)) ran

/-- The production runner may mix indexed and reference stages. Compare
    both hits and the continuation lookup, or the exact failure. -/
theorem context_eq {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {s : Store} (compiled : Layers.check .sorts p steps = .ok plan)
    (built : inputs p r = some s) (fits : Fits plan r.frame) :
    ((Context.start p r).run plan).map (fun (hits,next) => (hits,next.lookup)) =
      Layers.evaluateStages Rel.bind Rel.bind r.frame plan.stages (r.lookup []) #[] := by
  obtain ⟨nd,valid⟩ := inputs_valid built
  have correct (st) (hs : st ∈ plan.stages) : s.Valid st.document.body r.frame :=
    valid.advance ((checked compiled).1 st hs).1 ((checked compiled).1 st hs).2
  have eq := walk_eq nd correct (fun st hs => bind_complete (fits st hs))
    (fallback := true) #[] (.inl ⟨rfl,rfl⟩)
  rw [inputs_lookup built] at eq
  rw [← eq]
  simp only [Context.start,Option.isSome_none,Bool.false_eq_true,↓reduceIte,built,Context.run]
  unfold Store.walk
  cases Store.walkFrom r.frame true plan.stages s #[] with
  | error => rfl
  | ok result => cases result; rfl

theorem context_run {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {s : Store} (compiled : Layers.check .sorts p steps = .ok plan)
    (built : inputs p r = some s) (fits : Fits plan r.frame) :
    ((Context.start p r).run plan).map Prod.fst = plan.run r.frame (r.lookup []) := by
  unfold Layers.Checked.run Layers.runStages
  rw [← context_eq compiled built fits]
  cases (Context.start p r).run plan with
  | error => rfl
  | ok result => cases result; rfl

/-- Even when earlier clauses exceed the reference budget, a successful
    production run agrees with exhaustive evaluation, including the lookup
    handed to the next consumer. -/
theorem context_exhaustive {plan : Layers.Checked .sorts} {p : Program} {steps : Bool}
    {r : Record} {s : Store} {hits : List Hit} {next : Context}
    (compiled : Layers.check .sorts p steps = .ok plan) (built : inputs p r = some s)
    (ran : (Context.start p r).run plan = .ok (hits,next)) :
    Layers.evaluateStages exhaustive exhaustive r.frame plan.stages (r.lookup []) #[] =
      .ok (hits,next.lookup) := by
  obtain ⟨nd,valid⟩ := inputs_valid built
  have correct (st) (hs : st ∈ plan.stages) : s.Valid st.document.body r.frame :=
    valid.advance ((checked compiled).1 st hs).1 ((checked compiled).1 st hs).2
  simp only [Context.start,Option.isSome_none,Bool.false_eq_true,↓reduceIte,built,Context.run] at ran
  rw [bind_ok] at ran
  obtain ⟨⟨xs,t⟩,run,eq⟩ := ran
  cases eq
  have eq := walk_eq nd correct (fun _ _ => exhaustive_complete _ _)
    (fallback := true) #[] (.inr ⟨_,run⟩)
  unfold Store.walk at run
  rw [inputs_lookup built,run] at eq
  exact eq.symm

end Law.Indexed
