import Law.Program

/-! An index from each read to its latest preceding write. A slice can then
    visit the writes that it keeps, whatever else the program contains. The
    result is the slice of the backwards scan, so its cost and contents do
    not depend on where unrelated computations were placed. -/
namespace Law.Program
variable {K : Type} [DecidableEq K] [Hashable K]

/-- `j` holds the last write to `k` among the first `n` instructions. -/
private def Latest (code : Array (Assignment K)) (n : Nat) (k : K) (j : Nat) : Prop :=
  j < n ∧ (∃ s, code[j]? = some s ∧ s.target = k) ∧
    ∀ i s, j < i → i < n → code[i]? = some s → s.target ≠ k

/-- The indexed part of a program. The rest is indexed on demand, since
    most programs are never sliced here. -/
structure Trace (code : Array (Assignment K)) where
  private mk ::
  private last : Std.HashMap K Nat
  private reads : Array (List Nat)
  private bound : reads.size ≤ code.size
  private last_ok : ∀ k j, Latest code reads.size k j → last[k]? = some j
  private reads_ok : ∀ i s, i < reads.size → code[i]? = some s →
    ∀ k ∈ s.value.vars, ∀ j, Latest code i k j → j ∈ reads.getD i []

namespace Trace
variable {code : Array (Assignment K)}

def empty : Trace code :=
  ⟨∅,#[],Nat.zero_le _,fun _ _ h => absurd h.1 (Nat.not_lt_zero _),
    fun _ _ h => absurd h (Nat.not_lt_zero _)⟩

instance : Inhabited (Trace code) := ⟨empty⟩

omit [DecidableEq K] [Hashable K] in
private theorem latest_congr {more : Array (Assignment K)} {n : Nat} {k : K} {j : Nat}
    (same : ∀ i < n, more[i]? = code[i]?) (h : Latest more n k j) : Latest code n k j := by
  obtain ⟨lt,⟨s,hs,eq⟩,after⟩ := h
  exact ⟨lt,⟨s,same j lt ▸ hs,eq⟩,fun i s lo hi hs => after i s lo hi (same i hi ▸ hs)⟩

/-- Later instructions do not change the index of the earlier ones. -/
@[inline] def extend (t : Trace code) (more : Array (Assignment K)) : Trace (code ++ more) :=
  have same : ∀ i < code.size, (code ++ more)[i]? = code[i]? :=
    fun _ h => Array.getElem?_append_left h
  ⟨t.last,t.reads,by have := t.bound; simp; omega,
    fun k j h => t.last_ok k j (latest_congr (fun i hi => same i (Nat.lt_of_lt_of_le hi t.bound)) h),
    fun i s hi hs k hk j h => t.reads_ok i s hi (same i (Nat.lt_of_lt_of_le hi t.bound) ▸ hs) k hk j
      (latest_congr (fun n hn => same n (Nat.lt_of_lt_of_le (Nat.lt_trans hn hi) t.bound)) h)⟩

private def push (t : Trace code) (h : t.reads.size < code.size) : Trace code :=
  let ⟨last,reads,bound,last_ok,reads_ok⟩ := t
  have h : reads.size < code.size := h
  let s := code[reads.size]
  let n := reads.size
  -- Read the index before updating it, so that both are updated in place.
  let sources := s.value.vars.filterMap (last[·]?)
  ⟨last.insert s.target n,reads.push sources,
    by simp; omega,
    by
      intro k j hj
      obtain ⟨lt,⟨a,ha,eq⟩,after⟩ := hj
      simp only [Array.size_push] at lt after
      rw [Std.HashMap.getElem?_insert]
      by_cases hk : s.target = k
      · have : j = reads.size := by
          by_cases e : j = reads.size
          · exact e
          · exact absurd hk (after reads.size s (by omega) (by omega) (by simp [s,h]))
        simp [hk,this,n]
      · have ne : j ≠ reads.size := by
          intro e
          subst e
          simp [h] at ha
          exact hk (by simpa [s,ha] using eq)
        simp only [beq_iff_eq,hk,↓reduceIte]
        exact last_ok k j ⟨by omega,⟨a,ha,eq⟩,fun i b lo hi => after i b lo (by omega)⟩,
    by
      intro i a hi ha k hk j hj
      simp only [Array.size_push] at hi
      by_cases e : i = reads.size
      · subst e
        have : a = s := by simpa [s,h] using ha.symm
        subst this
        simpa [sources] using ⟨k,hk,last_ok k j hj⟩
      · have lt : i < reads.size := by omega
        have := reads_ok i a lt ha k hk j hj
        simpa [Array.getD_eq_getD_getElem?,Array.getElem?_push,e] using this⟩

