import Law.Indexed.Plan
import Law.Indexed.Store

/-! The ordinary evaluator consumes the same bindings, with the same
    guards, whether the planner prunes losing assignments or not. -/
namespace Law.Indexed
open Law.Rel

/-- A pruned assignment must not be able to raise an eager validation error.
    Validate comparison domains even when the first positive table is empty. -/
private def total (p : Program) (f : Frame) (tables : Tables) (g : Guard) : Bool := Id.run do
  let allValues := fun x test => (domain p f x).any (fun xs => xs.all test)
  let timed := fun x => (p.roles.lookup x).any fun d =>
    allValues x (fun v => (f.times.lookup (d,v)).isSome)
  let numeric := fun x => allValues x (fun v => (quantity v).toOption.isSome)
  match g with
  | .ask _ a | .aggregate (.count ..) a => return tables.contains a.name
  | .aggregate (.total _ _ w k) a =>
    let some weights := domain p f w | return false
    let some keys := domain p f k | return false
    return tables.contains a.name && weights.length * keys.length ≤ 65536 &&
      g.quantities?.any (fun c => c.roles.all numeric)
  | .same .. => return true
  | .before _ x y | .within _ x y => return timed x && timed y
  | .literal x v => return (domain p f x).any (·.contains v)
  | .numeric c => return c.roles.all numeric

/-- Keep the tie order of the original planner. The totality check
    rejects missing tables before this selection. -/
private def positiveInputs (tables : Tables) (tests : List Guard) : List Plan.Input :=
  tests.reverse.filterMap fun
    | .ask true a => tables[a.name]?.map (fun rows => ⟨a,rows⟩)
    | _ => none

/-- Enumerate a subset of the reference product, in the same order.
    Domain rank restores witness order independently of join or input order. -/
def candidates (p : Program) (f : Frame) (tables : Tables) (r : Rel.Rule)
    (deferred : Option String := none) : Option (List Env) := do
  -- A checked induction step records the recursive cell as an obligation.
  -- Its variables stay in r.vars, but the cell cannot prune this join.
  let tests := match deferred with
    | none => r.tests
    | some key => r.tests.filter fun
      | .ask true a => key != a.name
      | _ => true
  guard (tests.all (total p f tables))
  let cs ← Order.columns (domain p f) r.vars
  Plan.candidates cs (positiveInputs tables tests)

private theorem selected {tables : Tables} {tests : List Guard} {i : Plan.Input}
    (mem : i ∈ positiveInputs tables tests) :
    Guard.ask true i.call ∈ tests ∧ tables[i.call.name]? = some i.table := by
  obtain ⟨g,hg,eq⟩ := List.mem_filterMap.mp mem
  rw [List.mem_reverse] at hg
  cases g <;> try contradiction
  case ask sign a =>
    cases sign
    · contradiction
    · obtain ⟨rows,hit,rfl⟩ := Option.map_eq_some_iff.mp eq
      exact ⟨hg,hit⟩

/-- For direct calls the premises are typing, grounding and the store's
    executable coverage check. For other guards we still require that
    the check returns a Boolean, including on a losing assignment. -/
def SafeGuard (s : Store) (p : Program) (f : Frame) (env : Env) (g : Guard) : Prop :=
  match g with
  | .ask _ a => ∃ cs row,
      Footprint.columns (domain p f) a = some cs ∧ Order.Distinct cs ∧
      (∀ cells, s.explicit[a.name]? = some cells → ∀ r ∈ cells, Footprint.Typed cs a r) ∧
      s.covers p f a ∧ ground env a = .ok {a with args := row} ∧ Footprint.Typed cs a row
  | _ => ∃ b, checkGuard p f (viewed p f s.lookup) env g = .ok b

private theorem test_safe {s : Store} {p : Program} {f : Frame} {env : Env} {g : Guard}
    (safe : SafeGuard s p f env g) :
    ∃ b, checkGuard p f (viewed p f s.lookup) env g = .ok b ∧
      (b → ∀ i : Plan.Input, g = .ask true i.call →
        s.tables[i.call.name]? = some i.table → i.accepts env) := by
  cases g with
  | ask sign a =>
    obtain ⟨cs,row,ok,nd,typed,covered,hit,valid⟩ := safe
    obtain ⟨rows,b,present,read,yes⟩ := Store.covers_viewed ok nd typed covered hit valid
    refine ⟨b == sign,?_,?_⟩
    · simp [checkGuard,hit,read,Bind.bind,Except.bind,pure,Except.pure]
    · rintro hb ⟨a',table⟩ eq h
      cases eq
      have same : rows = table := Option.some.inj (present.symm.trans h)
      subst table
      have mem := yes (by simpa using hb)
      dsimp only at hit
      simp [Plan.Input.accepts,hit,Except.toOption,Std.HashSet.contains_iff_mem,mem]
  | _ =>
    obtain ⟨b,h⟩ := safe
    exact ⟨b,h,by intros; contradiction⟩

