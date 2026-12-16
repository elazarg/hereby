import Law.Relations.Bindings
import Std.Data.HashMap.Lemmas

/-! One positive join. The specification scans every row for every binding.
    The executable groups compatible rows by their shared argument values. -/
namespace Law.Indexed.Join
open Law.Rel

private abbrev Key := List (Option String)
private abbrev Buckets := Std.HashMap Key (List Env)

private def key (shared : Names) (env : Env) : Key := shared.map (env.lookup ·)

def fresh (known : Names) (env : Env) : Env :=
  env.eraseDups.filter fun pair => !known.contains pair.1

/-- Scan the table in row order. Reject conflicting repeated arguments and
    extensions that would change any value already in the binding. -/
def scan (known args : Names) (rows : List Names) (env : Env) : List Env :=
  rows.filterMap fun row =>
    let right := args.zip row
    if Bindings.fits args row && Bindings.agrees env right then
      some (env ++ fresh known right)
    else none

private def index (known args shared : Names) (rows : List Names) : Buckets :=
  rows.foldr (fun row m =>
    if Bindings.fits args row then
      let right := args.zip row
      let k := key shared right
      m.insert k (fresh known right :: m.getD k [])
    else m) ∅

/-- Check the limit before materializing a bucket's extensions. -/
private def append (limit : Nat) (partsFor : Env → List Env) (out : Array Env) (env : Env) :
    Option (Array Env) :=
  let parts := partsFor env
  if out.size + parts.length ≤ limit then
    some (out ++ (parts.map (env ++ ·)).toArray)
  else none

def run (left : Array Env) (known args : Names) (rows : List Names) (limit := 65536) :
    Option (Array Env) :=
  if left.isEmpty then some #[] else
  let shared := args.filter known.contains
  let buckets := index known args shared rows
  left.foldlM (append limit fun env => buckets.getD (key shared env) []) #[]

private theorem bucket (known args shared : Names) (rows : List Names) (k : Key) :
    (index known args shared rows).getD k [] =
      rows.filterMap fun row =>
        let right := args.zip row
        if Bindings.fits args row && key shared right == k then
          some (fresh known right)
        else none := by
  induction rows with
  | nil => simp [index]
  | cons row rows ih =>
    unfold index at *
    rw [List.foldr_cons,List.filterMap_cons]
    by_cases fit : Bindings.fits args row
    · simp only [fit, ↓reduceIte, Std.HashMap.getD_insert, Bool.true_and]
      by_cases same : key shared (args.zip row) = k
      · subst k
        simp [ih]
      · simp [same,ih]
    · simp [fit,ih]

private theorem collect (limit : Nat) (partsFor : Env → List Env) (left : List Env)
    (out : Array Env) (small : out.size ≤ limit) :
    left.foldlM (append limit partsFor) out =
      let more := left.flatMap fun env => (partsFor env).map (env ++ ·)
      if out.size + more.length ≤ limit then some (out ++ more.toArray) else none := by
  induction left generalizing out with
  | nil => simp [small]
  | cons env left ih =>
    rw [List.foldlM_cons]
    by_cases ok : out.size + (partsFor env).length ≤ limit
    · simp only [append,ok,↓reduceIte,Bind.bind,Option.bind,List.flatMap_cons]
      rw [ih _ (by simpa using ok)]
      simp [Nat.add_assoc,Array.append_assoc]
    · simp only [append,ok,↓reduceIte,Bind.bind,Option.bind,List.flatMap_cons,List.length_append,List.length_map]
      split <;> first | rfl | omega

/-- The planner records which roles have already received values. -/
def Bound (known : Names) (env : Env) : Prop :=
  ∀ k, k ∈ known ↔ (env.lookup k).isSome

