import Conflicts

/-!
A quota version of the audit criterion, specialized to the signed
observations of a reading. The same voters answer all the questions.
See Dietrich and List, Judgment Aggregation by Quota Rules.
-/

namespace Realization.Reading
open Normative Set

variable {Q S E N A : Type} {X : A → Type} (r : Reading Q S E N X)
  (C : Set (System S E N X))

/-- Keep an entry only if strictly fewer than one in k voters dissent.
Every file of retained entries must have a single explanation. -/
def Quota (k n : ℕ) : Prop :=
  ∀ (f : Fin n → System S E N X), (∀ i, f i ∈ C) →
    ∀ F : Set (Q × Bool),
      (∀ e ∈ F, k * {i | e ∉ r.observations (f i)}.ncard < n) → r.Compatible C F

private theorem dissent_bound {B : Type} [Finite B] {k n : ℕ}
    (miss : B → Set (Fin n)) (G : Set B)
    (each : ∀ e ∈ G, k * (miss e).ncard < n) :
    k * (⋃ e ∈ G, miss e).ncard ≤ G.ncard * (n - 1) := by
  induction G, G.toFinite using Set.Finite.induction_on with
  | empty => simp
  | @insert e G out _ ih =>
    rw [biUnion_insert, ncard_insert_of_notMem out, Nat.add_mul, Nat.one_mul]
    refine (Nat.mul_le_mul_left k (ncard_union_le _ _)).trans ?_
    rw [Nat.mul_add, Nat.add_comm]
    exact Nat.add_le_add (ih (fun x hx => each x (mem_insert_of_mem _ hx)))
      (Nat.le_sub_one_of_lt (each e (mem_insert _ _)))

variable [Finite Q] {k n : ℕ}

/-- Among at most k retained claims there is a voter supporting them all. -/
theorem quota_of_audit (audit : r.Audits C k) (hk : 0 < k) (hn : 0 < n) :
    r.Quota C k n := by
  intro f hf F keep
  apply audit
  intro G sub size
  let miss := fun e : Q × Bool => {i | e ∉ r.observations (f i)}
  have bound := dissent_bound (k := k) miss G (fun e he => keep e (sub he))
  have small := (bound.trans (Nat.mul_le_mul_right _ size)).trans_lt
    (Nat.mul_lt_mul_of_pos_left (Nat.sub_lt hn Nat.one_pos) hk)
  by_contra impossible
  have all : (⋃ e ∈ G, miss e) = univ := by
    apply eq_univ_of_forall
    intro i
    by_contra outside
    exact impossible ⟨f i, hf i, fun e he => by
      by_contra no
      exact outside (mem_biUnion he (show i ∈ miss e from no))⟩
  rw [all, ncard_univ, Nat.card_fin] at small
  exact (Nat.lt_irrefl _ small)

/-- For the converse just k+1 voters suffice. On a large file, let each
voter explain everything except a different single entry. -/
theorem audit_of_quota (vote : r.Quota C k (k + 1)) : r.Audits C k := by
  classical
  intro F
  induction F using (measure (fun G : Set (Q × Bool) => G.ncard)).wf.induction with
  | _ F ih =>
    intro small
    by_cases size : F.ncard ≤ k
    · exact small F Subset.rfl size
    obtain ⟨D, sub, fin, card⟩ := exists_subset_ncard_eq (s := F) (k := k + 1) (by omega)
    let idx := (Finset.equivFinOfCardEq (s := fin.toFinset)
      ((ncard_eq_toFinset_card D fin).symm.trans card)).symm
    let omitted (i : Fin (k + 1)) := (idx i).val
    have one (i : Fin (k + 1)) : r.Compatible C (F \ {omitted i}) := by
      have hi := sub (fin.mem_toFinset.mp (idx i).property)
      apply ih (F \ {omitted i}) _ (fun G hG => small G (hG.trans sdiff_subset))
      change (F \ {omitted i}).ncard < F.ncard
      rw [ncard_sdiff_singleton_of_mem hi]
      omega
    unfold Compatible at one
    choose f hf ok using one
    apply vote f hf
    intro e he
    have missing (i : Fin (k + 1)) (h : e ∉ r.observations (f i)) : e = omitted i :=
      Classical.byContradiction fun ne => h (ok i ⟨he, ne⟩)
    have bound : {i | e ∉ r.observations (f i)}.ncard ≤ 1 := by
      rw [ncard_le_one]
      exact fun i hi j hj =>
        idx.injective (Subtype.ext ((missing i hi).symm.trans (missing j hj)))
    exact Nat.lt_succ_of_le (by simpa using Nat.mul_le_mul_left k bound)

theorem audit_iff_quota (hk : 0 < k) :
    r.Audits C k ↔ ∀ n, 0 < n → r.Quota C k n :=
  ⟨fun a _ hn => r.quota_of_audit C a hk hn, fun v => r.audit_of_quota C (v _ (Nat.succ_pos _))⟩

end Realization.Reading

namespace Realization.Registry

theorem majority_carry {n : ℕ} (hn : 0 < n) : reading.Quota carrying 2 n :=
  reading.quota_of_audit _ audit_carry (by decide) hn

theorem supermajority {n : ℕ} (hn : 0 < n) : reading.Quota rules.models 3 n :=
  reading.quota_of_audit _ audit (by decide) hn

theorem majority_can_fail : ¬reading.Quota rules.models 2 3 := by
  intro h
  have bad : 3 ≤ 2 := minimum_audit.2 (reading.audit_of_quota _ h)
  omega

end Realization.Registry
