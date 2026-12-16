import Law.Modal

/-! One cooperating actor controls a round. A single signal-indexed policy
    must work at every possible point, including every external reply.
    Subsequent actors receive the whole family, each with their own view. -/
namespace Law.Modal

structure Round (X Y Signal Move : Type) where
  see : X → Signal
  menu : List Move
  next : X → Move → List Y

namespace Round

variable {X Y S M : Type} [DecidableEq S] [DecidableEq M]

abbrev Plan (S M : Type) := List (S × M)

/-- Enumerate a move for each distinct reachable signal. -/
private def assign (menu : List M) : List S → List (Plan S M)
  | [] => [[]]
  | s :: ss =>
    let rest := assign menu ss
    menu.flatMap fun m => rest.map ((s,m) :: ·)

def plans (r : Round X Y S M) (xs : List X) :=
  assign r.menu (xs.map r.see).eraseDups

/-- A candidate must have an enabled move in every world. Empty successor
    lists mean unavailable moves. Model a possible refusal as a real successor. -/
def enabled (r : Round X Y S M) (xs : List X) (f : S → Option M) :=
  !xs.isEmpty && xs.all fun x =>
    (f (r.see x)).any fun m => r.menu.contains m && !(r.next x m).isEmpty

def outcomes (r : Round X Y S M) (xs : List X) (f : S → Option M) :=
  xs.flatMap fun x => (f (r.see x)).toList.flatMap (r.next x)

omit [DecidableEq S] [DecidableEq M] in
theorem mem_outcomes {r : Round X Y S M} {xs : List X} {f : S → Option M} {y : Y} :
    y ∈ r.outcomes xs f ↔ ∃ x ∈ xs, ∃ m, f (r.see x) = some m ∧ y ∈ r.next x m := by
  simp [outcomes,List.mem_flatMap]

def branches (r : Round X Y S M) (xs : List X) : List (Plan S M × List Y) :=
  (r.plans xs).filterMap fun plan =>
    let f := fun s => plan.lookup s
    if r.enabled xs f then some (plan,r.outcomes xs f) else none

private theorem branch_sound {r : Round X Y S M} {xs : List X} {p : Plan S M} {ys : List Y}
    (mem : (p,ys) ∈ r.branches xs) :
    r.enabled xs (fun s => p.lookup s) = true ∧ ys = r.outcomes xs (fun s => p.lookup s) := by
  obtain ⟨plan,_,eq⟩ := List.mem_filterMap.mp mem
  dsimp only at eq
  split at eq
  next valid => cases eq; exact ⟨valid,rfl⟩
  next => contradiction

/-- Existential choice is outside the continuation on the entire family.
    In particular a later actor cannot branch on a private reply by accident. -/
def force (r : Round X Y S M) : Operator (List X) (List Y) :=
  possible fun xs => (r.branches xs).map Prod.snd

def witness (r : Round X Y S M) (q : Test (List Y)) (xs : List X) :=
  (r.branches xs).find? fun b => q b.2

theorem witness_sound {r : Round X Y S M} {q : Test (List Y)} {xs : List X}
    {p : Plan S M} {ys : List Y} (ok : r.witness q xs = some (p,ys)) :
    r.enabled xs (fun s => p.lookup s) = true ∧
    ys = r.outcomes xs (fun s => p.lookup s) ∧ q ys = true := by
  unfold witness at ok
  obtain ⟨valid,eq⟩ := branch_sound (List.mem_of_find?_eq_some ok)
  have success := List.find?_some ok
  exact ⟨valid,eq,success⟩

theorem witness_iff (r : Round X Y S M) (q : Test (List Y)) (xs : List X) :
    (r.witness q xs).isSome = true ↔ r.force.eval q xs = true := by
  simp [witness,force,possible,List.find?_isSome,List.any_eq_true]

omit [DecidableEq M] in
private theorem represent (menu : List M) (signals : List S) (f : S → Option M)
    (total : ∀ s ∈ signals, ∃ m ∈ menu, f s = some m) :
    ∃ plan ∈ assign menu signals, ∀ s ∈ signals, plan.lookup s = f s := by
  induction signals with
  | nil => exact ⟨[],by simp [assign],by simp⟩
  | cons s ss ih =>
    obtain ⟨m,hm,eq⟩ := total s (by simp)
    obtain ⟨p,hp,agrees⟩ := ih fun t ht => total t (by simp [ht])
    refine ⟨(s,m) :: p, List.mem_flatMap.mpr ⟨m,hm,List.mem_map.mpr ⟨p,hp,rfl⟩⟩,?_⟩
    intro t ht
    by_cases h : t = s
    · simp [h,eq]
    · simp [List.lookup_cons,show (t == s) = false by simp [h],agrees t ((List.mem_cons.mp ht).resolve_left h)]

