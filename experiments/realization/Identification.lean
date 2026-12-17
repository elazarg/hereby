import Registry

/-! How many of the registry's answers identify this particular system?
Count a question separately under each signature assignment. -/

namespace Realization.Registry
open Normative Set Claim Day

abbrev Question := Bool × Field

/-- The first filing under a genuine signature is the only possible
break in the history of a duty. The leave rule has no break. -/
inductive Key where
  | opening (b : Bool) (n : Standard)
  | later (c : Claim)
  deriving DecidableEq, Fintype

def position : Point → Standard → Key
  | (true, second), .due c | (true, third), .due c => .later c
  | (b, _), n => .opening b n

/-- A constant answer has no key. The rent release under a genuine
signature tests exactly the same bit as the opening rent entry. -/
def key : Question → Option Key
  | (b, .live c d) => some (position (b,d) (.due c))
  | (b, .violation rent) => some (.opening b .leave)
  | (true, .release rent first) => some (.opening true (.due rent))
  | _ => none

def unpack (p : Key → Bool) (s : Point) : Set Standard :=
  {n | p (position s n) = true}

def target (j : Key) : Bool := j != .later rent

theorem target_eq : stock = unpack target := by
  ext ⟨b,d⟩ n
  cases n with
  | leave => cases b <;> cases d <;> simp [stock, unpack, position, target]
  | due c => cases b <;> cases d <;> cases c <;> simp [stock, unpack, position, target]

theorem coordinates {k : Account} (hk : k ∈ rules.models) :
    ∃ p, k.force = unpack p := by
  classical
  refine ⟨fun j ↦ match j with
    | .opening b n => decide (n ∈ k.force (b,first))
    | .later c => decide (Standard.due c ∈ k.force (true,second)), ?_⟩
  have last (b) : k.force (b,third) = k.force (b,second) := by
    apply k.inertia (e := repairs)
    rw [hk.2.2]
    exact ⟨⟨rfl,rfl⟩, fun ⟨_,_,_,h,_⟩ ↦ Claim.noConfusion h⟩
  have unchanged : k.force (false,second) = k.force (false,first) := by
    apply k.inertia (e := rent)
    rw [hk.2.2]
    exact ⟨⟨rfl,rfl⟩, fun ⟨_,_,_,_,h⟩ ↦ Bool.false_ne_true h⟩
  have persists (b d) :
      Standard.leave ∈ k.force (b,d) ↔ Standard.leave ∈ k.force (b,first) :=
    ⟨hk.1 _ _ _ _ ⟨rfl,rfl,rfl⟩, hk.1 _ _ _ _ ⟨rfl,rfl,rfl⟩⟩
  ext ⟨b,d⟩ n
  cases n with
  | leave => simpa [unpack, position] using persists b d
  | due c => cases b <;> cases d <;> simp [unpack, position, last, unchanged]

theorem reads {k : Account} (hk : k ∈ rules.models) {p : Key → Bool}
    (he : k.force = unpack p) (q : Question) :
    reading.test q ∈ k.observed (reading.point q) ↔ ∃ j, key q = some j ∧ p j = true := by
  rw [Scheme.observed_iff hk, he]
  obtain ⟨b,f⟩ := q
  cases f with
  | live c d => simp [reading, Field.day, Scheme.witnesses, key, unpack]
  | violation c =>
    cases c <;> cases b <;>
      simp [reading, Field.day, Scheme.witnesses, rules, key, unpack, filed, position]
  | release c d =>
    cases c <;> cases b <;> cases d <;>
      simp [reading, Field.day, Scheme.witnesses, rules, key, unpack, filed, position]

/-- Every individual bit of this particular answer pattern can be
flipped while keeping all the other bits. This would fail for some
other patterns because an ineffective filing must leave force intact. -/
def flip (i j : Key) : Bool := if i = j then !target j else target j

/-- If the opening rent claim is absent there is no grant, so both
balances must carry over. This is the only constraint on the bits. -/
theorem realize (p : Key → Bool) (stable : p (.opening true (.due rent)) ≠ true →
    ∀ c, p (.later c) = p (.opening true (.due c))) :
    ∃ k ∈ rules.models, k.force = unpack p := by
  apply (Kind.force_bijective rules.frame id rules.grants rules.kind).surjOn
  constructor
  · rintro ⟨b,d⟩ _ ⟨b',d'⟩ _ ⟨eq,rfl,rfl⟩
    change b = b' at eq
    subst b'
    simp [unpack, position]
  · rintro ⟨b,d⟩ c t ⟨⟨h,rfl⟩,reject⟩
    change d = filed c at h
    subst d
    ext n
    cases c with
    | repairs => cases b <;> cases n <;> rfl
    | rent =>
      cases b with
      | false => cases n <;> rfl
      | true =>
        have absent : p (.opening true (.due rent)) ≠ true :=
          fun hp ↦ reject ⟨.due rent, hp, rfl, rfl, rfl⟩
        cases n with
        | leave => rfl
        | due c => simp [unpack, position, filed, next, stable absent]