private theorem conjunction {s : Store} {p : Program} {f : Frame} {env : Env} {tests : List Guard}
    (safe : ∀ g ∈ tests, SafeGuard s p f env g) :
    ∃ bs, tests.mapM (checkGuard p f (viewed p f s.lookup) env) = .ok bs ∧
      (bs.all id → ∀ i : Plan.Input, Guard.ask true i.call ∈ tests →
        s.tables[i.call.name]? = some i.table → i.accepts env) := by
  induction tests with
  | nil => exact ⟨[],rfl,by simp⟩
  | cons g rest ih =>
    obtain ⟨b,head,yes⟩ := test_safe (safe g (by simp))
    obtain ⟨bs,tail,more⟩ := ih (fun x hx => safe x (by simp [hx]))
    refine ⟨b::bs,?_,?_⟩
    · rw [List.mapM_cons,head,tail]; rfl
    · intro all i mem table
      simp only [List.all_cons,Bool.and_eq_true,id] at all
      rcases List.mem_cons.mp mem with eq|mem
      · exact yes all.1 i eq.symm table
      · exact more all.2 i mem table

private theorem prune {envs : List Env} {keep : Env → Bool}
    {visit : Array Hit → Env → Except String (Array Hit)}
    (skip : ∀ env ∈ envs, keep env = false → ∀ hits, visit hits env = .ok hits)
    (hits : Array Hit) :
    (envs.filter keep).foldlM visit hits = envs.foldlM visit hits := by
  induction envs generalizing hits with
  | nil => rfl
  | cons env envs ih =>
    have rest := ih (fun e he => skip e (by simp [he]))
    rw [List.filter_cons,List.foldlM_cons]
    cases h : keep env with
    | false =>
      rw [skip env (by simp) h]
      exact rest hits
    | true =>
      simp only [↓reduceIte,List.foldlM_cons]
      rw [show (envs.filter keep).foldlM visit = envs.foldlM visit from funext rest]

/-- A successful ordinary clause plan preserves the entire eager result
    including hit order and errors. Only assignments actually skipped
    need guard safety. There is no assumption about the result atom. -/
theorem evaluate_candidates {p : Program} {f : Frame} {s : Store} {r : Rel.Rule}
    {cs : Order.Columns} {out : List Env}
    (cols : Order.columns (domain p f) r.vars = some cs) (nd : Order.Distinct cs)
    (ok : candidates p f s.tables r = some out)
    (safe : ∀ env ∈ product cs, env ∉ out → ∀ g ∈ r.tests, SafeGuard s p f env g)
    (hits : Array Hit) :
    r.evaluate p f (viewed p f s.lookup) hits out =
      r.evaluate p f (viewed p f s.lookup) hits (product cs) := by
  let inputs := positiveInputs s.tables r.tests
  have keys := Order.column_keys cols
  have nk : (cs.map Prod.fst).Nodup := by rw [keys]; exact Order.nodup_eraseDups _
  have scope (k) (hk : k ∈ Plan.roles inputs) : k ∈ cs.map Prod.fst := by
    obtain ⟨i,hi,hk⟩ := List.mem_flatMap.mp hk
    rw [keys,Rule.vars,List.mem_eraseDups]
    exact List.mem_flatMap.mpr ⟨_,(selected hi).1,hk⟩
  have plan : Plan.candidates cs inputs = some out := by
    unfold candidates at ok
    dsimp only at ok
    cases h : r.tests.all (total p f s.tables) <;> simp [h,guard,failure,cols] at ok
    exact ok
  have eq := Plan.candidates_eq_filter _ _ nd nk scope plan
  rw [eq,Rel.Rule.evaluate,Rel.Rule.evaluate]
  apply prune
  intro env mem no hits
  have missing : env ∉ out := by simp [eq,no]
  obtain ⟨bs,tests,all⟩ := conjunction (safe env mem missing)
  have reject : bs.all id = false := by
    apply Bool.eq_false_iff.mpr
    intro pass
    have accept : inputs.all (·.accepts env) := List.all_eq_true.mpr fun i hi =>
      all pass i (selected hi).1 (selected hi).2
    rw [accept] at no
    contradiction
  simp [Rel.Rule.visit,tests,reject,Bind.bind,Except.bind,pure,Except.pure]

end Law.Indexed