omit [DecidableEq S] in
theorem enabled_iff (r : Round X Y S M) (xs : List X) (f : S → Option M) :
    r.enabled xs f = true ↔ xs ≠ [] ∧
      ∀ x ∈ xs, ∃ m ∈ r.menu, f (r.see x) = some m ∧ r.next x m ≠ [] := by
  simp only [enabled,Bool.and_eq_true,Bool.not_eq_true',List.isEmpty_eq_false_iff,List.all_eq_true]
  apply and_congr_right
  intro _
  apply forall_congr'
  intro x
  apply forall_congr'
  intro _
  cases f (r.see x) <;> simp <;> grind

/-- The executable search agrees with quantification over arbitrary
    signal functions. No condition is imposed at unreachable signals. -/
theorem force_iff (r : Round X Y S M) (q : Test (List Y)) (xs : List X) :
    r.force.eval q xs = true ↔ ∃ f : S → Option M,
      r.enabled xs f = true ∧ q (r.outcomes xs f) = true := by
  simp only [force,possible,List.any_map,List.any_eq_true,Function.comp_apply]
  constructor
  · rintro ⟨⟨p,ys⟩,mem,ok⟩
    obtain ⟨yes,rfl⟩ := branch_sound mem
    exact ⟨(fun s => p.lookup s),yes,ok⟩
  · rintro ⟨f,yes,ok⟩
    obtain ⟨ne,live⟩ := (enabled_iff r xs f).mp yes
    have total : ∀ s ∈ (xs.map r.see).eraseDups, ∃ m ∈ r.menu, f s = some m := by
      intro s hs
      obtain ⟨x,hx,rfl⟩ := List.mem_map.mp (List.mem_eraseDups.mp hs)
      obtain ⟨m,hm,e,_⟩ := live x hx
      exact ⟨m,hm,e⟩
    obtain ⟨p,hp,agrees⟩ := represent _ _ _ total
    have same : ∀ x ∈ xs, p.lookup (r.see x) = f (r.see x) := fun x hx =>
      agrees _ (List.mem_eraseDups.mpr (List.mem_map_of_mem hx))
    have valid : r.enabled xs (fun s => p.lookup s) = true := by
      apply (enabled_iff _ _ _).mpr
      exact ⟨ne,fun x hx => by rw [same x hx]; exact live x hx⟩
    have paths : r.outcomes xs (fun s => p.lookup s) = r.outcomes xs f := by
      simp only [outcomes,List.flatMap_def]
      congr 1
      apply List.map_congr_left
      intro x hx
      simp only [same x hx]
    exact ⟨(p,r.outcomes xs f),List.mem_filterMap.mpr ⟨p,hp,by simp [valid,paths]⟩,ok⟩

/-- Both policies may be fixed in advance. The second policy must be
    enabled on the entire family produced by the first. -/
theorem force_comp_iff {Z T N : Type} [DecidableEq T] [DecidableEq N]
    (r : Round X Y S M) (t : Round Y Z T N) (q : Test (List Z)) (xs : List X) :
    (r.force.comp t.force).eval q xs = true ↔
      ∃ (f : S → Option M) (g : T → Option N), r.enabled xs f = true ∧
        t.enabled (r.outcomes xs f) g = true ∧ q (t.outcomes (r.outcomes xs f) g) = true := by
  simp only [Operator.comp,force_iff]
  constructor
  · rintro ⟨f,hf,g,hg,ok⟩
    exact ⟨f,g,hf,hg,ok⟩
  · rintro ⟨f,g,hf,hg,ok⟩
    exact ⟨f,hf,g,hg,ok⟩

/-- Close the last round with a pointwise goal. Every possible reply must
    satisfy it, and the same signal must always select the same move. -/
theorem force_all_iff (r : Round X Y S M) (p : Test Y) (xs : List X) :
    (r.force.comp (necessary id)).eval p xs = true ↔ xs ≠ [] ∧
      ∃ f : S → Option M, ∀ x ∈ xs, ∃ m ∈ r.menu, f (r.see x) = some m ∧
        r.next x m ≠ [] ∧ ∀ y ∈ r.next x m, p y = true := by
  simp only [Operator.comp,force_iff,enabled_iff,necessary_iff,id_eq]
  constructor
  · rintro ⟨f,⟨ne,live⟩,_,all⟩
    refine ⟨ne,f,fun x hx => ?_⟩
    obtain ⟨m,hm,eq,next⟩ := live x hx
    exact ⟨m,hm,eq,next,fun y hy => all y (mem_outcomes.mpr ⟨x,hx,m,eq,hy⟩)⟩
  · rintro ⟨ne,f,works⟩
    refine ⟨f,⟨ne,fun x hx => ?_⟩,?_,?_⟩
    · obtain ⟨m,hm,eq,next,_⟩ := works x hx
      exact ⟨m,hm,eq,next⟩
    · obtain ⟨x,hx⟩ := List.exists_mem_of_ne_nil _ ne
      obtain ⟨m,_,eq,next,_⟩ := works x hx
      obtain ⟨y,hy⟩ := List.exists_mem_of_ne_nil _ next
      exact List.ne_nil_of_mem (mem_outcomes.mpr ⟨x,hx,m,eq,hy⟩)
    · intro y hy
      obtain ⟨x,hx,m,eq,h⟩ := mem_outcomes.mp hy
      obtain ⟨n,_,selected,_,all⟩ := works x hx
      rw [Option.some.inj (eq.symm.trans selected)] at h
      exact all y h

end Round
end Law.Modal
