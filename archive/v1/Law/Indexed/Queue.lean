import Law.Induction

/-! A linear recursive ground waits on at most one atom. Index occurrences
    by their original positions so the next firing is the first ready one
    even when sources or entire grounds repeat. -/
namespace Law.Indexed.Queue
open Law.Rel Law.Support
open Law.Induction (Instance)

private abbrev Entry := Instance × Nat

private structure State where
  front : Std.TreeSet Nat := {}
  blocked : Std.HashMap Names (List Nat) := {}

private def key (a : Atom) := a.name :: a.args
private def waiting (q : State) (a : Atom) := q.blocked.getD (key a) []

private def enqueue (e : Entry) (q : State) : Option State :=
  match e.1.needs with
  | [] => some {q with front := q.front.insert e.2}
  | [a] => some {q with blocked := q.blocked.insert (key a) (e.2 :: waiting q a)}
  | _ => none

private def release (q : State) (r : Instance) (i : Nat) : State :=
  ⟨(waiting q r.head).foldl (·.insert ·) (q.front.erase i),q.blocked.erase (key r.head)⟩

private def loop (rules : Array Instance) : Nat → State → List Instance → Option (List Instance)
  | 0, _, done => some done
  | n+1, q, done =>
    match q.front.min? with
    | none => some done
    | some i =>
      match rules[i]? with
      | none => none
      | some r => loop rules n (release q r i) (r::done)

def close (rules : List Instance) : Option (List Hit) := do
  let q ← rules.zipIdx.foldrM enqueue {}
  let done ← loop rules.toArray rules.length q []
  return done.reverse.map Ground.source

private structure Exact (q : State) (todo : List Entry) (done : List Instance) : Prop where
  linear : ∀ e ∈ todo, e.1.needs = [] ∨ ∃ a, e.1.needs = [a]
  fire : ∀ i, i ∈ q.front ↔ ∃ r, (r,i) ∈ todo ∧ ready done r
  wait : ∀ a i, i ∈ waiting q a ↔
    ∃ r, (r,i) ∈ todo ∧ r.needs = [a] ∧ ¬ Holds done a

private theorem key_eq (a b : Atom) : key a = key b ↔ a = b := by
  cases a; cases b; simp [key]

private theorem seed {todo : List Entry} {q : State}
    (ok : todo.foldrM enqueue {} = some q) : Exact q todo [] := by
  induction todo generalizing q with
  | nil =>
    simp at ok
    subst q
    constructor <;> simp [waiting,Std.HashMap.getD_eq_getD_getElem?]
  | cons e todo ih =>
    rw [List.foldrM_cons] at ok
    cases h : todo.foldrM enqueue {} with
    | none => simp [h] at ok
    | some prior =>
      simp only [h,Bind.bind,Option.bind] at ok
      have prev := ih h
      obtain ⟨r,i⟩ := e
      unfold enqueue at ok
      dsimp only at ok
      split at ok
      next empty =>
        cases ok
        constructor
        · intro x hx
          rcases List.mem_cons.mp hx with rfl | hx
          · exact .inl empty
          · exact prev.linear _ hx
        · intro j
          simp only [Std.TreeSet.mem_insert,Nat.compare_eq_eq,prev.fire,List.mem_cons,Prod.mk.injEq]
          have base : ready ([] : List Instance) r := by simp [ready,empty]
          grind
        · intro a j
          change j ∈ waiting prior a ↔ _
          rw [prev.wait]
          simp only [List.mem_cons,Prod.mk.injEq]
          grind
      next a one =>
        cases ok
        constructor
        · intro x hx
          rcases List.mem_cons.mp hx with rfl | hx
          · exact .inr ⟨a,one⟩
          · exact prev.linear _ hx
        · intro j
          change j ∈ prior.front ↔ _
          rw [prev.fire]
          have no : ¬ready ([] : List Instance) r := by simp [ready,one,Holds]
          simp only [List.mem_cons,Prod.mk.injEq]
          grind
        · intro b j
          have ins : j ∈ waiting ⟨prior.front,prior.blocked.insert (key a) (i :: waiting prior a)⟩ b ↔
              (a = b ∧ i = j) ∨ j ∈ waiting prior b := by
            by_cases eq : a = b
            · subst b
              simp [waiting,Std.HashMap.getD_eq_getD_getElem?,eq_comm]
            · simp [waiting,Std.HashMap.getD_eq_getD_getElem?,Std.HashMap.getElem?_insert,key_eq,eq]
          rw [ins,prev.wait]
          simp only [List.mem_cons,Prod.mk.injEq]
          have no : ¬Holds ([] : List Instance) b := by simp [Holds]
          grind
      · contradiction