private theorem equal_key {args row known : Names} {env : Env}
    (bound : Bound known env) (fit : Bindings.fits args row) :
    key (args.filter known.contains) (args.zip row) = key (args.filter known.contains) env ↔
      Bindings.agrees env (args.zip row) := by
  simp only [Bindings.fits,Bool.and_eq_true,beq_iff_eq] at fit
  obtain ⟨arity,self⟩ := fit
  have fields : (args.zip row).map Prod.fst = args := List.map_fst_zip (Nat.le_of_eq arity)
  have get (k v : String) (h : (k,v) ∈ args.zip row) : (args.zip row).lookup k = some v := by
    cases he : (args.zip row).lookup k with
    | none => simpa using List.lookup_eq_none_iff.mp he _ h
    | some w =>
      have hw := List.all_eq_true.mp self _ h
      simpa [Bindings.accepts,he] using hw
  simp only [key,List.map_eq_map_iff,List.mem_filter,List.contains_iff_mem,
    Bindings.agrees,List.all_eq_true]
  constructor
  · rintro h ⟨k,v⟩ mem
    cases hv : env.lookup k with
    | none => simp [Bindings.accepts,hv]
    | some w =>
      have hk : k ∈ known := (bound k).mpr (by simp [hv])
      have eq := h k ⟨(List.of_mem_zip mem).1,hk⟩
      rw [get k v mem] at eq
      simp [Bindings.accepts,← eq]
  · rintro h k ⟨arg,hk⟩
    rw [← fields] at arg
    obtain ⟨⟨x,v⟩,mem,eq⟩ := List.mem_map.mp arg
    change x = k at eq
    subst x
    rw [get k v mem]
    have someVal := (bound k).mp hk
    cases hv : env.lookup k with
    | none => simp [hv] at someVal
    | some w =>
      have e : w = v := by simpa [Bindings.accepts,hv] using h _ mem
      rw [e]

private theorem lookup_scan (known args : Names) (rows : List Names) (env : Env)
    (bound : Bound known env) :
    let shared := args.filter known.contains
    ((index known args shared rows).getD (key shared env) []).map (env ++ ·) =
      scan known args rows env := by
  dsimp only
  rw [bucket,List.map_filterMap]
  unfold scan
  congr 1
  funext row
  by_cases fit : Bindings.fits args row
  · simp [fit,equal_key bound fit]
  · simp [fit]

/-- Exact list equality preserves both order and multiplicity. Exhausting
    the budget is the only way for this join to return no result. -/
theorem run_eq_scan (left : Array Env) (known args : Names) (rows : List Names) (limit : Nat)
    (bound : ∀ env ∈ left.toList, Bound known env) :
    run left known args rows limit =
      let result := left.toList.flatMap (scan known args rows)
      if result.length ≤ limit then some result.toArray else none := by
  unfold run
  split
  next empty => simp [Array.isEmpty_iff.mp empty]
  dsimp only
  rw [← Array.foldlM_toList,collect _ _ _ _ (by simp)]
  have same (xs : List Env) (good : ∀ env ∈ xs, Bound known env) :
      let shared := args.filter known.contains
      (xs.flatMap fun env => ((index known args shared rows).getD (key shared env) []).map (env ++ ·))
        = xs.flatMap (scan known args rows) := by
    induction xs with
    | nil => rfl
    | cons env rest ih =>
      simp only [List.flatMap_cons, lookup_scan known args rows env (good _ (by simp)),
        ih (fun e h => good e (by simp [h]))]
  simp only [same _ bound, Array.size_empty, Nat.zero_add, Array.empty_append]

/-- Any extension that grounds the call must respect the binding so far. -/
private theorem required {env extra : Env} {call : Atom} {row : Names}
    (hit : ground (env ++ extra) call = .ok {call with args := row}) :
    Bindings.fits call.args row && Bindings.agrees env (call.args.zip row) := by
  rw [Bool.and_eq_true]
  refine ⟨(Bindings.fits_iff_ground call row).mpr ⟨_,hit⟩,?_⟩
  rw [Bindings.agrees,List.all_eq_true]
  rintro ⟨k,v⟩ hp
  have eq := ((Bindings.ground_iff_lookup _ _ _).mp hit).2 _ hp
  cases he : env.lookup k with
  | none => simp [Bindings.accepts,he]
  | some w =>
    have : w = v := by simpa [List.lookup_append,he] using eq
    simp [Bindings.accepts,he,this]

/-- Conversely, retaining only the fresh positions produces a witness
    for the ordinary evaluator's own grounding operation. -/
theorem ground_extension {env : Env} {known : Names} {call : Atom} {row : Names}
    (bound : Bound known env)
    (fits : Bindings.fits call.args row) (agree : Bindings.agrees env (call.args.zip row)) :
    ground (env ++ fresh known (call.args.zip row)) call = .ok {call with args := row} := by
  obtain ⟨w,hw⟩ := (Bindings.fits_iff_ground call row).mp fits
  obtain ⟨arity,values⟩ := (Bindings.ground_iff_lookup _ _ _).mp hw
  apply (Bindings.ground_iff_lookup _ _ _).mpr
  refine ⟨arity,?_⟩
  rintro ⟨k,v⟩ hp
  change (env ++ _).lookup k = some v
  rw [List.lookup_append]
  cases he : env.lookup k with
  | some x =>
    have : x = v := by simpa [Bindings.accepts,he] using List.all_eq_true.mp agree _ hp
    simp [this]
  | none =>
    have free : k ∉ known := fun mem => by simpa [he] using (bound k).mp mem
    let part := fresh known (call.args.zip row)
    have present : (k,v) ∈ part := by simp [part,fresh,hp,free]
    change part.lookup k = some v
    cases h : part.lookup k with
    | none => simpa using List.lookup_eq_none_iff.mp h _ present
    | some x =>
      obtain ⟨left,right,hx,_⟩ := List.lookup_eq_some_iff.mp h
      have mem : (k,x) ∈ part := by rw [hx]; simp
      have pair : (k,x) ∈ call.args.zip row := List.mem_eraseDups.mp (List.mem_filter.mp mem).1
      exact (values _ pair).symm.trans (values _ hp)