private theorem push_size (t : Trace code) (h) : (t.push h).reads.size = t.reads.size + 1 := by
  simp [push]

private def sync (t : Trace code) : {t : Trace code // t.reads.size = code.size} :=
  if h : t.reads.size < code.size then sync (t.push h) else ⟨t,Nat.le_antisymm t.bound (by omega)⟩
termination_by code.size - t.reads.size
decreasing_by rw [push_size]; omega

/-- Visit the pending writes from the latest to the earliest. Each one
    leaves its own latest prerequisites to be visited. -/
private def walk (code : Array (Assignment K)) (reads : Array (List Nat)) (n : Nat)
    (queue : Std.TreeSet Nat) (acc : Slice K) : Slice K :=
  match queue.max? with
  | none => acc
  | some i =>
    if h : i < n ∧ i < code.size then
      walk code reads i ((queue.erase i).insertMany ((reads.getD i []).filter (· < i)))
        (retain code[i] acc)
    else acc
termination_by n
decreasing_by exact h.1

private def Covers (code : Array (Assignment K)) (n : Nat) (queue : Std.TreeSet Nat)
    (acc : Slice K) : Prop :=
  ∀ k ∈ acc.inputs, ∀ j, Latest code n k j → j ∈ queue

/-- Instructions after every pending write change nothing. -/
private theorem skip {queue : Std.TreeSet Nat} {acc : Slice K} (m : Nat) :
    ∀ n, m ≤ n → n ≤ code.size → (∀ j ∈ queue, j < m) → Covers code n queue acc →
      Covers code m queue acc ∧
        (code.toList.take n).foldr retain acc = (code.toList.take m).foldr retain acc := by
  intro n
  induction n with
  | zero => intro hm _ _ h; obtain rfl : m = 0 := by omega
            exact ⟨h,rfl⟩
  | succ n ih =>
    intro hm hn below h
    by_cases e : m = n+1
    · subst e; exact ⟨h,rfl⟩
    have lt : n < code.size := by omega
    have dead : code[n].target ∉ acc.inputs := by
      intro mem
      have := below n (h _ mem n ⟨by omega,⟨code[n],by simp [lt],rfl⟩,fun i _ lo hi => by omega⟩)
      omega
    have rest : Covers code n queue acc := by
      intro k hk j ⟨hj,hit,after⟩
      refine h k hk j ⟨by omega,hit,fun i s lo hi hs => ?_⟩
      by_cases e : i = n
      · subst e
        obtain rfl : code[i] = s := by simpa [lt] using hs
        exact fun eq => dead (eq ▸ hk)
      · exact after i s lo (by omega) hs
    obtain ⟨cover,eq⟩ := ih (by omega) (by omega) below rest
    refine ⟨cover,?_⟩
    rw [List.take_succ_eq_append_getElem (by simpa using lt),List.foldr_append]
    simpa [retain,dead] using eq

private theorem walk_correct (t : Trace code) (full : t.reads.size = code.size) (n : Nat) :
    ∀ queue acc, n ≤ code.size → (∀ j ∈ queue, j < n) → Covers code n queue acc →
      walk code t.reads n queue acc = (code.toList.take n).foldr retain acc := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    intro queue acc hn below cover
    rw [walk]
    split
    · rename_i none
      have empty : ∀ j ∈ queue, j < 0 := by
        intro j hj
        rw [Std.TreeSet.max?_eq_none_iff] at none
        simp [Std.TreeSet.isEmpty_iff_forall_not_mem] at none
        exact absurd hj (none j)
      simpa using (skip 0 n (Nat.zero_le _) hn empty cover).2.symm
    · rename_i i top
      obtain ⟨mem,most⟩ := Std.TreeSet.max?_eq_some_iff_mem_and_forall.mp top
      have lt := below i mem
      have inside : i < code.size := by omega
      rw [dite_eq_left ⟨lt,inside⟩]
      obtain ⟨cover,eq⟩ := skip (i+1) n lt hn
        (fun j hj => by have := most j hj; simp [Nat.isLE_compare] at this; omega) cover
      rw [eq,List.take_succ_eq_append_getElem (by simpa using inside),List.foldr_append]
      simp only [List.foldr_cons,List.foldr_nil,Array.getElem_toList]
      apply ih i lt _ _ (by omega)
      · intro j hj
        rcases Std.TreeSet.mem_insertMany_list.mp hj with old | new
        · obtain ⟨ne,old⟩ := Std.TreeSet.mem_erase.mp old
          have := most j old
          simp [Nat.isLE_compare] at this
          simp at ne
          omega
        · simp only [List.contains_iff_mem,List.mem_filter,decide_eq_true_eq] at new
          exact new.2
      · intro k hk j hj
        apply Std.TreeSet.mem_insertMany_list.mpr
        have earlier (ne : k ≠ code[i].target) (old : k ∈ acc.inputs) :
            j ∈ queue.erase i := by
          refine Std.TreeSet.mem_erase.mpr ⟨by have := hj.1; simp; omega,?_⟩
          refine cover k old j ⟨by have := hj.1; omega,hj.2.1,fun a s lo hi hs => ?_⟩
          by_cases e : a = i
          · subst e
            obtain rfl : code[a] = s := by simpa [inside] using hs
            exact fun eq => ne eq.symm
          · exact hj.2.2 a s lo (by omega) hs
        unfold retain at hk
        split at hk
        · rcases Std.HashSet.mem_insertMany_list.mp hk with old | new
          · obtain ⟨ne,old⟩ := Std.HashSet.mem_erase.mp old
            exact .inl (earlier (by simpa using Ne.symm (by simpa using ne)) old)
          · refine .inr ?_
            have := t.reads_ok i code[i] (by omega) (by simp [inside]) k (by simpa using new) j hj
            simp only [List.contains_iff_mem,List.mem_filter,decide_eq_true_eq]
            exact ⟨this,hj.1⟩
        · rename_i dead
          exact .inl (earlier (fun e => dead (e ▸ hk)) hk)

/-- The slice for these ports, with the index brought up to date. -/
def slice (t : Trace code) (ports : List K) : Slice K × Trace code :=
  let ⟨t,_⟩ := t.sync
  let queue := (ports.filterMap (t.last[·]?)).filter (· < code.size)
  (walk code t.reads code.size (.ofList queue) ⟨[],.ofList ports⟩,t)

/-- Following the index gives the same steps, in the same order, and the
    same inputs as reading the whole program backwards. -/
theorem slice_eq (t : Trace code) (ports : List K) :
    (t.slice ports).1 = Program.slice code.toList ports := by
  unfold slice
  obtain ⟨u,full⟩ := t.sync
  dsimp only
  rw [walk_correct u full code.size _ _ (Nat.le_refl _)]
  · rw [List.take_of_length_le (by simp)]; rfl
  · intro j hj
    simp at hj
    exact hj.2
  · intro k hk j hj
    have port : k ∈ ports := by simpa using hk
    have found := u.last_ok k j (full ▸ hj)
    simpa using ⟨⟨k,port,found⟩,hj.1⟩

end Trace
end Law.Program