private theorem insert_all (xs : List Nat) (t : Std.TreeSet Nat) (i : Nat) :
    i ∈ xs.foldl (·.insert ·) t ↔ i ∈ t ∨ i ∈ xs := by
  induction xs generalizing t with
  | nil => simp
  | cons x xs ih =>
    rw [List.foldl_cons,ih,Std.TreeSet.mem_insert,Nat.compare_eq_eq,List.mem_cons]
    grind

private theorem now_ready (done : List Instance) (r x : Instance)
    (shape : x.needs = [] ∨ ∃ a, x.needs = [a]) :
    ready (r :: done) x ↔ ready done x ∨
      (x.needs = [r.head] ∧ ¬ Holds done r.head) := by
  rcases shape with h|⟨a,h⟩
  · simp [ready,h]
  · simp [ready,h,Holds]; grind

private theorem advance {q : State} {todo rest : List Entry} {done : List Instance}
    (inv : Exact q todo done) (r : Instance) (i : Nat)
    (enabled : ready done r)
    (partition : ∀ x j, (x,j) ∈ todo ↔ (x = r ∧ j = i) ∨ (x,j) ∈ rest)
    (gone : ∀ x, (x,i) ∉ rest) : Exact (release q r i) rest (r::done) := by
  have sub (x j) (h : (x,j) ∈ rest) : (x,j) ∈ todo := (partition x j).mpr (.inr h)
  have diff (x j) (h : (x,j) ∈ rest) : i ≠ j := by rintro rfl; exact gone x h
  have notWaiting : ¬(r.needs = [r.head] ∧ ¬Holds done r.head) := by
    rintro ⟨h,neg⟩
    apply neg; simpa [ready,h,Holds] using enabled
  constructor
  · rintro ⟨x,j⟩ h
    exact inv.linear _ (sub x j h)
  · intro j
    simp only [release,insert_all,Std.TreeSet.mem_erase,ne_eq,Nat.compare_eq_eq,inv.fire,inv.wait]
    constructor
    · rintro (⟨ne,x,h,yes⟩|⟨x,h,one,no⟩)
      · exact ⟨x,((partition x j).mp h).resolve_left (by grind),
          (now_ready done r x (inv.linear _ h)).mpr (.inl yes)⟩
      · refine ⟨x,?_,(now_ready done r x (inv.linear _ h)).mpr (.inr ⟨one,no⟩)⟩
        exact ((partition x j).mp h).resolve_left (by grind)
    · rintro ⟨x,h,yes⟩
      have old := sub x j h
      rcases (now_ready done r x (inv.linear _ old)).mp yes with prev | ⟨one,no⟩
      · exact .inl ⟨diff _ _ h,x,old,prev⟩
      · exact .inr ⟨x,old,one,no⟩
  · intro a j
    have erased : j ∈ waiting (release q r i) a ↔ r.head ≠ a ∧ j ∈ waiting q a := by
      by_cases eq : r.head = a
      · subst a; simp [waiting,release,Std.HashMap.getD_eq_getD_getElem?]
      · simp [waiting,release,Std.HashMap.getD_eq_getD_getElem?,Std.HashMap.getElem?_erase,key_eq,eq]
    rw [erased,inv.wait]
    simp only [Holds,List.map_cons,List.mem_cons]
    constructor
    · rintro ⟨ne,x,h,one,no⟩
      refine ⟨x,?_,one,by grind⟩
      apply ((partition x j).mp h).resolve_left
      rintro ⟨rfl,_⟩
      apply no; simpa [ready,one] using enabled
    · rintro ⟨x,h,one,no⟩
      exact ⟨by grind,x,sub x j h,one,by grind⟩

private def Sorted (todo : List Entry) := todo.Pairwise (fun a b => a.2 < b.2)

private theorem first {q : State} {before after : List Entry} {done : List Instance}
    {r : Instance} {i : Nat}
    (inv : Exact q (before ++ (r,i) :: after) done)
    (sorted : Sorted (before ++ (r,i) :: after))
    (yes : ready done r) (no : ∀ e ∈ before, ¬ready done e.1) :
    q.front.min? = some i := by
  rw [Std.TreeSet.min?_eq_some_iff_mem_and_forall]
  refine ⟨(inv.fire _).mpr ⟨r,by simp,yes⟩,?_⟩
  intro j mem
  obtain ⟨x,h,enabled⟩ := (inv.fire _).mp mem
  have le : i ≤ j := by
    rcases List.mem_append.mp h with prior|later
    · exact False.elim (no _ prior enabled)
    rcases List.mem_cons.mp later with eq|later
    · exact Nat.le_of_eq (congrArg Prod.snd eq).symm
    · exact Nat.le_of_lt ((List.pairwise_cons.mp (List.pairwise_append.mp sorted).2.1).1 _ later)
  rcases Nat.eq_or_lt_of_le le with eq|lt
  · simp [eq]
  · rw [Nat.compare_eq_lt.mpr lt]; rfl

