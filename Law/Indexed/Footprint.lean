import Law.Indexed.Order
import Law.Relations.Bindings
import Std.Data.HashSet.Lemmas

/-! Which signed cells does a call need? Count distinct coordinates without
    constructing their product. A repeated role constrains the shape of a
    readable row, independently of whether the evidence says Yes or No. -/
namespace Law.Indexed.Footprint
open Law.Rel
open Order (Columns width width_eq)

def columns (domain : String → Option Names) (a : Atom) : Option Columns :=
  Order.columns domain a.args.eraseDups

private def matchesRow (args : Names) (n : Nat) (row : Names) :=
  if Bindings.fits args row then n + 1 else n

/-- A smaller set cannot cover the call. For distinct argument roles
    every well-typed row fits, so the stored size suffices. -/
def covers (cs : Columns) (a : Atom) (cells : Std.HashSet Names) : Bool :=
  let n := width cs
  n ≤ cells.size &&
    (a.args == cs.map Prod.fst || cells.fold (matchesRow a.args) 0 == n)

/-- The two facts needed from signature checking and input validation. -/
def Typed (cs : Columns) (a : Atom) (row : Names) : Prop :=
  a.args.length = row.length ∧
    ∀ p ∈ a.args.zip row, ∀ c ∈ cs, c.1 = p.1 → p.2 ∈ c.2

/-- Reference semantics. Every successful grounding has an explicit sign. -/
def Supplied (cs : Columns) (a : Atom) (cells : Std.HashSet Names) : Prop :=
  ∀ env ∈ product cs, ∀ row, ground env a = .ok {a with args := row} → row ∈ cells

private theorem count_eq (args : Names) (rows : List Names) (n : Nat) :
    rows.foldl (matchesRow args) n = n + (rows.filter (Bindings.fits args)).length := by
  induction rows generalizing n with
  | nil => simp
  | cons row rows ih =>
    rw [List.foldl_cons,ih,List.filter_cons]
    cases h : Bindings.fits args row <;> simp [matchesRow,h] <;> omega

private def tuple (a : Atom) (env : Env) :=
  a.args.map fun k => (env.lookup k).getD ""

private theorem ground_tuple {cs : Columns} {a : Atom} {env : Env}
    (keys : cs.map Prod.fst = a.args.eraseDups) (mem : env ∈ product cs) :
    ground env a = .ok {a with args := tuple a env} := by
  rw [Bindings.ground_iff_lookup]
  refine ⟨by simp [tuple],?_⟩
  have zipped : a.args.zip (tuple a env) =
      a.args.map fun k => (k,(env.lookup k).getD "") := by
    simpa [tuple] using (List.zip_map' (l := a.args) (f := id)
      (g := fun k => (env.lookup k).getD ""))
  rw [zipped]
  intro p hp
  obtain ⟨k,hk,rfl⟩ := List.mem_map.mp hp
  have key : k ∈ cs.map Prod.fst := by simp [keys,hk]
  obtain ⟨c,hc,rfl⟩ := List.mem_map.mp key
  obtain ⟨v,_,eq⟩ := Order.product_value (keys.symm ▸ Order.nodup_eraseDups a.args) mem c hc
  simp [eq]

private theorem tuple_distinct {cs : Columns} {a : Atom}
    (keys : cs.map Prod.fst = a.args.eraseDups) (nd : Order.Distinct cs) :
    ((product cs).map (tuple a)).Nodup := by
  have nk : (cs.map Prod.fst).Nodup := by rw [keys]; exact Order.nodup_eraseDups _
  rw [List.Nodup,List.pairwise_map]
  apply (Order.product_distinct cs nd).imp_of_mem
  intro x y hx hy ne eq
  have gx := ground_tuple keys hx
  rw [eq,Bindings.ground_iff_lookup] at gx
  have gy := (Bindings.ground_iff_lookup ..).mp (ground_tuple keys hy)
  have same : Order.agrees y (cs.map Prod.fst) x := by
    rw [Order.agrees,List.all_eq_true]
    intro k hk
    have ha : k ∈ a.args := by simpa [keys] using hk
    rw [← List.map_fst_zip (l₂ := tuple a y) (Nat.le_of_eq gy.1)] at ha
    obtain ⟨p,hp,rfl⟩ := List.mem_map.mp ha
    exact beq_iff_eq.mpr ((gx.2 _ hp).trans (gy.2 _ hp).symm)
  have self := (Order.normalized_iff nk hx x).mpr (by simp [Order.agrees])
  exact ne (Option.some.inj (self.symm.trans ((Order.normalized_iff nk hy x).mpr same)))

