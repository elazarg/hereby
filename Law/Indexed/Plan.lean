import Law.Indexed.Join
import Law.Indexed.Order
import Std.Data.HashSet.Lemmas

/-! Count the ways to obtain each complete assignment without assuming
    that the planner processes calls in the order written in the rule. -/
namespace Law.Indexed.Plan
open Law.Rel

structure Input where
  call : Atom
  table : Std.HashSet Names

def Input.rows (i : Input) := i.table.toList

def run : Join.Work → List Input → Option Join.Work
  | work, [] => some work
  | work, i :: rest => do
    let next ← work.add i.call.args i.rows
    run next rest

/-- A partial binding can still lead to this complete assignment. -/
private def agrees (target : Env) (keys : Names) (env : Env) : Bool :=
  keys.all fun k => env.lookup k == target.lookup k

private def reads (target : Env) (call : Atom) (row : Names) : Bool :=
  (ground target call).toOption == some {call with args := row}

private theorem reads_iff (target : Env) (call : Atom) (row : Names) :
    reads target call row ↔ ground target call = .ok {call with args := row} := by
  unfold reads
  cases ground target call <;> simp [Except.toOption]

private theorem extension {known : Names} {env : Env} (bound : Join.Bound known env)
    (target : Env) (call : Atom) (row : Names) :
    (agrees target known env ∧ reads target call row) ↔
      ((Bindings.fits call.args row && Bindings.agrees env (call.args.zip row)) ∧
       agrees target (call.args ++ known) (env ++ Join.fresh known (call.args.zip row))) := by
  let next := env ++ Join.fresh known (call.args.zip row)
  have same (k) (hk : k ∈ known) : next.lookup k = env.lookup k := by
    obtain ⟨v,hv⟩ := Option.isSome_iff_exists.mp ((bound k).mp hk)
    simp [next,List.lookup_append,hv]
  rw [reads_iff]
  simp only [agrees,List.all_eq_true,beq_iff_eq]
  constructor
  · rintro ⟨prev,h⟩
    have eq (k : String) : (env ++ target).lookup k = target.lookup k := by
      rw [List.lookup_append]
      cases e : env.lookup k with
      | none => rfl
      | some v => exact e.symm.trans (prev _ ((bound _).mpr (by simp [e])))
    have ext : ground (env ++ target) call = .ok {call with args := row} := by
      rw [Bindings.ground_iff_lookup] at h ⊢
      exact ⟨h.1, fun p hp => (eq _).trans (h.2 p hp)⟩
    have fit := (Join.compatible_iff_extension known call row env bound).mpr ⟨_,ext⟩
    refine ⟨fit,?_⟩
    have ok : ground next call = .ok {call with args := row} := by
      rw [Bool.and_eq_true] at fit
      exact Join.ground_extension bound fit.1 fit.2
    intro k hk
    rcases List.mem_append.mp hk with hk | hk
    · rw [Bindings.ground_iff_lookup] at h ok
      rw [← List.map_fst_zip (l₂ := row) (Nat.le_of_eq h.1)] at hk
      obtain ⟨p,mem,rfl⟩ := List.mem_map.mp hk
      exact (ok.2 p mem).trans (h.2 p mem).symm
    · exact (same _ hk).trans (prev _ hk)
  · rintro ⟨fit,post⟩
    have ok : ground next call = .ok {call with args := row} := by
      rw [Bool.and_eq_true] at fit
      exact Join.ground_extension bound fit.1 fit.2
    refine ⟨fun k hk => (same _ hk).symm.trans (post k (by simp [hk])),?_⟩
    rw [Bindings.ground_iff_lookup] at ok ⊢
    refine ⟨ok.1,?_⟩
    rintro ⟨k,v⟩ hp
    exact (post k (List.mem_append_left _ (List.of_mem_zip hp).1)).symm.trans (ok.2 _ hp)

private theorem scan_count {known : Names} {env : Env} (bound : Join.Bound known env)
    (target : Env) (input : Input) :
    (Join.scan known input.call.args input.rows env).countP
      (agrees target (input.call.args ++ known)) =
      if agrees target known env then input.rows.countP (reads target input.call) else 0 := by
  rw [Join.scan,List.countP_filterMap]
  have eq : (input.rows.countP fun row => agrees target known env && reads target input.call row) =
      if agrees target known env then input.rows.countP (reads target input.call) else 0 := by
    cases agrees target known env <;> simp
  rw [← eq]
  apply List.countP_congr
  intro row _
  rw [Bool.and_eq_true,extension bound]
  dsimp only
  split <;> simp_all

