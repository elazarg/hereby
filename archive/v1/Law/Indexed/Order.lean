import Law.Relations
import Std.Data.HashMap.Lemmas

/-! Restore the reference product's binding and witness order after joins.
    The mixed-radix position is computed without constructing the product. -/
namespace Law.Indexed.Order
open Law.Rel

abbrev Columns := List (String × Names)

def columns (domain : String → Option Names) (roles : Names) : Option Columns :=
  roles.mapM fun k => do return (k,← domain k)

theorem nodup_eraseDups [BEq α] [LawfulBEq α] (xs : List α) : xs.eraseDups.Nodup := by
  suffices ∀ (acc : List α), acc.Nodup → (List.eraseDupsBy.loop (· == ·) xs acc).Nodup from
    this [] (by simp)
  induction xs with
  | nil =>
    intro acc h
    rw [List.eraseDupsBy.loop,List.Nodup,List.pairwise_reverse]
    exact h.imp fun ne => Ne.symm ne
  | cons x xs ih =>
    intro acc h
    rw [List.eraseDupsBy.loop]
    cases e : acc.any (x == ·) with
    | true => exact ih _ h
    | false =>
      apply ih
      refine List.nodup_cons.mpr ⟨?_,h⟩
      intro hx
      have yes : acc.any (x == ·) := List.any_eq_true.mpr ⟨x,hx,by simp⟩
      simp [yes] at e

theorem column_keys {domain : String → Option Names} {cs : Columns} {roles : Names}
    (ok : columns domain roles = some cs) : cs.map Prod.fst = roles := by
  unfold columns at ok
  induction roles generalizing cs with
  | nil => simp at ok; simp [ok]
  | cons x xs ih =>
    rw [List.mapM_cons] at ok
    cases h : domain x <;>
      cases ht : xs.mapM (fun k => do return (k,← domain k)) <;>
      simp only [ht,h] at ok <;> simp at ok
    subst cs
    simp [ih ht]

private structure Column where
  role : String
  stride : Nat
  positions : Std.HashMap String Nat

/-- One step in this coordinate skips a complete product of later domains. -/
private def compile : Columns → Nat × List Column
  | [] => (1,[])
  | (k,xs) :: rest =>
    let (width,tail) := compile rest
    (xs.length * width,⟨k,width,Std.HashMap.ofList xs.zipIdx⟩ :: tail)

private def score (env : Env) : List Column → Option (Nat × Env)
  | [] => some (0,[])
  | c :: cs => do
    let v ← env.lookup c.role
    let i ← c.positions[v]?
    let (j,row) ← score env cs
    return (i*c.stride+j,(c.role,v)::row)

private def byRank (a b : Nat × Env) := decide (a.1 ≤ b.1)

def restore (columns : Columns) (rows : List Env) : Option (List Env) := do
  let plan := (compile columns).2
  let ranked ← rows.mapM fun env => score env plan
  return (ranked.mergeSort byRank).map Prod.snd

/-- A specification independent of ranking and hash tables. -/
def normalize (columns : Columns) (env : Env) : Option Env :=
  columns.mapM fun (k,xs) => do
    let v ← env.lookup k
    guard (xs.contains v)
    return (k,v)

/-- Input validation checks each domain for repeated values. Two roles
    may have identical domains, and their values may coincide. -/
def Distinct (columns : Columns) := ∀ c ∈ columns, c.2.Nodup

private theorem positions (xs : Names) (nd : xs.Nodup) (v : String) :
    (Std.HashMap.ofList xs.zipIdx)[v]? =
      if xs.contains v then some (xs.idxOf v) else none := by
  split
  next mem =>
    apply Std.HashMap.getElem?_ofList_of_mem (k := v) (by simp)
    · have h : (xs.zipIdx.map Prod.fst).Nodup := by simpa
      rw [List.Nodup,List.pairwise_map] at h
      exact h.imp fun {a b} ne => beq_eq_false_iff_ne.mpr ne
    · have h := List.idxOf_lt_length_of_mem (List.contains_iff_mem.mp mem)
      have hi : xs.idxOf v < xs.zipIdx.length := by simpa
      simpa [List.getElem_zipIdx,List.getElem_idxOf h] using List.getElem_mem hi
  next missing =>
    apply Std.HashMap.getElem?_ofList_of_contains_eq_false
    simpa using missing

