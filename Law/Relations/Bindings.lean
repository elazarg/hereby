import Law.Relations

/-! Restrictions on a finite product of role domains. A pattern fixes
    some coordinates. A list of patterns denotes their union. -/
namespace Law.Rel.Bindings

def accepts (fixed : Env) (item : String × String) : Bool :=
  match fixed.lookup item.1 with
  | none => true
  | some v => v == item.2

def agrees (fixed row : Env) := row.all (accepts fixed)

/-- Eliminate disallowed prefixes before generating any of their witnesses.
    Visiting the domain once per prefix preserves reference order even when
    witnesses and result roles alternate. Overlapping patterns never add hits. -/
def restrict : List (String × Names) → List Env → List Env
  | [], choices => if choices.isEmpty then [] else [[]]
  | (k,xs) :: more, choices =>
    if choices.isEmpty then [] else
    if choices.all (fun fixed => (fixed.lookup k).isNone) then
      let rest := restrict more choices
      xs.flatMap fun x => rest.map ((k,x) :: ·)
    else xs.flatMap fun x =>
      let rest := restrict more (choices.filter fun fixed => accepts fixed (k,x))
      rest.map ((k,x) :: ·)

theorem restrict_eq_filter (columns : List (String × Names)) (choices : List Env) :
    restrict columns choices = (product columns).filter (fun row => choices.any (agrees · row)) := by
  induction columns generalizing choices with
  | nil => cases choices <;> simp [restrict, product, agrees]
  | cons col more ih =>
    obtain ⟨k,xs⟩ := col
    cases choices with
    | nil => simp [restrict]
    | cons c cs =>
      rw [restrict, product, List.filter_flatMap]
      simp only [List.isEmpty_cons, Bool.false_eq_true, ↓reduceIte]
      split
      · next h =>
        have all (x : String) :
            (c :: cs).filter (fun p => accepts p (k,x)) = c :: cs := by
          apply List.filter_eq_self.mpr
          intro p hp
          have e := List.all_eq_true.mp h p hp
          simp [accepts,Option.isNone_iff_eq_none.mp e]
        congr 1
        funext x
        conv => lhs; rw [← all x]
        simp only [List.filter_map, ih, List.any_filter, agrees, Function.comp_def, List.all_cons]
      · simp only [List.filter_map, ih, List.any_filter, agrees, Function.comp_def, List.all_cons]

/-- A repeated argument requires equal values in its positions. -/
def fits (args row : Names) : Bool :=
  let pairs := args.zip row
  args.length == row.length && agrees pairs pairs

private theorem lookup_pairs (pairs : Env) (k v : String) (h : (k,v) ∈ pairs) :
    ∃ w, pairs.lookup k = some w ∧ (k,w) ∈ pairs := by
  cases he : pairs.lookup k with
  | none => simpa using List.lookup_eq_none_iff.mp he _ h
  | some w =>
    obtain ⟨left,right,rfl,_⟩ := List.lookup_eq_some_iff.mp he
    exact ⟨w,rfl,by simp⟩

private theorem consistent (pairs : Env) :
    agrees pairs pairs = true ↔ ∃ env : Env, ∀ p ∈ pairs, env.lookup p.1 = some p.2 := by
  rw [agrees, List.all_eq_true]
  constructor
  · intro h
    refine ⟨pairs, ?_⟩
    rintro ⟨k,v⟩ hp
    obtain ⟨w,hw,_⟩ := lookup_pairs pairs k v hp
    simpa [accepts, hw] using h _ hp
  · rintro ⟨env,h⟩ ⟨k,v⟩ hp
    obtain ⟨w,hw,hm⟩ := lookup_pairs pairs k v hp
    have e : some w = some v := (h _ hm).symm.trans (h _ hp)
    simp [accepts,hw,Option.some.inj e]

private theorem read_args (env : Env) (args row : Names) :
    args.mapM (value env) = .ok row ↔
      args.length = row.length ∧ ∀ p ∈ args.zip row, env.lookup p.1 = some p.2 := by
  induction args generalizing row with
  | nil => cases row <;> simp [pure, Except.pure]
  | cons k ks ih =>
    cases row with
    | nil =>
      rw [List.mapM_cons]
      cases h : value env k <;> cases ht : ks.mapM (value env) <;>
        simp [Bind.bind, Except.bind, pure, Except.pure]
    | cons x xs =>
      rw [List.mapM_cons]
      cases h : env.lookup k <;> cases ht : ks.mapM (value env) <;>
        simp [value,needSome,h,Bind.bind,Except.bind,pure,Except.pure] <;>
        specialize ih xs <;> rw [ht] at ih <;> grind

/-- Grounding requires the supplied value at each argument position.
    The same slot may occur in more than one position. -/