private theorem joined_count {known : Names} {left : List Env}
    (bound : ∀ env ∈ left, Join.Bound known env) (target : Env) (i : Input) :
    (left.flatMap (Join.scan known i.call.args i.rows)).countP
      (agrees target (i.call.args ++ known)) =
      left.countP (agrees target known) * i.rows.countP (reads target i.call) := by
  induction left with
  | nil => simp
  | cons env left ih =>
    rw [List.flatMap_cons,List.countP_append,scan_count (bound env (by simp)),
      ih (fun e h => bound e (by simp [h])),List.countP_cons,Nat.add_mul]
    cases agrees target known env <;> simp [Nat.add_comm]

private theorem step {work next : Join.Work} {i : Input}
    (ok : work.add i.call.args i.rows = some next) :
    next.known = i.call.args ++ work.known ∧
    next.rows.toList = work.rows.toList.flatMap (Join.scan work.known i.call.args i.rows) := by
  unfold Join.Work.add at ok
  split at ok
  · contradiction
  next h =>
    cases ok
    simp only
    rw [Join.run_eq_scan _ _ _ _ _ work.bound] at h
    dsimp only at h
    split at h
    · cases h; simp
    · contradiction

def Input.accepts (i : Input) (target : Env) :=
  (ground target i.call).toOption.any fun a => i.table.contains a.args

private theorem reads_count (i : Input) (target : Env) :
    i.rows.countP (reads target i.call) = if i.accepts target then 1 else 0 := by
  have distinct : i.rows.Nodup := (Std.HashSet.distinct_toList (m := i.table)).imp
    fun h => beq_eq_false_iff_ne.mp h
  unfold Input.accepts reads ground
  cases h : i.call.args.mapM (value target) with
  | error => simp [Except.toOption, Bind.bind, Except.bind]
  | ok args =>
    have eq : (fun row => (some {i.call with args := args} == some {i.call with args := row})) =
        (fun row => row == args) := by
      funext row
      rw [Bool.eq_iff_iff]
      simp; exact eq_comm
    simp only [Bind.bind, Except.bind, pure, Except.pure, Except.toOption, Option.any_some]
    rw [eq,← List.count_eq_countP,distinct.count]
    simp [Input.rows,Std.HashSet.contains_iff_mem]

/-- Distinct input rows give at most one route to each target, even if
    the calls bind overlapping roles in different orders. -/
private theorem run_count {work result : Join.Work} {inputs : List Input}
    (ok : run work inputs = some result) (target : Env) :
    result.rows.toList.countP (agrees target result.known) =
      if inputs.all (·.accepts target) then work.rows.toList.countP (agrees target work.known) else 0 := by
  induction inputs generalizing work with
  | nil => simp [run] at ok; subst work; simp
  | cons i rest ih =>
    rw [run] at ok
    cases h : work.add i.call.args i.rows with
    | none => simp [h] at ok
    | some next =>
      simp only [h,Bind.bind,Option.bind] at ok
      obtain ⟨keys,rows⟩ := step (i := i) h
      rw [ih ok,keys,rows,joined_count work.bound,
        reads_count]
      cases ha : i.accepts target <;> simp [ha]

private theorem normalized {cs : Order.Columns} {target : Env}
    (keys : (cs.map Prod.fst).Nodup) (mem : target ∈ product cs) (env : Env) :
    Order.normalize cs env = some target ↔ agrees target (cs.map Prod.fst) env := by
  induction cs generalizing target with
  | nil => simp [product] at mem; simp [mem,Order.normalize,agrees]
  | cons c cs ih =>
    obtain ⟨k,xs⟩ := c
    simp only [List.map_cons,List.nodup_cons] at keys
    rw [product] at mem
    obtain ⟨x,hx,hmem⟩ := List.mem_flatMap.mp mem
    obtain ⟨tail,ht,rfl⟩ := List.mem_map.mp hmem
    have tailEq : agrees ((k,x)::tail) (cs.map Prod.fst) env =
        agrees tail (cs.map Prod.fst) env := by
      rw [Bool.eq_iff_iff]
      simp only [agrees,List.all_eq_true]
      apply forall_congr'
      intro y
      apply forall_congr'
      intro hy
      have ne : y ≠ k := by rintro rfl; exact keys.1 hy
      simp [List.lookup_cons,beq_eq_false_iff_ne.mpr ne]
    have step : Order.normalize ((k,xs)::cs) env = (do
        let v ← env.lookup k
        guard (xs.contains v)
        return (k,v) :: (← Order.normalize cs env)) := by
      simp only [Order.normalize,List.mapM_cons,bind_assoc,pure_bind]
    rw [step,List.map_cons,agrees,List.all_cons]
    change _ ↔ ((_ && agrees ((k,x)::tail) (cs.map Prod.fst) env) = true)
    rw [tailEq,Bool.and_eq_true,← ih keys.2 ht]
    cases h : env.lookup k with
    | none => simp
    | some v =>
      by_cases e : v = x
      · subst v; cases Order.normalize cs env <;> simp [hx,guard]
      · by_cases hv : v ∈ xs <;> cases Order.normalize cs env <;> simp [hv,guard,failure,e]

