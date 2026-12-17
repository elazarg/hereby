import Audit
import Carry

/-! How many signed answers can be needed to expose a contradiction?
Unlike identification, this ranges over arbitrary partial answer tables. -/

namespace Realization.Registry
open Normative Set Claim Day

abbrev Entry := Question × Bool
def carrying : Set Account := {k ∈ rules.models | Carries k}

private def fits {I : Type} (tag : Question → Option I) (p : I → Bool) (e : Entry) : Prop :=
  (∃ j, tag e.1 = some j ∧ p j = true) ↔ e.2 = true

private theorem observes {k : Account} (hk : k ∈ rules.models) {p : Key → Bool}
    (he : k.force = unpack p) (e : Entry) :
    e ∈ reading.observations k ↔ fits key p e :=
  iff_congr (reads hk he e.1) Iff.rfl

private theorem observes_carry {k : Account} (hk : k ∈ rules.models) {a : Opening → Bool}
    (he : k.force = unpack (carry a)) (e : Entry) :
    e ∈ reading.observations k ↔ fits openingKey a e := by
  rw [observes hk he]
  unfold fits openingKey
  cases key e.1 with
  | none => simp
  | some j =>
    cases j with
    | opening => simp [carry]
    | later c => cases c <;> simp [carry]

/-- Independent Boolean coordinates with some constant false questions.
Use true as the default. Pairwise compatibility, including a record
paired with itself, suffices to extend the file. -/
private theorem complete {I : Type} {tag : Question → Option I} {F : Set Entry}
    (pairs : ∀ e ∈ F, ∀ f ∈ F, ∃ p, fits tag p e ∧ fits tag p f) :
    ∃ p, (∀ j, p j ≠ true → ∃ e ∈ F, tag e.1 = some j ∧ e.2 ≠ true) ∧
      ∀ e ∈ F, fits tag p e := by
  classical
  let p := fun j ↦ decide (∀ e ∈ F, tag e.1 = some j → e.2 = true)
  refine ⟨p, ?_, fun e he ↦ ⟨?_, ?_⟩⟩
  · intro j missing
    by_contra! all
    exact missing (decide_eq_true all)
  · rintro ⟨j, hj, h⟩
    exact of_decide_eq_true h e he hj
  · intro yes
    obtain ⟨a, ha, _⟩ := pairs e he e he
    obtain ⟨j, hj, _⟩ := ha.mpr yes
    refine ⟨j, hj, decide_eq_true ?_⟩
    intro f hf hit
    obtain ⟨b, eb, fb⟩ := pairs e he f hf
    obtain ⟨i, hi, hb⟩ := eb.mpr yes
    exact fb.mp ⟨i, hit.trans (hj.symm.trans hi), hb⟩

private theorem two (e f : Entry) : ({e,f} : Set Entry).ncard ≤ 2 :=
  (ncard_insert_le _ _).trans (by simp)

/-- With known effects every nonconstant answer just reads one opening bit. -/
theorem audit_carry : reading.Audits carrying 2 := by
  intro F small
  have pairs : ∀ e ∈ F, ∀ f ∈ F, ∃ a, fits openingKey a e ∧ fits openingKey a f := by
    intro e he f hf
    obtain ⟨k, ⟨hk, effect⟩, ok⟩ := small _ (pair_subset he hf) (two e f)
    obtain ⟨a, ha⟩ := (carries_iff hk).mp effect
    exact ⟨a, (observes_carry hk ha e).mp (ok (by simp)),
      (observes_carry hk ha f).mp (ok (by simp))⟩
  obtain ⟨a, _, all⟩ := complete pairs
  obtain ⟨k, hk, ha⟩ := opening_possible a
  exact ⟨k, ⟨hk, (carries_iff hk).mpr ⟨a, ha⟩⟩,
    fun e he ↦ (observes_carry hk ha e).mpr (all e he)⟩

/-- Without opening rent under the genuine signature no filing can count.
So every such account satisfies the carry condition vacuously. -/
private theorem no_grant {k : Account} (hk : k ∈ rules.models) {e : Entry}
    (keyed : key e.1 = some (.opening true (.due rent))) (no : e.2 ≠ true)
    (seen : e ∈ reading.observations k) : Carries k := by
  obtain ⟨p, hp⟩ := coordinates hk
  have absent : Standard.due rent ∉ k.force (true, first) := by
    rw [hp]
    exact fun h ↦ no ((observes hk hp e).mp seen |>.mp ⟨_, keyed, h⟩)
  rintro ⟨b,d⟩ c t step
  rw [hk.2.2] at step
  obtain ⟨⟨day,_⟩, _, live, rfl, hc, hb⟩ := step
  change c = rent at hc
  change b = true at hb
  change d = filed c at day
  subst d b c
  exact (absent live).elim