/-- Cardinality of a product without enumerating the bindings. -/
def width : Columns → Nat
  | [] => 1
  | c :: cs => c.2.length * width cs

theorem width_eq (cs : Columns) : width cs = (product cs).length := by
  induction cs with
  | nil => rfl
  | cons c cs ih =>
    obtain ⟨k,xs⟩ := c
    simp only [width,product,ih]
    induction xs with
    | nil => simp
    | cons x xs step =>
      rw [List.flatMap_cons,List.length_append,List.length_map,← step]
      simp [Nat.succ_mul,Nat.add_comm]

private theorem size_eq (columns : Columns) :
    (compile columns).1 = (product columns).length := by
  rw [← width_eq]
  induction columns with
  | nil => rfl
  | cons c cs ih => simp [compile,width,ih]

theorem product_distinct (cs : Columns) (nd : Distinct cs) :
    (product cs).Nodup := by
  induction cs with
  | nil => simp [product]
  | cons c cs ih =>
    obtain ⟨k,xs⟩ := c
    have tail := ih (fun a h => nd a (by simp [h]))
    have head : xs.Nodup := nd (k,xs) (by simp)
    rw [product, List.Nodup, List.pairwise_flatMap]
    constructor
    · intro x _
      rw [List.pairwise_map]
      exact tail.imp fun {a b} ne eq => ne (List.cons.inj eq).2
    · apply head.imp
      intro x y ne a ha b hb
      obtain ⟨_,_,rfl⟩ := List.mem_map.mp ha
      obtain ⟨_,_,rfl⟩ := List.mem_map.mp hb
      intro eq
      exact ne (congrArg Prod.snd (List.cons.inj eq).1)

/-- Locate a row inside a block of equal-width suffixes. -/
private theorem at_position (k : String) (xs : Names) (rest : List Env)
    {i j : Nat} {v : String} {row : Env} (hv : xs[i]? = some v) (hr : rest[j]? = some row) :
    (xs.flatMap fun x => rest.map ((k,x) :: ·))[i*rest.length+j]? = some ((k,v)::row) := by
  induction xs generalizing i with
  | nil => simp at hv
  | cons x xs ih =>
    rw [List.flatMap_cons]
    cases i with
    | zero =>
      simp at hv
      subst x
      have h := (List.getElem?_eq_some_iff.mp hr).choose
      rw [Nat.zero_mul,Nat.zero_add,List.getElem?_append_left (by simpa using h),
        List.getElem?_map, hr]
      rfl
    | succ i =>
      rw [Nat.succ_mul,List.getElem?_append_right (by simp; omega),List.length_map]
      rw [show i * rest.length + rest.length + j - rest.length = i * rest.length + j by omega]
      exact ih (by simpa using hv)