private theorem projected_count {cs : Order.Columns} {rows picked : List Env}
    (valid : rows.mapM (Order.normalize cs) = some picked)
    (keys : (cs.map Prod.fst).Nodup) (nd : Order.Distinct cs) (target : Env) :
    picked.count target = if target ∈ product cs then
      rows.countP (agrees target (cs.map Prod.fst)) else 0 := by
  induction rows generalizing picked with
  | nil => simp at valid; subst picked; simp
  | cons env rest ih =>
    rw [List.mapM_cons] at valid
    cases h : Order.normalize cs env <;> cases ht : rest.mapM (Order.normalize cs) <;>
      simp [h,ht] at valid
    subst picked
    rw [List.count_cons,List.countP_cons,ih ht]
    split
    next hm =>
      simp [← normalized keys hm,h]
    next hm =>
      have diff : ∀ row, Order.normalize cs env = some row → row ≠ target := by
        rintro _ ok rfl
        exact hm (Order.normalize_mem nd ok)
      simp [diff _ h]

def roles (inputs : List Input) := inputs.flatMap (·.call.args)

private theorem run_keys {work result : Join.Work} {inputs : List Input}
    (ok : run work inputs = some result) (k : String) :
    k ∈ result.known ↔ k ∈ roles inputs ∨ k ∈ work.known := by
  induction inputs generalizing work with
  | nil => simp [run] at ok; subst work; simp [roles]
  | cons i rest ih =>
    rw [run] at ok
    cases h : work.add i.call.args i.rows with
    | none => simp [h] at ok
    | some next =>
      simp only [h,Bind.bind,Option.bind] at ok
      rw [ih ok,(step (i := i) h).1]
      simp only [roles,List.flatMap_cons,List.mem_append]
      grind

def enumerate (cs : Order.Columns) (inputs : List Input) : Option (List Env) := do
  let work ← run Join.start inputs
  Order.restore cs work.rows.toList

/-- Each declared coordinate is bound. A successful sequence of joins
    followed by restoration is exactly a filter on the original product. -/
theorem enumerate_eq_filter (cs : Order.Columns) (inputs : List Input)
    (nd : Order.Distinct cs) (keys : (cs.map Prod.fst).Nodup)
    (scope : ∀ k, k ∈ roles inputs ↔ k ∈ cs.map Prod.fst)
    {out : List Env}
    (ok : enumerate cs inputs = some out) :
    out = (product cs).filter fun env => inputs.all (·.accepts env) := by
  unfold enumerate at ok
  cases h : run Join.start inputs with
  | none => simp [h] at ok
  | some work =>
    simp only [h,Bind.bind,Option.bind] at ok
    obtain ⟨picked,valid,_⟩ := Order.restore_spec cs nd _ _ ok
    have perm : picked.Perm ((product cs).filter fun env => inputs.all (·.accepts env)) := by
      rw [List.perm_iff_count]
      intro target
      have rolesEq : agrees target (cs.map Prod.fst) = agrees target work.known := by
        funext env
        have same (k) : k ∈ work.known ↔ k ∈ cs.map Prod.fst := by
          simpa [Join.start] using (run_keys h k).trans (by simp [Join.start,scope])
        rw [Bool.eq_iff_iff]
        simp only [agrees,List.all_eq_true,same]
      rw [projected_count valid keys nd,rolesEq,run_count h]
      rw [List.Nodup.count ((Order.product_distinct cs nd).filter _)]
      by_cases mem : target ∈ product cs <;> simp [Join.start,agrees,mem]
    exact Option.some.inj (ok.symm.trans (Order.restore_eq_filter _ nd _ _ _ valid perm))