private theorem simulate (rules : List Instance) (fuel : Nat)
    {q : State} {todo : List Entry} {done : List Instance}
    (inv : Exact q todo done) (sorted : Sorted todo) (original : todo ⊆ rules.zipIdx) :
    loop rules.toArray fuel q done =
      some (scan fuel (todo.map Prod.fst) done) := by
  induction fuel generalizing q todo done with
  | zero => rfl
  | succ n ih =>
    rw [loop,scan,List.find?_map]
    cases h : todo.find? (ready done ∘ Prod.fst) with
    | none =>
      have empty : q.front.min? = none := by
        rw [Std.TreeSet.min?_eq_none_iff,Std.TreeSet.isEmpty_iff_forall_not_mem]
        intro i mem
        obtain ⟨r,hr,yes⟩ := (inv.fire i).mp mem
        exact List.find?_eq_none.mp h (r,i) hr yes
      simp [empty]
    | some e =>
      obtain ⟨r,i⟩ := e
      have read : rules.toArray[i]? = some r := by
        rw [List.getElem?_toArray]
        exact List.mem_zipIdx_iff_getElem?.mp (original (List.mem_of_find?_eq_some h))
      obtain ⟨yes,before,after,rfl,no⟩ := List.find?_eq_some_iff_append.mp h
      have prior (e) (he : e ∈ before) : ¬ready done e.1 := by
        simpa [Function.comp_def] using no e he
      have pick := first inv sorted yes prior
      have absent : r ∉ before.map Prod.fst := by
        rintro mem
        obtain ⟨e,he,eq⟩ := List.mem_map.mp mem
        exact prior _ he (eq.symm ▸ (show ready done r from yes))
      obtain ⟨left,right,cross⟩ := List.pairwise_append.mp sorted
      obtain ⟨lt,tail⟩ := List.pairwise_cons.mp right
      have gone (x : Instance) : (x,i) ∉ before ++ after := by
        intro mem
        rcases List.mem_append.mp mem with early|late
        · exact Nat.lt_irrefl _ (cross _ early (r,i) (by simp))
        · exact Nat.lt_irrefl _ (lt (x,i) late)
      have rest : Sorted (before ++ after) :=
        List.pairwise_append.mpr ⟨left,tail,fun a ha b hb => cross a ha b (by simp [hb])⟩
      have part (x j) : (x,j) ∈ before ++ (r,i) :: after ↔
          (x = r ∧ j = i) ∨ (x,j) ∈ before ++ after := by
        simp only [List.mem_append,List.mem_cons,Prod.mk.injEq]; grind
      have sub : before ++ after ⊆ rules.zipIdx := by
        rintro ⟨x,j⟩ mem
        exact original ((part _ _).mpr (.inr mem))
      have step := ih (advance inv r i yes part gone) rest sub
      simp only [pick,read,Option.map_some,List.map_append,List.map_cons,
        List.erase_append_right _ absent,List.erase_cons_head] at step ⊢
      exact step

private theorem execution {rules : List Instance} {q : State}
    (ok : rules.zipIdx.foldrM enqueue {} = some q) :
    close rules = some (Induction.close rules) := by
  have sorted : Sorted rules.zipIdx := by
    have lt := List.pairwise_lt_range' (s := 0) (n := rules.length)
    rw [← List.zipIdx_map_snd,List.pairwise_map] at lt
    exact lt
  have run := simulate rules rules.length (seed ok) sorted (fun _ h => h)
  rw [List.zipIdx_map_fst] at run
  simp [close,ok,run,Induction.close,derive]

/-- The optimized scheduler preserves the entire reference trace. -/
theorem close_eq {rules : List Instance} {hits : List Hit} (ok : close rules = some hits) :
    hits = Induction.close rules := by
  cases h : rules.zipIdx.foldrM enqueue {} with
  | none => simp [close,h] at ok
  | some q => exact Option.some.inj (ok.symm.trans (execution h))

theorem close_linear (rules : List Instance)
    (linear : ∀ r ∈ rules, r.needs = [] ∨ ∃ a, r.needs = [a]) :
    close rules = some (Induction.close rules) := by
  suffices ∀ todo : List Entry, (∀ e ∈ todo, e.1 ∈ rules) →
      ∃ q, todo.foldrM enqueue {} = some q by
    obtain ⟨q,ok⟩ := this rules.zipIdx (by
      intro e he
      simpa using List.mem_map_of_mem (f := Prod.fst) he)
    exact execution ok
  intro todo
  induction todo with
  | nil => exact fun _ => ⟨{},rfl⟩
  | cons e rest ih =>
    intro sub
    obtain ⟨q,ok⟩ := ih fun x hx => sub x (by simp [hx])
    rw [List.foldrM_cons,ok]
    rcases linear _ (sub e (by simp)) with base|⟨a,one⟩
    · simp [enqueue,base]
    · simp [enqueue,one]

end Law.Indexed.Queue
