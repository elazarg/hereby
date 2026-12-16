import Kernel
import Law.Compatibility

/-! One action per realized observation. Failure sets transpose the
    action table so the ordinary compatibility checker can explain
    why several scenarios cannot share an action. -/
namespace Conditional

open Law.Compatibility
section
variable {W A : Type} [DecidableEq W]

/-- For each candidate, list the scenarios in which it fails. -/
def failures (worlds : List W) (menu : List A) (good : W → A → Bool) :=
  menu.map fun a => worlds.filter (fun w => !(good w a))

theorem common_iff (worlds : List W) (menu : List A) (good : W → A → Bool) :
    possible (failures worlds menu good) worlds = true ↔
      ∃ a ∈ menu, ∀ w ∈ worlds, good w a = true := by
  simp [failures, possible, meets, List.any_eq_true, List.all_eq_true]
  grind

/-- An obstruction blocks each alternative. Removing any one member lets an
    alternative through. Use distinct scenario identifiers. -/
theorem core_iff (worlds : List W) (menu : List A) (good : W → A → Bool) (core : List W)
    (sub : core ⊆ worlds) :
    irreducible (failures worlds menu good) core = true ↔
      (∀ a ∈ menu, ∃ w ∈ core, good w a = false) ∧
      (∀ w ∈ core, ∃ a ∈ menu, ∀ v ∈ core.erase w, good v a = true) := by
  have test (a : A) (cs : List W) (h : cs ⊆ worlds) :
      meets cs (worlds.filter fun w => !(good w a)) = true ↔
        ∀ w ∈ cs, good w a = true := by
    simp [meets, List.all_eq_true]
    grind
  rw [irreducible_iff]
  have e (w : W) : core.erase w ⊆ worlds := List.Subset.trans (List.erase_subset ..) sub
  constructor
  · rintro ⟨fail,ok⟩
    constructor
    · intro a ha
      have f := fail _ (List.mem_map_of_mem (f := fun a => worlds.filter (fun w => !(good w a))) ha)
      apply Classical.byContradiction
      intro bad
      have p := (test a core sub).mpr (by grind)
      simp [p] at f
    · intro w hw
      obtain ⟨row,hr,yes⟩ := ok w hw
      obtain ⟨a,ha,rfl⟩ := List.mem_map.mp hr
      exact ⟨a,ha,(test a _ (e w)).mp yes⟩
  · rintro ⟨fail,ok⟩
    constructor
    · intro row hr
      obtain ⟨a,ha,rfl⟩ := List.mem_map.mp hr
      obtain ⟨w,hw,miss⟩ := fail a ha
      exact Bool.eq_false_iff.mpr (fun h => by simpa [miss] using (test a _ sub).mp h w hw)
    · intro w hw
      obtain ⟨a,ha,yes⟩ := ok w hw
      exact ⟨_,List.mem_map_of_mem ha,(test a _ (e w)).mpr yes⟩

private theorem shrink {rows : List (List W)} (d : List W)
    (no : possible rows d = false) : ∃ k : List W, k ⊆ d ∧ irreducible rows k = true := by
  by_cases next : ∃ w ∈ d, possible rows (d.erase w) = false
  · obtain ⟨w,hw,bad⟩ := next
    obtain ⟨k,sub,hk⟩ := shrink (d.erase w) bad
    exact ⟨k,List.Subset.trans sub (List.erase_subset ..),hk⟩
  · refine ⟨d,List.Subset.refl d,?_⟩
    simp [irreducible,no,List.all_eq_true]
    grind
termination_by d.length
decreasing_by
  rw [List.length_erase_of_mem hw]
  have := List.length_pos_of_mem hw
  omega

variable {S : Type} [DecidableEq S]

/-- Any two scenarios with the same signal must use the same response. -/
def enough (worlds : List W) (menu : List A) (good : W → A → Bool) (see : W → S) :=
  ∀ s ∈ worlds.map see, ∃ a ∈ menu, ∀ w ∈ worlds, see w = s → good w a = true

/-- Compile an observation-dependent choice to a condition. The observation
    and the acceptable actions may both depend on remaining parameters.
    A policy requires at least one scenario. -/
def policy {X : Type} (worlds : List W) (menu : List A)
    (same : W → W → Expr X) (good : W → A → Expr X) : Expr X :=
  .all [.lit (!worlds.isEmpty), .all (worlds.map fun w =>
    .any (menu.map fun a =>
      .all (worlds.map fun t => .any [.neg (same t w), good t a])))]

omit [DecidableEq W] [DecidableEq S] in
theorem eval_policy {X : Type} (worlds : List W) (menu : List A)
    (same : W → W → Expr X) (good : W → A → Expr X)
    (p : X → Bool) (on : String → Bool) (see : W → S)
    (view : ∀ t w, (same t w).eval p on = true ↔ see t = see w) :
    (policy worlds menu same good).eval p on = true ↔
      worlds ≠ [] ∧ enough worlds menu (fun t a => (good t a).eval p on) see := by
  have impl (P Q : Prop) : (¬P ∨ Q) ↔ (P → Q) := by grind
  simp [policy, Expr.eval, enough, Expr.eval_any_map menu, ← Bool.not_eq_true, view, impl]