/-- Either opening rent can be set true, or one negative answer forces
inertia. In the latter case attach that answer to each pair. -/
theorem audit : reading.Audits rules.models 3 := by
  intro F small
  have pairs : ∀ e ∈ F, ∀ f ∈ F, ∃ p, fits key p e ∧ fits key p f := by
    intro e he f hf
    obtain ⟨k, hk, ok⟩ := small _ (pair_subset he hf) ((two e f).trans (by decide))
    obtain ⟨p, hp⟩ := coordinates hk
    exact ⟨p, (observes hk hp e).mp (ok (by simp)), (observes hk hp f).mp (ok (by simp))⟩
  obtain ⟨p, defaultTrue, all⟩ := complete pairs
  by_cases grant : p (.opening true (.due rent)) = true
  · obtain ⟨k, hk, hp⟩ := realize p (fun no ↦ (no grant).elim)
    exact ⟨k, hk, fun e he ↦ (observes hk hp e).mpr (all e he)⟩
  · obtain ⟨e, he, keyed, no⟩ := defaultTrue _ grant
    have fit : reading.Compatible carrying F := by
      apply audit_carry
      intro G sub size
      obtain ⟨k, hk, ok⟩ := small _ (insert_subset he sub)
        ((ncard_insert_le e G).trans (Nat.succ_le_succ size))
      exact ⟨k, ⟨hk, no_grant hk keyed no (ok (mem_insert e G))⟩, (subset_insert e G).trans ok⟩
    obtain ⟨k, hk, ok⟩ := fit
    exact ⟨k, hk.1, ok⟩

/-- An arbitrary executable model realizes this scheme iff its outputs
are valid and every selection of at most three answers has an explanation. -/
theorem represents_iff_triples (m : Law.Model) :
    reading.Represents m rules ↔ reading.Valid m ∧
      ∀ file : Set Question, file.ncard ≤ 3 →
        reading.Compatible rules.models (reading.entries m file) :=
  reading.represents_iff_samples audit m

/- Sharpness. The repairs claim disappears at the first filing. This
is possible only when rent can be released and effects are unspecified. -/
private def absent : Entry := ((true, .live rent first), false)
private def before : Entry := ((true, .live repairs first), true)
private def after : Entry := ((true, .live repairs second), false)

private theorem unchanged : ¬ reading.Compatible carrying {before, after} := by
  rintro ⟨k, ⟨hk, effect⟩, fit⟩
  obtain ⟨a, ha⟩ := (carries_iff hk).mp effect
  have yes := (observes_carry hk ha before).mp (fit (by simp))
  have no := (observes_carry hk ha after).mp (fit (by simp))
  simp [fits, before, after, openingKey, key, position] at yes no
  exact Bool.false_ne_true (no.symm.trans yes)

private theorem impossible : ¬ reading.Compatible rules.models {absent, before, after} := by
  rintro ⟨k, hk, fit⟩
  have effect := no_grant (e := absent) hk rfl (by decide) (fit (by simp))
  exact unchanged ⟨k, ⟨hk, effect⟩, (subset_insert _ _).trans fit⟩

private theorem live : reading.Compatible carrying {absent, before} := by
  obtain ⟨k, hk, ha⟩ := opening_possible (fun i ↦ i.2 == .due repairs)
  refine ⟨k, ⟨hk, (carries_iff hk).mpr ⟨_, ha⟩⟩, ?_⟩
  rw [pair_subset_iff, observes_carry hk ha, observes_carry hk ha]
  simp [fits, absent, before, openingKey, key, position]

private theorem gone : reading.Compatible carrying {absent, after} := by
  obtain ⟨k, hk, ha⟩ := opening_possible (fun _ ↦ false)
  refine ⟨k, ⟨hk, (carries_iff hk).mpr ⟨_, ha⟩⟩, ?_⟩
  rw [pair_subset_iff, observes_carry hk ha, observes_carry hk ha]
  simp [fits, absent, after]

private theorem changed : reading.Compatible rules.models {before, after} := by
  obtain ⟨k, hk, he⟩ := alternative (.later repairs)
  refine ⟨k, hk, ?_⟩
  rw [pair_subset_iff, observes hk he, observes hk he]
  simp [fits, before, after, key, position, flip, target]

private theorem necessary {F G : Set Entry} {e : Entry} {C D : Set Account}
    (bad : ¬ reading.Compatible C G) (ok : reading.Compatible D F) (le : D ⊆ C)
    (cover : G ⊆ insert e F) : e ∈ G := by
  by_contra miss
  obtain ⟨k, hk, fit⟩ := ok
  apply bad
  refine ⟨k, le hk, fun f hf ↦ fit ?_⟩
  exact (mem_insert_iff.mp (cover hf)).resolve_left fun eq ↦ miss (eq ▸ hf)

private theorem pair_size : ({before, after} : Set Entry).ncard = 2 :=
  ncard_pair (by decide)

theorem minimum_audit_carry : IsLeast {n | reading.Audits carrying n} 2 := by
  refine ⟨audit_carry, fun n check ↦ ?_⟩
  by_contra small
  apply unchanged
  apply check
  intro G sub size
  by_contra bad
  have b := necessary (e := before) bad gone Subset.rfl (by grind)
  have a := necessary (e := after) bad live Subset.rfl (by grind)
  exact small (pair_size ▸ (ncard_le_ncard (pair_subset b a)).trans size)

theorem minimum_audit : IsLeast {n | reading.Audits rules.models n} 3 := by
  refine ⟨audit, fun n check ↦ ?_⟩
  by_contra small
  apply impossible
  apply check
  intro G sub size
  by_contra bad
  have le : carrying ⊆ rules.models := fun _ h ↦ h.1
  have x := necessary bad changed Subset.rfl sub
  have b := necessary (e := before) bad gone le (by grind)
  have a := necessary (e := after) bad live le (by grind)
  have three := (ncard_le_ncard (insert_subset x (pair_subset b a))).trans size
  rw [ncard_insert_of_notMem (by simp [absent, before, after]), pair_size] at three
  exact small three

end Realization.Registry