private theorem normalize_exists (env : Env) (cs : Columns)
    (valid : ∀ c ∈ cs, ∃ v ∈ c.2, env.lookup c.1 = some v) :
    ∃ row, Order.normalize cs env = some row := by
  induction cs with
  | nil => exact ⟨[],rfl⟩
  | cons c cs ih =>
    obtain ⟨v,hv,eq⟩ := valid c (by simp)
    obtain ⟨row,ok⟩ := ih (fun d h => valid d (by simp [h]))
    unfold Order.normalize at *
    rw [List.mapM_cons,ok]
    simp [eq,guard,hv]

/-- Compatibility plus typing is enough. Normalize the grounding witness
    to the call's columns, dropping unrelated bindings and restoring order. -/
private theorem tuple_mem {cs : Columns} {a : Atom} {row : Names}
    (keys : cs.map Prod.fst = a.args.eraseDups) (nd : Order.Distinct cs)
    (typed : Typed cs a row) (fits : Bindings.fits a.args row) :
    row ∈ (product cs).map (tuple a) := by
  obtain ⟨env,read⟩ := (Bindings.fits_iff_ground a row).mp fits
  rw [Bindings.ground_iff_lookup] at read
  have valid (c) (hc : c ∈ cs) : ∃ v ∈ c.2, env.lookup c.1 = some v := by
    have ha : c.1 ∈ a.args := by
      rw [← List.mem_eraseDups,← keys]; exact List.mem_map_of_mem hc
    rw [← List.map_fst_zip (l₂ := row) (Nat.le_of_eq read.1)] at ha
    obtain ⟨p,hp,eq⟩ := List.mem_map.mp ha
    exact ⟨p.2,typed.2 p hp c hc eq.symm,eq ▸ read.2 p hp⟩
  obtain ⟨target,ok⟩ := normalize_exists env cs valid
  have mem := Order.normalize_mem nd ok
  have nk : (cs.map Prod.fst).Nodup := by rw [keys]; exact Order.nodup_eraseDups _
  have same := (Order.normalized_iff nk mem env).mp ok
  have hit : ground target a = .ok {a with args := row} := by
    rw [Bindings.ground_iff_lookup]
    refine ⟨read.1,?_⟩
    intro p hp
    have key : p.1 ∈ cs.map Prod.fst := by simpa [keys] using (List.of_mem_zip hp).1
    rw [Order.agrees,List.all_eq_true] at same
    exact (beq_iff_eq.mp (same _ key)).symm.trans (read.2 p hp)
  refine List.mem_map.mpr ⟨target,mem,?_⟩
  simpa using (ground_tuple keys mem).symm.trans hit

private theorem supplied_iff {cs : Columns} {a : Atom} (cells : Std.HashSet Names)
    (keys : cs.map Prod.fst = a.args.eraseDups) :
    Supplied cs a cells ↔
      (product cs).map (tuple a) ⊆ cells.toList.filter (Bindings.fits a.args) := by
  constructor
  · intro h row hr
    obtain ⟨env,mem,rfl⟩ := List.mem_map.mp hr
    have hit := ground_tuple keys mem
    exact List.mem_filter.mpr ⟨Std.HashSet.mem_toList.mpr (h _ mem _ hit),
      (Bindings.fits_iff_ground ..).mpr ⟨env,hit⟩⟩
  · intro h env mem row hit
    have eq : tuple a env = row := by simpa using (ground_tuple keys mem).symm.trans hit
    exact Std.HashSet.mem_toList.mp
      (List.mem_filter.mp (h (List.mem_map.mpr ⟨env,mem,eq⟩))).1