theorem ground_iff_lookup (call : Atom) (row : Names) (env : Env) :
    ground env call = .ok {call with args := row} ↔
      call.args.length = row.length ∧ ∀ p ∈ call.args.zip row, env.lookup p.1 = some p.2 := by
  rw [← read_args]
  unfold ground
  cases h : call.args.mapM (value env) <;> simp [Bind.bind,Except.bind,pure,Except.pure]

/-- The index discards a row at this check exactly when no binding can
    read it through the call, even before imposing the role domains. -/
theorem fits_iff_ground (call : Atom) (row : Names) :
    fits call.args row = true ↔ ∃ env, ground env call = .ok {call with args := row} := by
  simp only [fits, Bool.and_eq_true, beq_iff_eq, consistent, ground_iff_lookup]
  grind

private theorem key_lookup {env : Env} (keys : (env.map Prod.fst).Nodup)
    {k v : String} (mem : (k,v) ∈ env) : env.lookup k = some v := by
  induction env with
  | nil => simp at mem
  | cons p rest ih =>
    obtain ⟨x,y⟩ := p
    simp only [List.map_cons,List.nodup_cons] at keys
    rcases List.mem_cons.mp mem with h | h
    · cases h
      simp
    · have ne : k ≠ x := fun e => keys.1 (List.mem_map.mpr ⟨_,h,e⟩)
      simp [List.lookup_cons, beq_eq_false_iff_ne.mpr ne, ih keys.2 h]

private theorem product_keys {columns : List (String × Names)} {env : Env}
    (mem : env ∈ product columns) : env.map Prod.fst = columns.map Prod.fst := by
  induction columns generalizing env with
  | nil => simp [product] at mem; simp [mem]
  | cons col columns ih =>
    obtain ⟨k,xs⟩ := col
    rw [product] at mem
    obtain ⟨x,_,h⟩ := List.mem_flatMap.mp mem
    obtain ⟨rest,hs,rfl⟩ := List.mem_map.mp h
    simp [ih hs]

private theorem agrees_head {env : Env} {head : Atom} {row : Names}
    (keys : (env.map Prod.fst).Nodup) (slots : head.args.Nodup)
    (scope : ∀ k ∈ head.args, k ∈ env.map Prod.fst) (arity : head.args.length = row.length) :
    agrees (head.args.zip row) env = true ↔ ground env head = .ok {head with args := row} := by
  rw [agrees, List.all_eq_true, ground_iff_lookup]
  constructor
  · intro h
    refine ⟨arity,?_⟩
    rintro ⟨k,v⟩ mem
    have unique : ((head.args.zip row).map Prod.fst).Nodup := by
      rwa [List.map_fst_zip (Nat.le_of_eq arity)]
    have hv := key_lookup unique mem
    obtain ⟨⟨x,y⟩,hm,eq⟩ := List.mem_map.mp (scope k (List.of_mem_zip mem).1)
    change x = k at eq
    subst x
    have he : v = y := by simpa [accepts,hv] using h _ hm
    exact (key_lookup keys hm).trans (congrArg some he.symm)
  · rintro ⟨_,h⟩ ⟨k,v⟩ mem
    have hv := key_lookup keys mem
    cases e : (head.args.zip row).lookup k with
    | none => simp [accepts,e]
    | some x =>
      obtain ⟨left,right,eq,_⟩ := List.lookup_eq_some_iff.mp e
      have hx := h (k,x) (by rw [eq]; simp)
      have : some x = some v := hx.symm.trans hv
      simp [accepts,e,Option.some.inj this]

/-- With the checked head and column invariants, restricting before
    binding gives exactly the reference list filtered on ground results. -/
theorem restrict_heads (columns : List (String × Names)) (head : Atom) (targets : List Names)
    (keys : (columns.map Prod.fst).Nodup) (slots : head.args.Nodup)
    (scope : ∀ k ∈ head.args, k ∈ columns.map Prod.fst)
    (arity : ∀ row ∈ targets, head.args.length = row.length) :
    restrict columns (targets.map (head.args.zip ·)) =
      (product columns).filter (fun env =>
        targets.any fun row => (ground env head).toOption == some {head with args := row}) := by
  rw [restrict_eq_filter]
  apply List.filter_congr
  intro env mem
  have eq := product_keys mem
  rw [← eq] at keys scope
  rw [Bool.eq_iff_iff]
  simp only [List.any_map, Function.comp_def, List.any_eq_true, beq_iff_eq]
  apply exists_congr
  intro row
  apply and_congr_right
  intro h
  rw [agrees_head keys slots scope (arity _ h)]
  cases ground env head <;> simp [Except.toOption]

end Law.Rel.Bindings