private theorem score_spec (columns : Columns) (nd : Distinct columns) (env : Env) :
    score env (compile columns).2 =
      (normalize columns env).map (fun row => ((product columns).idxOf row,row)) ∧
    ∀ row, normalize columns env = some row → row ∈ product columns := by
  induction columns with
  | nil => simp [normalize,compile,score,product]
  | cons c cs ih =>
    obtain ⟨k,xs⟩ := c
    have head : xs.Nodup := nd (k,xs) (by simp)
    have tail : Distinct cs := fun a h => nd a (by simp [h])
    obtain ⟨rank,mem⟩ := ih tail
    have step : normalize ((k,xs)::cs) env = (do
        let v ← env.lookup k
        guard (xs.contains v)
        return (k,v) :: (← normalize cs env)) := by
      simp only [normalize,List.mapM_cons,bind_assoc,pure_bind]
    rw [step]
    simp only [compile,score,size_eq,rank]
    cases h : env.lookup k with
    | none => simp
    | some v =>
      by_cases hv : xs.contains v
      · cases hr : normalize cs env with
        | none => simp [positions xs head]
        | some row =>
          have h₁ := List.idxOf_lt_length_of_mem (List.contains_iff_mem.mp hv)
          have h₂ := List.idxOf_lt_length_of_mem (mem _ hr)
          have pos : (product ((k,xs)::cs))[xs.idxOf v * (product cs).length +
              (product cs).idxOf row]? = some ((k,v)::row) := by
            rw [product]
            exact at_position k xs (product cs)
              (List.getElem?_eq_some_iff.mpr ⟨h₁,List.getElem_idxOf h₁⟩)
              (List.getElem?_eq_some_iff.mpr ⟨h₂,List.getElem_idxOf h₂⟩)
          obtain ⟨hi,eq⟩ := List.getElem?_eq_some_iff.mp pos
          have atRank := (product_distinct _ nd).idxOf_getElem _ hi
          have occurs := List.getElem_mem hi
          rw [eq] at atRank occurs
          simp [positions xs head,List.contains_iff_mem.mp hv,guard,atRank,occurs]
      · simp [positions xs head,guard, failure,mt List.contains_iff_mem.mpr hv]

/-- A successful projection always gives an actual element of the product. -/
theorem normalize_mem {cs : Columns} (nd : Distinct cs) {env row : Env}
    (ok : normalize cs env = some row) : row ∈ product cs :=
  (score_spec cs nd env).2 _ ok

/-- A partial binding can still lead to this complete assignment. -/
def agrees (target : Env) (keys : Names) (env : Env) : Bool :=
  keys.all fun k => env.lookup k == target.lookup k

theorem normalized_iff {cs : Order.Columns} {target : Env}
    (keys : (cs.map Prod.fst).Nodup) (mem : target ∈ product cs) (env : Env) :
    normalize cs env = some target ↔ agrees target (cs.map Prod.fst) env := by
  induction cs generalizing target with
  | nil => simp [product] at mem; simp [mem,normalize,agrees]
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
    have step : normalize ((k,xs)::cs) env = (do
        let v ← env.lookup k
        guard (xs.contains v)
        return (k,v) :: (← normalize cs env)) := by
      simp only [normalize,List.mapM_cons,bind_assoc,pure_bind]
    rw [step,List.map_cons,agrees,List.all_cons]
    change _ ↔ ((_ && agrees ((k,x)::tail) (cs.map Prod.fst) env) = true)
    rw [tailEq,Bool.and_eq_true,← ih keys.2 ht]
    cases h : env.lookup k with
    | none => simp
    | some v =>
      by_cases e : v = x
      · subst v; cases normalize cs env <;> simp [hx,guard]
      · by_cases hv : v ∈ xs <;> cases normalize cs env <;> simp [hv,guard,failure,e]

theorem product_value {cs : Columns} {env : Env}
    (keys : (cs.map Prod.fst).Nodup) (mem : env ∈ product cs) (c) (hc : c ∈ cs) :
    ∃ v ∈ c.2, env.lookup c.1 = some v := by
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

private def tag (cs : Columns) (row : Env) := ((product cs).idxOf row,row)

private theorem scores (cs : Columns) (nd : Distinct cs) (rows : List Env) :
    (rows.mapM fun env => score env (compile cs).2) =
      (rows.mapM (normalize cs)).map (·.map (tag cs)) := by
  induction rows with
  | nil => rfl
  | cons env rows ih =>
    rw [List.mapM_cons,List.mapM_cons,ih,(score_spec cs nd env).1]
    cases normalize cs env <;> cases rows.mapM (normalize cs) <;> rfl