private theorem size_iff {xs ys : List Names}
    (nx : xs.Nodup) (ny : ys.Nodup) (sub : xs ⊆ ys) :
    xs.length = ys.length ↔ ys ⊆ xs := by
  constructor
  · intro eq y hy
    apply Classical.byContradiction
    intro h
    have longer : (y::xs).Nodup := List.nodup_cons.mpr ⟨h,nx⟩
    have le := longer.length_le_of_subset (l₂ := ys) (by
      intro z hz
      rcases List.mem_cons.mp hz with rfl|hz
      · exact hy
      · exact sub hz)
    simp [eq] at le
    omega
  · intro rev
    exact Nat.le_antisymm (nx.length_le_of_subset sub) (ny.length_le_of_subset rev)

theorem covers_iff {domain : String → Option Names} {cs : Columns} {a : Atom}
    {cells : Std.HashSet Names} (ok : columns domain a = some cs)
    (nd : Order.Distinct cs) (typed : ∀ row ∈ cells, Typed cs a row) :
    covers cs a cells ↔ Supplied cs a cells := by
  have keys := Order.column_keys (roles := a.args.eraseDups) ok
  let matched := cells.toList.filter (Bindings.fits a.args)
  have distinct : cells.toList.Nodup := Std.HashSet.distinct_toList.imp fun h => beq_eq_false_iff_ne.mp h
  have sub : matched ⊆ (product cs).map (tuple a) := by
    intro row hr
    obtain ⟨mem,fit⟩ := List.mem_filter.mp hr
    exact tuple_mem keys nd (typed row (Std.HashSet.mem_toList.mp mem)) fit
  rw [supplied_iff cells keys,← size_iff (distinct.filter _) (tuple_distinct keys nd) sub,
    List.length_map,← width_eq]
  have le : matched.length ≤ cells.size := by
    simpa using List.length_filter_le (Bindings.fits a.args) cells.toList
  simp only [covers,Bool.and_eq_true,decide_eq_true_eq,Bool.or_eq_true,beq_iff_eq,
    Std.HashSet.fold_eq_foldl_toList,count_eq,Nat.zero_add]
  change width cs ≤ cells.size ∧ (a.args = cs.map Prod.fst ∨ matched.length = width cs) ↔
    matched.length = width cs
  constructor
  · rintro ⟨n,eq|eq⟩
    · have all : matched = cells.toList := by
        apply List.filter_eq_self.mpr
        intro row hr
        have arity := (typed _ (Std.HashSet.mem_toList.mp hr)).1
        have nk : (a.args.zip row |>.map Prod.fst).Nodup := by
          rw [List.map_fst_zip (Nat.le_of_eq arity),eq,keys]
          exact Order.nodup_eraseDups _
        apply (Bindings.fits_iff_ground ..).mpr
        refine ⟨a.args.zip row, (Bindings.ground_iff_lookup ..).mpr ⟨arity,?_⟩⟩
        intro p hp
        exact Bindings.key_lookup nk hp
      have lt := List.Nodup.length_le_of_subset (distinct.filter (Bindings.fits a.args)) sub
      rw [List.length_map,← width_eq] at lt
      change matched.length ≤ width cs at lt
      rw [all,Std.HashSet.length_toList] at lt ⊢
      exact Nat.le_antisymm lt n
    · exact eq
  · intro eq
    exact ⟨eq ▸ le,.inr eq⟩

/-- A rule binding can include extra roles, and a reduction can rebind
    one locally. Only the typed tuple read through this call matters. -/
theorem covers_read {domain : String → Option Names} {cs : Columns} {a : Atom}
    {cells : Std.HashSet Names} (ok : columns domain a = some cs)
    (nd : Order.Distinct cs) (typed : ∀ row ∈ cells, Typed cs a row)
    (covered : covers cs a cells) {env : Env} {row : Names}
    (hit : ground env a = .ok {a with args := row}) (valid : Typed cs a row) :
    row ∈ cells := by
  have fit := (Bindings.fits_iff_ground ..).mpr ⟨env,hit⟩
  have mem := tuple_mem (Order.column_keys (roles := a.args.eraseDups) ok) nd valid fit
  have all := (covers_iff ok nd typed).mp covered
  exact Std.HashSet.mem_toList.mp (List.mem_filter.mp
    (((supplied_iff cells (Order.column_keys (roles := a.args.eraseDups) ok)).mp all) mem)).1

end Law.Indexed.Footprint
