import Choice
import Normative.ReportChoice

/-! Different rows may describe the same situation under different
reports. When restricting a file, retain every possible reply to each
included situation. The acceptable acts depend only on the situation. -/

namespace Realization
open Law Normative Set

/-- Finite, possibly overlapping reports. Silence can be an explicit
reply. Repeating a reply does not affect the test. -/
structure Reports (S I : Type) where
  replies : S → List I
  total : ∀ s, replies s ≠ []

namespace Reports
variable {S I J A X : Type} (K : Reports S I) (D : Reports S J)

def channel : Channel S I where
  outputs s := {i | i ∈ K.replies s}
  total s := List.exists_mem_of_ne_nil _ (K.total s)

def rows (file : List S) : List (S × I) :=
  file.flatMap fun s ↦ (K.replies s).map (s, ·)

theorem mem_rows (file : List S) (s : S) (i : I) :
    (s, i) ∈ K.rows file ↔ s ∈ file ∧ s ∈ K.channel.cell i := by
  simp [rows, channel, Channel.cell]

variable [DecidableEq I] (good : S → A → Expr X) (p : X → Bool)

/-- Use the language's policy expression on the expanded rows. -/
def policy (file : List S) (menu : List A) : Expr X :=
  Choice.policy (K.rows file) menu (fun t w ↦ .lit (decide (t.2 = w.2)))
    (fun t ↦ good t.1)

theorem eval_iff (file : List S) (menu : List A) :
    (K.policy good file menu).eval p = true ↔
      K.channel.Solves (accepted good p) {s | s ∈ file} {a | a ∈ menu} := by
  unfold policy
  rw [eval_policy_iff _ _ _ _ (see := Prod.snd) (by simp [Expr.eval]), Policy.feasible_iff]
  simp [Channel.Solves, Set.Nonempty, mem_rows, accepted]

private theorem as_list {B : Type} {F : Set B} (hf : F.Finite) :
    ∃ file : List B, F = {s | s ∈ file} := by
  exact ⟨hf.toFinset.toList, by ext; simp⟩

/-- On a finite file only finitely many reports occur. Keep one action
per realized reply to shrink even an infinite menu to a list. -/
private theorem finite_menu {L : S → Set A} {M : Set A} (file : List S)
    (ok : D.channel.Solves L {s | s ∈ file} M) :
    ∃ menu : List A, {a | a ∈ menu} ⊆ M ∧ D.channel.Solves L {s | s ∈ file} {a | a ∈ menu} := by
  let active := {j | ({s | s ∈ file} ∩ D.channel.cell j).Nonempty}
  have fin : active.Finite := by
    apply (file.flatMap D.replies).finite_toSet.subset
    rintro j ⟨s, hs, hj⟩
    exact List.mem_flatMap.mpr ⟨s, hs, hj⟩
  let _ := fin.fintype
  choose act mem safe using fun j : active ↦ ok j j.property
  obtain ⟨menu, eq⟩ := as_list (Set.finite_range act)
  refine ⟨menu, ?_⟩
  rw [← eq]
  exact ⟨by rintro _ ⟨j, rfl⟩; exact mem j,
    fun j h ↦ ⟨act ⟨j,h⟩, Set.mem_range_self _, safe ⟨j,h⟩⟩⟩

variable [DecidableEq J]

private theorem transfer_iff :
    (∀ file menu, (D.policy good file menu).eval p = true →
      (K.policy good file menu).eval p = true) ↔
    ∀ F : Set S, F.Finite → ∀ M, D.channel.Solves (accepted good p) F M →
      K.channel.Solves (accepted good p) F M := by
  simp only [eval_iff]
  constructor
  · intro h F hf M ok
    obtain ⟨file, rfl⟩ := as_list hf
    obtain ⟨menu, sub, yes⟩ := D.finite_menu file ok
    intro i hi
    obtain ⟨x, hx, safe⟩ := h file menu yes i hi
    exact ⟨x, sub hx, safe⟩
  · exact fun h file _ ↦ h _ file.finite_toSet _

/-- K preserves every policy success of D iff each essential group
that K can leave together can also be left together by D. -/
theorem substitutes_iff :
    (∀ file menu, (D.policy good file menu).eval p = true →
      (K.policy good file menu).eval p = true) ↔
    ∀ B : Set S, B.Finite → B.Nonempty → Channel.Essential (accepted good p) B →
      K.channel.Together B → D.channel.Together B :=
  (K.transfer_iff D good p).trans (Channel.substitutes_iff ..)

def identity (S : Type) : Reports S S := ⟨fun s ↦ [s], by simp⟩

/-- Against full information there is a stronger conclusion. One fixed
ranking per report can enforce acceptance on every feasible menu. -/
theorem full_information_iff [DecidableEq S] :
    (∀ file menu, ((identity S).policy good file menu).eval p = true →
      (K.policy good file menu).eval p = true) ↔
    ∃ R, K.channel.AlignedObjective (accepted good p) R := by
  have full : (identity S).channel = Channel.read id := by
    ext
    simp [identity, channel, Channel.read]
  rw [transfer_iff, full, Channel.aligned_iff_substitutes_id]

end Reports
end Realization