private theorem sorted (cs : Columns) (picked : List Env) :
    let ranked := (picked.map (tag cs)).mergeSort byRank
    (ranked.map Prod.snd).Perm picked ∧
    (ranked.map Prod.snd).Pairwise (fun a b => (product cs).idxOf a ≤ (product cs).idxOf b) := by
  have perm := List.mergeSort_perm (picked.map (tag cs)) byRank
  have ordered := List.pairwise_mergeSort (le := byRank)
    (by simp only [byRank,decide_eq_true_eq]; intros; omega)
    (by simp only [byRank,Bool.or_eq_true,decide_eq_true_eq]; intros; omega)
    (picked.map (tag cs))
  constructor
  · simpa [List.map_map, Function.comp_def,tag] using perm.map Prod.snd
  · rw [List.pairwise_map]
    apply ordered.imp_of_mem
    intro a b ha hb h
    obtain ⟨x,_,rfl⟩ := List.mem_map.mp (perm.mem_iff.mp ha)
    obtain ⟨y,_,rfl⟩ := List.mem_map.mp (perm.mem_iff.mp hb)
    exact of_decide_eq_true h

/-- A successful sort preserves all occurrences, even for duplicate inputs,
    and orders the normalized bindings by their actual product positions. -/
theorem restore_spec (cs : Columns) (nd : Distinct cs) (rows result : List Env)
    (ok : restore cs rows = some result) :
    ∃ picked, rows.mapM (normalize cs) = some picked ∧ result.Perm picked ∧
      result.Pairwise (fun a b => (product cs).idxOf a ≤ (product cs).idxOf b) := by
  dsimp only [restore] at ok
  rw [scores cs nd] at ok
  cases h : rows.mapM (normalize cs) with
  | none => simp [h] at ok
  | some picked =>
    simp [h] at ok
    subst result
    exact ⟨picked,rfl,sorted cs picked⟩

/-- For any candidate selection, if the joins provide its bindings with
    the right multiplicities in *any* order, restoration gives exactly
    the reference product filtered to those candidates. -/
theorem restore_eq_filter (cs : Columns) (nd : Distinct cs) (rows picked : List Env)
    (keep : Env → Bool) (valid : rows.mapM (normalize cs) = some picked)
    (selected : picked.Perm ((product cs).filter keep)) :
    restore cs rows = some ((product cs).filter keep) := by
  let full := product cs
  let before := fun a b => full.idxOf a ≤ full.idxOf b
  have order : full.Pairwise before := by
    rw [List.pairwise_iff_getElem]
    intro i j hi hj lt
    have nodup : full.Nodup := product_distinct cs nd
    unfold before
    rw [nodup.idxOf_getElem i hi, nodup.idxOf_getElem j hj]
    exact Nat.le_of_lt lt
  obtain ⟨perm,sortedRows⟩ := sorted cs picked
  have both := perm.trans selected
  have eq := List.Perm.eq_of_pairwise (le := before) (by
    intro a b ha hb le ge
    have ma : a ∈ full := (List.mem_filter.mp (both.mem_iff.mp ha)).1
    have mb : b ∈ full := (List.mem_filter.mp hb).1
    have ia := List.getElem_idxOf (List.idxOf_lt_length_of_mem ma)
    have ib := List.getElem_idxOf (List.idxOf_lt_length_of_mem mb)
    have pos : full.idxOf a = full.idxOf b := Nat.le_antisymm le ge
    have ha' : full[full.idxOf a]? = some a :=
      List.getElem?_eq_some_iff.mpr ⟨_,ia⟩
    have hb' : full[full.idxOf b]? = some b :=
      List.getElem?_eq_some_iff.mpr ⟨_,ib⟩
    rw [pos,hb'] at ha'
    exact (Option.some.inj ha').symm)
    sortedRows (order.filter keep) both
  dsimp only [restore]
  rw [scores cs nd,valid]
  exact congrArg some eq

end Law.Indexed.Order