theorem alternative (i : Key) : ∃ k ∈ rules.models, k.force = unpack (flip i) := by
  apply realize
  intro missing c
  have eq : i = .opening true (.due rent) := by
    by_contra ne
    exact missing (by simp [flip, ne, target])
  subst i
  cases c <;> rfl

def sample : Key → Question
  | .opening b .leave => (b,.violation rent)
  | .opening b (.due c) => (b,.live c first)
  | .later c => (true,.live c second)

theorem sample_key (j : Key) : key (sample j) = some j := by
  cases j with
  | opening b n => cases n <;> cases b <;> rfl
  | later => rfl

/-- Only the indicated answers must match. -/
def Matches (file : Set Question) (k : Account) : Prop :=
  k ∈ rules.models ∧ ∀ q ∈ file,
    reading.test q ∈ k.observed (reading.point q) ↔ expected q = true

theorem matches_iff {k : Account} (hk : k ∈ rules.models) {p : Key → Bool}
    (he : k.force = unpack p) (file : Set Question) :
    Matches file k ↔ ∀ q ∈ file, ∀ j, key q = some j → p j = target j := by
  obtain ⟨l,hl,eq⟩ := attainable
  have obs := explains hl eq
  simp only [Matches, hk, true_and]
  apply forall_congr'
  intro q
  apply forall_congr'
  intro _
  rw [← obs q, reads hk he, reads hl (eq.trans target_eq)]
  cases key q <;> simp

/-- Exact criterion for a subset of the actual observations to identify
the full system. There must be a representative of each key. -/
theorem identifies_iff (file : Set Question) :
    (∃! k, Matches file k) ↔ ∀ j, ∃ q ∈ file, key q = some j := by
  obtain ⟨k,hk,eq⟩ := attainable
  have all (F) : Matches F k := ⟨hk, fun q _ ↦ explains hk eq q⟩
  constructor
  · intro h j
    by_contra missing
    obtain ⟨l,hl,he⟩ := alternative j
    have fit : Matches file l := by
      apply (matches_iff hl he _).mpr
      intro q hq i hi
      have ne : j ≠ i := fun e ↦ missing ⟨q,hq,e.symm ▸ hi⟩
      exact ite_eq_right ne
    have full : Matches univ l := (h.unique fit (all file)).symm ▸ all univ
    have contra := (matches_iff hl he _).mp full (sample j) trivial j (sample_key j)
    simp [flip] at contra
  · intro cover
    refine ⟨k, all file, ?_⟩
    intro l fit
    obtain ⟨p,he⟩ := coordinates fit.1
    have same : p = target := by
      funext j
      obtain ⟨q,hq,hit⟩ := cover j
      exact (matches_iff fit.1 he _).mp fit q hq j hit
    exact Kind.force_injective _ _ _ _ fit.1 hk (by rw [he, same, eq, target_eq])

theorem key_count : Fintype.card Key = 8 := by decide
theorem question_count : Fintype.card Question = 28 := by decide

/-- Counting one representative per distinguishable question class. -/
theorem minimum_of_cover {I : Type} [Fintype I] [DecidableEq I]
    (tag : Question → Option I) (pick : I → Question) (hit : ∀ i, tag (pick i) = some i)
    (determines : Set Question → Prop)
    (cover : ∀ F, determines F ↔ ∀ j, ∃ q ∈ F, tag q = some j) :
    IsLeast {n : ℕ | ∃ file : Finset Question, file.card = n ∧ determines file}
      (Fintype.card I) := by
  constructor
  · refine ⟨Finset.univ.image pick, ?_, (cover _).mpr ?_⟩
    · have hinj : Function.Injective pick := by
        intro i j eq
        exact Option.some.inj (by rw [← hit, ← hit, eq])
      rw [Finset.card_image_of_injective _ hinj, Finset.card_univ]
    · exact fun j ↦ ⟨pick j, Finset.mem_image_of_mem _ (Finset.mem_univ j), hit j⟩
  · rintro _ ⟨file,rfl,h⟩
    have sub : Finset.univ.image (@some I) ⊆ file.image tag := by
      intro x hx
      obtain ⟨j,_,rfl⟩ := Finset.mem_image.mp hx
      exact Finset.mem_image.mpr ((cover _).mp h j)
    have le := (Finset.card_le_card sub).trans Finset.card_image_le
    rwa [Finset.card_image_of_injective _ (Option.some_injective I), Finset.card_univ] at le

theorem minimum :
    IsLeast {n : ℕ | ∃ file : Finset Question, file.card = n ∧ ∃! k, Matches file k} 8 := by
  rw [← key_count]
  exact minimum_of_cover key sample sample_key _ identifies_iff

end Realization.Registry
