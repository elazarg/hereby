import Law.Choice
import Normative.Policy
import Normative.Guidance

/-! A one-step policy at a fixed assignment. Each action tuple has a truth value
independent of the menu. The file and the menu may be empty or repeat entries. -/

namespace Realization

open Law Normative

variable {W A X I J : Type}

/-- Restrict an available menu to the action tuples true in this case. -/
def tupleGuidance (L : Set A) : Guidance A where
  choose M := M ∩ L
  subset _ := Set.inter_subset_left

/-- A fixed set of true tuples represents exactly the rules determined by
singleton permissions, for all menus including infinite ones. -/
theorem tupleGuidance_iff (C : Guidance A) :
    (∃ L, C = tupleGuidance L) ↔
      ∀ M a, a ∈ M → (a ∈ C.choose M ↔ a ∈ C.choose {a}) := by
  constructor
  · rintro ⟨L, rfl⟩ M a ha
    simp [tupleGuidance, ha]
  · intro h
    refine ⟨{a | a ∈ C.choose {a}}, ?_⟩
    apply Guidance.ext
    funext M
    exact Set.ext fun a =>
      ⟨fun ha => ⟨C.subset M ha, (h M a (C.subset M ha)).mp ha⟩,
       fun ha => (h M a ha.1).mpr ha.2⟩

/-- An equivalent test compares two orders of applying a permission filter.
Screening the answer for permission commutes with restricting the menu. -/
theorem tupleGuidance_screen_iff (C : Guidance A) :
    (∃ L, C = tupleGuidance L) ↔ ∀ P M, C.choose M ∩ P = C.choose (M ∩ P) := by
  rw [Guidance.screen_all_iff]
  constructor
  · rintro ⟨L, rfl⟩ M
    simp [tupleGuidance]
  · exact fun h ↦ ⟨C.choose Set.univ, Guidance.ext (funext h)⟩

def accepted (good : W → A → Expr X) (p : X → Bool) (w : W) : Set A :=
  {a | (good w a).eval p = true}

variable (good : W → A → Expr X) (p : X → Bool)
    {same other : W → W → Expr X} {see : W → I} {look : W → J}

/-- Each realized report needs some common permitted action. -/
theorem eval_policy_iff (worlds : List W) (menu : List A)
    (view : ∀ t w, (same t w).eval p = true ↔ see t = see w) :
    (Choice.policy worlds menu same good).eval p = true ↔
      Policy.Feasible see (accepted good p) {w | w ∈ worlds} {a | a ∈ menu} := by
  rw [Choice.eval_policy worlds menu same good p see view, Policy.feasible_iff]
  simp only [Choice.enough, List.mem_map, Set.mem_image, Set.mem_ofPred_eq, accepted]

/-- Reading permission from the actual menu gives the same answer. -/
theorem eval_policy_guidance_iff (worlds : List W) (menu : List A)
    (view : ∀ t w, (same t w).eval p = true ↔ see t = see w) :
    (Choice.policy worlds menu same good).eval p = true ↔
      Policy.Feasible see (fun w => (tupleGuidance (accepted good p w)).choose {a | a ∈ menu})
        {w | w ∈ worlds} {a | a ∈ menu} := by
  rw [eval_policy_iff good p worlds menu view, Policy.feasible_iff, Policy.feasible_iff]
  exact forall_congr' fun _ => forall_congr' fun _ => exists_congr fun _ =>
    ⟨fun ⟨ha, h⟩ => ⟨ha, fun w hw he => ⟨ha, h w hw he⟩⟩,
     fun ⟨ha, h⟩ => ⟨ha, fun w hw he => (h w hw he).2⟩⟩

/-- Two report systems give the same Boolean policy answers on all lists
iff they separate the same cases with incomparable sets of accepted actions. -/
theorem same_policies_iff (v : ∀ t w, (same t w).eval p = true ↔ see t = see w)
    (u : ∀ t w, (other t w).eval p = true ↔ look t = look w) :
    (∀ worlds menu, (Choice.policy worlds menu same good).eval p =
      (Choice.policy worlds menu other good).eval p) ↔
    ∀ s t, IncompRel (· ⊆ ·) (accepted good p s) (accepted good p t) →
      (see s = see t ↔ look s = look t) := by
  simp only [Bool.eq_iff_iff, eval_policy_iff good p _ _ v, eval_policy_iff good p _ _ u]
  constructor
  · intro h s t hst
    obtain ⟨x, hx, hxt⟩ := Set.not_subset.mp hst.1
    obtain ⟨y, hy, hys⟩ := Set.not_subset.mp hst.2
    have pair := h [s, t] [x, y]
    simp only [List.mem_cons, List.not_mem_nil, or_false] at pair
    exact not_iff_not.mp <| (Policy.feasible_pair_iff see hx hxt hy hys).symm.trans
      (pair.trans (Policy.feasible_pair_iff look hx hxt hy hys))
  · intro h worlds menu
    exact (Policy.same_tasks_iff see look _).mpr h _ worlds.finite_toSet _

end Realization
