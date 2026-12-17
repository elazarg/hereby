import Identification

/-! Known effects of release reduce the observations needed for identification. -/

namespace Realization.Registry
open Normative Set Claim Day

/-- Add the carry rule. Each effective filing removes precisely its
own claim. On all other steps inertia already applies. -/
def Carries (k : Account) : Prop :=
  ∀ s c t, t ∈ k.recognized s c → k.force t = k.force s \ {Standard.due c}

abbrev Opening := Bool × Standard

def carry (a : Opening → Bool) : Key → Bool
  | .opening b n => a (b,n)
  | .later rent => false
  | .later repairs => a (true, .due repairs)

/-- The only possible recognized edge clears rent and preserves repairs.
If rent was absent to begin with, inertia gives the same formula. -/
theorem carries_iff {k : Account} (hk : k ∈ rules.models) :
    Carries k ↔ ∃ a, k.force = unpack (carry a) := by
  constructor
  · intro effect
    obtain ⟨p, he⟩ := coordinates hk
    have step : k.force (true,second) = k.force (true,first) \ {Standard.due rent} := by
      by_cases ready : Standard.due rent ∈ k.force (true,first)
      · apply effect (true,first) rent (true,second)
        rw [hk.2.2]
        exact ⟨⟨rfl,rfl⟩, .due rent, ready, rfl,rfl,rfl⟩
      · have stay : k.force (true,second) = k.force (true,first) := by
          apply k.inertia (e := rent)
          rw [hk.2.2]
          exact ⟨⟨rfl,rfl⟩, fun ⟨_,h,rfl,_,_⟩ ↦ ready h⟩
        rw [stay]
        exact Set.ext fun _ ↦ ⟨fun h ↦ ⟨h, fun e ↦ ready ((Set.mem_singleton_iff.mp e) ▸ h)⟩,
          fun h ↦ h.1⟩
    refine ⟨fun i ↦ p (.opening i.1 i.2), ?_⟩
    rw [he] at step ⊢
    congr 1
    funext j
    cases j with
    | opening => rfl
    | later c =>
      have h := Set.ext_iff.mp step (.due c)
      cases c <;> simpa [unpack, position, carry] using h
  · rintro ⟨a, he⟩ ⟨b,d⟩ c t step
    rw [hk.2.2] at step
    obtain ⟨⟨day,rfl⟩, n, _, _, hc, hb⟩ := step
    change c = rent at hc
    change b = true at hb
    change d = filed c at day
    subst d b c
    rw [he]
    ext m
    cases m with
    | leave => simp [unpack, position, carry, filed, next]
    | due j => cases j <;> simp [unpack, position, carry, filed, next]

theorem opening_possible (a : Opening → Bool) :
    ∃ k ∈ rules.models, k.force = unpack (carry a) := by
  apply realize
  intro absent c
  cases c with
  | repairs => rfl
  | rent => exact (Bool.eq_false_iff.mpr absent).symm

def openingKey (q : Question) : Option Opening :=
  match key q with
  | some (.opening b n) => some (b,n)
  | some (.later repairs) => some (true, .due repairs)
  | _ => none

def pick (i : Opening) := sample (.opening i.1 i.2)

theorem pick_key (i : Opening) : openingKey (pick i) = some i := by
  simp [openingKey, pick, sample_key]

theorem agrees_iff {k : Account} (hk : k ∈ rules.models) {a : Opening → Bool}
    (he : k.force = unpack (carry a)) (file : Set Question) :
    Matches file k ↔ ∀ q ∈ file, ∀ j, openingKey q = some j → a j = true := by
  rw [matches_iff hk he]
  apply forall_congr'
  intro q
  apply forall_congr'
  intro _
  unfold openingKey
  cases key q with
  | none => simp
  | some j =>
    cases j with
    | opening => simp [carry, target]; rfl
    | later c => cases c <;> simp [carry, target]; rfl

theorem identifies_carry_iff (file : Set Question) :
    (∃! k, Matches file k ∧ Carries k) ↔ ∀ j, ∃ q ∈ file, openingKey q = some j := by
  obtain ⟨k,hk,he⟩ := opening_possible (fun _ ↦ true)
  have all (F) : Matches F k := (agrees_iff hk he F).mpr fun _ _ _ _ ↦ rfl
  have effect := (carries_iff hk).mpr ⟨_,he⟩
  constructor
  · intro h j
    by_contra missing
    obtain ⟨l,hl,eq⟩ := opening_possible (fun i ↦ i != j)
    have fit : Matches file l := by
      apply (agrees_iff hl eq _).mpr
      intro q hq i hi
      have ne : i ≠ j := fun e ↦ missing ⟨q,hq,e ▸ hi⟩
      simpa using ne
    have same := h.unique ⟨fit, (carries_iff hl).mpr ⟨_,eq⟩⟩ ⟨all file,effect⟩
    have full : Matches univ l := same.symm ▸ all univ
    have contra := (agrees_iff hl eq _).mp full (pick j) trivial j (pick_key j)
    simp at contra
  · intro cover
    refine ⟨k, ⟨all file,effect⟩, ?_⟩
    rintro l ⟨fit,law⟩
    obtain ⟨a,eq⟩ := (carries_iff fit.1).mp law
    have same : a = fun _ ↦ true := by
      funext j
      obtain ⟨q,hq,hit⟩ := cover j
      exact (agrees_iff fit.1 eq _).mp fit q hq j hit
    exact Kind.force_injective _ _ _ _ fit.1 hk (by rw [he, eq, same])

theorem carries_expected {k : Account} (hk : k ∈ rules.models) (h : reading.Agrees expected k) :
    Carries k := by
  apply (carries_iff hk).mpr
  refine ⟨fun _ ↦ true, ?_⟩
  rw [identifies hk h, target_eq]
  congr 1
  funext j
  cases j with
  | opening => rfl
  | later c => cases c <;> rfl

theorem minimum_carry :
    IsLeast {n : ℕ | ∃ file : Finset Question, file.card = n ∧ ∃! k, Matches file k ∧ Carries k} 6 := by
  rw [← show Fintype.card Opening = 6 by decide]
  exact minimum_of_cover openingKey pick pick_key _ identifies_carry_iff

end Realization.Registry