/-- Each variable outside the positive premises ranges over its entire
    domain. The unary tables are local to this enumeration. -/
private def column (c : String × Names) : Input :=
  ⟨⟨c.1,[c.1]⟩,Std.HashSet.ofList (c.2.map fun v => [v])⟩

private def smaller (a b : Input) := decide (a.table.size ≤ b.table.size)

private def supplement (cs : Order.Columns) (inputs : List Input) : List Input :=
  let covered := roles inputs
  (cs.filter fun c => !covered.contains c.1).map column

def candidates (cs : Order.Columns) (inputs : List Input) :=
  enumerate cs (inputs.mergeSort smaller ++ supplement cs inputs)

private theorem supports_column {cs : Order.Columns} {env : Env}
    (keys : (cs.map Prod.fst).Nodup) (mem : env ∈ product cs) (c) (hc : c ∈ cs) :
    (column c).accepts env := by
  have value : ∃ v ∈ c.2, env.lookup c.1 = some v := by
    induction cs generalizing env with
    | nil => simp at hc
    | cons p cs ih =>
      obtain ⟨k,xs⟩ := p
      simp only [List.map_cons,List.nodup_cons] at keys
      rw [product] at mem
      obtain ⟨x,hx,h⟩ := List.mem_flatMap.mp mem
      obtain ⟨tail,ht,rfl⟩ := List.mem_map.mp h
      rcases List.mem_cons.mp hc with rfl | hc
      · exact ⟨x,hx,by simp⟩
      · have ne : c.1 ≠ k := fun eq => keys.1 (List.mem_map.mpr ⟨c,hc,eq⟩)
        simpa [List.lookup_cons,beq_eq_false_iff_ne.mpr ne] using ih keys.2 ht hc
  obtain ⟨v,hv,eq⟩ := value
  have hit : ground env (column c).call = .ok {(column c).call with args := [v]} := by
    rw [Bindings.ground_iff_lookup]
    simp [column,eq]
  rw [Input.accepts,hit]
  simp [Except.toOption,column,hv]

/-- The actual size-based join order and added domain columns are
    unobservable on success. Each input shares its set with the guard evaluator. -/
theorem candidates_eq_filter (cs : Order.Columns) (inputs : List Input)
    (nd : Order.Distinct cs) (keys : (cs.map Prod.fst).Nodup)
    (scope : ∀ k ∈ roles inputs, k ∈ cs.map Prod.fst)
    {out : List Env}
    (ok : candidates cs inputs = some out) :
    out = (product cs).filter fun env => inputs.all (·.accepts env) := by
  have perm := List.mergeSort_perm inputs smaller
  have extra (i) (hi : i ∈ supplement cs inputs) : ∃ c ∈ cs, column c = i := by
    obtain ⟨c,h,rfl⟩ := List.mem_map.mp hi
    exact ⟨c,(List.mem_filter.mp h).1,rfl⟩
  have bound (k : String) :
      k ∈ roles (inputs.mergeSort smaller ++ supplement cs inputs) ↔ k ∈ cs.map Prod.fst := by
    rw [roles,List.mem_flatMap]
    constructor
    · rintro ⟨i,hi,mem⟩
      rcases List.mem_append.mp hi with old | new
      · exact scope k (List.mem_flatMap.mpr ⟨i,perm.mem_iff.mp old,mem⟩)
      · obtain ⟨c,hc,rfl⟩ := extra i new
        simp [column] at mem
        exact List.mem_map.mpr ⟨c,hc,mem.symm⟩
    · intro mem
      by_cases already : k ∈ roles inputs
      · obtain ⟨i,hi,hk⟩ := List.mem_flatMap.mp already
        exact ⟨i,List.mem_append_left _ (perm.mem_iff.mpr hi),hk⟩
      · obtain ⟨c,hc,rfl⟩ := List.mem_map.mp mem
        refine ⟨column c,List.mem_append_right _ ?_,by simp [column]⟩
        exact List.mem_map.mpr ⟨c,List.mem_filter.mpr ⟨hc,by simp [already]⟩,rfl⟩
  rw [enumerate_eq_filter _ _ nd keys bound ok]
  apply List.filter_congr
  intro env mem
  rw [List.all_append,perm.all_eq]
  have all : (supplement cs inputs).all (·.accepts env) := by
    apply List.all_eq_true.mpr
    intro i hi
    obtain ⟨c,hc,rfl⟩ := extra i hi
    exact supports_column keys mem _ hc
  simp [all]

end Law.Indexed.Plan