private theorem enough_iff (worlds : List W) (menu : List A) (good : W → A → Bool)
    (see : W → S) :
    enough worlds menu good see ↔
    ∀ k : List W, k ⊆ worlds → irreducible (failures worlds menu good) k = true →
      ∀ s ∈ worlds.map see, ∃ w ∈ k, see w ≠ s := by
  constructor
  · intro h k sub bad s hs
    obtain ⟨a,ha,ok⟩ := h s hs
    obtain ⟨w,hw,no⟩ := ((core_iff worlds menu good k sub).mp bad).1 a ha
    exact ⟨w,hw, fun eq => by simpa [no] using ok w (sub hw) eq⟩
  · intro h s hs
    let group := worlds.filter (fun w => see w == s)
    have valid : group ⊆ worlds := fun _ hw => (List.mem_filter.mp hw).1
    have yes : possible (failures worlds menu good) group = true := by
      rw [← Bool.not_eq_false]
      intro no
      obtain ⟨k,sub,bad⟩ := shrink group no
      obtain ⟨w,hw,neq⟩ := h k (List.Subset.trans sub valid) bad s hs
      exact neq (beq_iff_eq.mp (List.mem_filter.mp (sub hw)).2)
    obtain ⟨row,hr,ok⟩ := List.any_eq_true.mp yes
    obtain ⟨a,ha,rfl⟩ := List.mem_map.mp hr
    refine ⟨a,ha,?_⟩
    simp [meets,List.all_eq_true,group] at ok
    grind

/-- For a nonempty menu, the signal suffices iff it separates at least
    two scenarios in every inclusion-minimal obstruction. -/
theorem separates_iff (worlds : List W) (menu : List A) (good : W → A → Bool)
    (see : W → S) (nonempty : menu ≠ []) :
    enough worlds menu good see ↔
    ∀ k : List W, k ⊆ worlds → irreducible (failures worlds menu good) k = true →
      ∃ w ∈ k, ∃ v ∈ k, see w ≠ see v := by
  rw [enough_iff]
  constructor
  · intro h k sub bad
    obtain ⟨a,ha⟩ := List.exists_mem_of_ne_nil menu nonempty
    obtain ⟨v,hv,_⟩ := ((core_iff worlds menu good k sub).mp bad).1 a ha
    obtain ⟨w,hw,ne⟩ := h k sub bad (see v) (List.mem_map_of_mem (sub hv))
    exact ⟨w,hw,v,hv,ne⟩
  · intro h k sub bad s _
    obtain ⟨w,hw,v,hv,ne⟩ := h k sub bad
    by_cases eq : see w = s
    · exact ⟨v,hv,fun e => ne (eq.trans e.symm)⟩
    · exact ⟨w,hw,eq⟩

end

/-- A reporter sees a signal and may freely design a message of k labels.
    Each possible action covers the signals at which it is safe. A message
    scheme exists exactly when k such sets cover the signal space. Use W
    for admitted worlds, S for realized signals and A for available actions.
    With the identity view the sets cover worlds directly. -/
theorem labels_iff_cover {W S A : Type} (k : Nat) (view : W → S) (good : W → A → Prop) :
    (∃ send : S → Fin k, ∃ act : Fin k → A, ∀ w, good w (act (send (view w)))) ↔
    (∃ actions : Fin k → A, ∀ s, ∃ i, ∀ w, view w = s → good w (actions i)) := by
  constructor
  · rintro ⟨send,act,h⟩
    exact ⟨act,fun s => ⟨send s,fun w eq => eq ▸ h w⟩⟩
  · rintro ⟨actions,cover⟩
    exact ⟨fun s => Classical.choose (cover s), actions, fun w =>
      Classical.choose_spec (cover (view w)) w rfl⟩

/-! The three scenarios forbid one action each. Each report suffices, yet
    every common coarsening identifies all three scenarios. -/
namespace Triple

inductive W where | a | b | c
  deriving DecidableEq
open W

def x : W → Bool | a => true | _ => false
def y : W → Bool | b => true | _ => false
def canChoose {S : Type} (v : W → S) := ∃ f : S → W, ∀ w, f (v w) ≠ w

def coarser {S : Type} (v : W → S) (u : W → Bool) :=
  ∀ w t, u w = u t → v w = v t

theorem either_suffices : canChoose x ∧ canChoose y := by
  constructor
  · exact ⟨fun s => if s then b else a, by intro w; cases w <;> decide⟩
  · exact ⟨fun s => if s then a else b, by intro w; cases w <;> decide⟩

theorem no_common_coarsening {S : Type} (v : W → S)
    (hx : coarser v x) (hy : coarser v y) : ¬canChoose v := by
  rintro ⟨f, ok⟩
  have constant : ∀ w, v w = v c := by
    intro w
    cases w with
    | a => exact hy a c rfl
    | b => exact hx b c rfl
    | c => rfl
  exact ok (f (v c)) (congrArg f (constant (f (v c))))

end Triple
end Conditional