/-- No binding that could ground the requested row is pruned. -/
theorem compatible_iff_extension (known : Names) (call : Atom) (row : Names) (env : Env)
    (bound : Bound known env) :
    (Bindings.fits call.args row && Bindings.agrees env (call.args.zip row)) = true ↔
      ∃ extra, ground (env ++ extra) call = .ok {call with args := row} := by
  rw [Bool.and_eq_true]
  constructor
  · exact fun ⟨fit,agree⟩ => ⟨_,ground_extension bound fit agree⟩
  · exact fun ⟨_,hit⟩ => (Bool.and_eq_true _ _).mp (required hit)

/-- Scanning compatible rows is equivalent to extending the binding
    and checking each attempted extension by grounding the original call. -/
theorem scan_eq_ground (known : Names) (call : Atom) (rows : List Names) (env : Env)
    (bound : Bound known env) :
    scan known call.args rows env = rows.filterMap fun row =>
      let next := env ++ fresh known (call.args.zip row)
      if (ground next call).toOption == some {call with args := row} then some next else none := by
  unfold scan
  congr 1
  funext row
  dsimp only
  split
  next h =>
    obtain ⟨fit,agree⟩ := (Bool.and_eq_true _ _).mp h
    simp [ground_extension (call := call) bound fit agree,Except.toOption]
  next h =>
    cases e : ground (env ++ fresh known (call.args.zip row)) call with
    | error => simp [Except.toOption]
    | ok result =>
      have diff : result ≠ {call with args := row} := by
        rintro rfl
        exact h (required e)
      simp [Except.toOption,diff]

private theorem has_key (env : Env) (k : String) :
    (env.lookup k).isSome ↔ k ∈ env.map Prod.fst := by
  induction env with
  | nil => simp
  | cons p env ih =>
    obtain ⟨x,y⟩ := p
    by_cases eq : k = x
    · simp [eq]
    · simp [List.lookup_cons,beq_eq_false_iff_ne.mpr eq,eq,ih]

private theorem scan_bound {known args : Names} {rows : List Names} {env result : Env}
    (bound : Bound known env) (hit : result ∈ scan known args rows env) :
    Bound (args ++ known) result := by
  obtain ⟨row,_,ok⟩ := List.mem_filterMap.mp hit
  dsimp only at ok
  split at ok
  next fit =>
    simp only [Bindings.fits, Bool.and_eq_true, beq_iff_eq] at fit
    have fields : (args.zip row).map Prod.fst = args :=
      List.map_fst_zip (Nat.le_of_eq fit.1.1)
    cases ok
    intro k
    have fresh_keys : k ∈ (fresh known (args.zip row)).map Prod.fst ↔
        k ∈ args ∧ k ∉ known := by
      unfold fresh
      conv => rhs; lhs; rw [← fields]
      simp only [List.mem_map, List.mem_filter, List.mem_eraseDups]
      grind
    rw [has_key,List.map_append,List.mem_append,List.mem_append,fresh_keys,← has_key,← bound]
    grind
  next => contradiction

/-- Every intermediate table carries its exact role set. This also covers
    the singleton-column joins used to introduce unbound domain roles. -/
structure Work where
  known : Names
  rows : Array Env
  bound : ∀ env ∈ rows.toList, Bound known env

def start : Work := ⟨[], #[[]], by simp [Bound]⟩

def Work.add (work : Work) (args : Names) (rows : List Names) : Option Work :=
  match h : run work.rows work.known args rows with
  | none => none
  | some result => some ⟨args ++ work.known,result,by
      rw [run_eq_scan _ _ _ _ _ work.bound] at h
      dsimp only at h
      split at h
      · cases h
        intro env he
        rw [List.toList_toArray] at he
        obtain ⟨earlier,mem,hit⟩ := List.mem_flatMap.mp he
        exact scan_bound (work.bound earlier mem) hit
      · contradiction⟩

end Law.Indexed.Join
