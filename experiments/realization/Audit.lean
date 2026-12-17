import Reading
import Normative.CommonWitness

/-! Auditing partial tables. A record is a question together with its
answer. A file may combine records from different sources, including
opposite answers to the same question. -/

namespace Realization.Reading
open Law Normative Set

variable {Q S E N A : Type} {X : A → Type} (r : Reading Q S E N X)

/-- The signed observations a system can explain under this reading. -/
def observations (k : System S E N X) : Set (Q × Bool) :=
  {e | r.test e.1 ∈ k.observed (r.point e.1) ↔ e.2 = true}

def entries (m : Model) (file : Set Q) : Set (Q × Bool) :=
  (fun q ↦ (q, r.answers m q)) '' file

variable (C : Set (System S E N X))

def Compatible (F : Set (Q × Bool)) : Prop := ∃ k ∈ C, F ⊆ r.observations k

theorem entries_subset_iff (m : Model) (file : Set Q) (k : System S E N X) :
    r.entries m file ⊆ r.observations k ↔
      ∀ q ∈ file, r.test q ∈ k.observed (r.point q) ↔ r.answers m q = true :=
  image_subset_iff

theorem represents_iff_compatible (m : Model) (c : Scheme S E N X) :
    r.Represents m c ↔ r.Valid m ∧ r.Compatible c.models (r.entries m univ) := by
  simp [Represents, Compatible, entries_subset_iff, Agrees]

/-- Every incompatible file has an incompatible subfile of size at most n.
The finite question type makes the cardinality bound unambiguous. -/
def Audits [Finite Q] (n : ℕ) : Prop :=
  ∀ F, (∀ G ⊆ F, G.ncard ≤ n → r.Compatible C G) → r.Compatible C F

variable [Finite Q] {n : ℕ}

/-- Check validity on the whole domain. Each small selection of outputs
may have its own explanation, even when the conclusion needs a single one. -/
theorem represents_iff_samples {c : Scheme S E N X} (check : r.Audits c.models n) (m : Model) :
    r.Represents m c ↔ r.Valid m ∧
      ∀ file : Set Q, file.ncard ≤ n → r.Compatible c.models (r.entries m file) := by
  rw [represents_iff_compatible]
  apply and_congr_right
  intro _
  constructor
  · rintro ⟨k, hk, ok⟩ file _
    exact ⟨k, hk, (image_mono (subset_univ file)).trans ok⟩
  · intro small
    apply check
    intro G sub size
    obtain ⟨k, hk, ok⟩ := small (Prod.fst '' G) ((ncard_image_le G.toFinite).trans size)
    refine ⟨k, hk, fun e he ↦ ok ?_⟩
    obtain ⟨q, _, rfl⟩ := sub he
    exact ⟨q, mem_image_of_mem Prod.fst he, rfl⟩

private theorem seen_singletons {H : Type} (F : Set H) :
    Records.seen (fun x ↦ {x}) F = F := by
  ext
  simp [Records.seen]

/-- Each record discloses just itself. In this observation model the
metatheory's bounded safety condition is exactly the subfile test. -/
theorem audits_iff_safety :
    r.Audits C n ↔ Records.Safety (Hyperproperty.atMost (fun e ↦ {e}) n)
      (Hyperproperty.common fun k : C ↦ r.observations k) := by
  rw [Hyperproperty.common_safety_iff]
  simp only [Hyperproperty.common, Hyperproperty.atMost, Hyperproperty.samples,
    mem_ofPred_eq, seen_singletons, Set.toFinite, true_and, Subtype.exists,
    Subtype.forall, exists_prop]
  unfold Audits Compatible
  constructor
  · intro check F bad
    by_contra! h
    apply bad
    apply check
    intro G sub size
    simpa [Set.subset_def] using h G ⟨sub, size⟩
  · intro h F small
    by_contra bad
    obtain ⟨G, ⟨sub, size⟩, fail⟩ := h F bad
    obtain ⟨k, hk, ok⟩ := small G sub size
    obtain ⟨e, he, no⟩ := fail k hk
    exact no (ok he)

/-- Separate explanations can be replaced by one system if every small
sample of the pooled records occurs together in some file. -/
theorem pool (check : r.Audits C n) {D : Set (Set (Q × Bool))}
    (cover : ∀ G ⊆ ⋃₀ D, G.ncard ≤ n → ∃ F ∈ D, G ⊆ F)
    (ok : ∀ F ∈ D, r.Compatible C F) :
    ∃ k ∈ C, ∀ F ∈ D, F ⊆ r.observations k := by
  have samples : Hyperproperty.CoversSamples (fun e ↦ {e}) n D := by
    rintro G ⟨⟨_, sub⟩, size⟩
    simp only [seen_singletons] at sub ⊢
    exact cover G sub size
  obtain ⟨k, hk⟩ := samples.uniformize ((r.audits_iff_safety C).mp check) (by
    intro F hF
    obtain ⟨a, ha, fit⟩ := ok F hF
    exact ⟨⟨a, ha⟩, fit⟩)
  exact ⟨k, k.property, hk⟩

end Realization.Reading
