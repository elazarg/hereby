/-! One decision under two rules or two reports. Keep the situation
fixed while allowing several reports per situation. A file and a menu
are predicates so the criterion itself requires no finiteness. -/
namespace Preservation

variable {S I J A : Type}

/-- Each realized signal must admit a common action. -/
def Works (reply : S → I → Prop) (accepts : S → A → Prop) (F : S → Prop) (M : A → Prop) :=
  ∀ i, (∃ s, F s ∧ reply s i) → ∃ a, M a ∧ ∀ s, F s → reply s i → accepts s a

/-- The largest menu on which no action is safe throughout F. -/
def rejected (accepts : S → A → Prop) (F : S → Prop) (a : A) :=
  ∃ s, F s ∧ ¬ accepts s a

theorem obstruction {new : S → J → Prop} {after : S → A → Prop}
    {F : S → Prop} {M : A → Prop} (bad : ¬ Works new after F M) :
    ∃ j, (∃ s, F s ∧ new s j) ∧ ∀ a, M a → ∃ s, F s ∧ new s j ∧ ¬ after s a := by
  obtain ⟨j, fail⟩ := Classical.not_forall.mp bad
  refine ⟨j, Classical.byContradiction (fun h ↦ fail fun r ↦ (h r).elim), fun a ha ↦ ?_⟩
  apply Classical.byContradiction
  exact fun no ↦ fail fun _ ↦ ⟨a, ha, fun t ht hj ↦ Classical.byContradiction
    fun reject ↦ no ⟨t, ht, hj, reject⟩⟩

/-- Allow both permissions and reports to change. To witness a lost
decision it suffices to keep the situations behind one failed new
report and offer all actions rejected somewhere in that subfile. -/
theorem loss_iff (old : S → I → Prop) (new : S → J → Prop)
    (before after : S → A → Prop) :
    (∃ F M, Works old before F M ∧ ¬ Works new after F M) ↔
    ∃ F j, (∃ s, F s) ∧ (∀ s, F s → new s j) ∧ Works old before F (rejected after F) := by
  classical
  constructor
  · rintro ⟨F, M, ok, fail⟩
    obtain ⟨j, realized, block⟩ := obstruction fail
    refine ⟨fun s ↦ F s ∧ new s j, j, realized, fun _ h ↦ h.2, ?_⟩
    rintro i ⟨s, ⟨hs, _⟩, hi⟩
    obtain ⟨a, ha, safe⟩ := ok i ⟨s, hs, hi⟩
    refine ⟨a, ?_, fun t ht ↦ safe t ht.1⟩
    obtain ⟨t, ht, hj, reject⟩ := block a ha
    exact ⟨t, ⟨ht,hj⟩, reject⟩
  · rintro ⟨F, j, ⟨s, hs⟩, together, ok⟩
    refine ⟨F, rejected after F, ok, fun works ↦ ?_⟩
    obtain ⟨_, ⟨t, ht, bad⟩, safe⟩ := works j ⟨s, hs, together s hs⟩
    exact bad (safe t ht (together t ht))

/-- One response function works under all readings exactly when it works
on their union. The reading index is never an input to the function. -/
theorem pooled_iff {R W : Type} (file : R → W → Prop) (signal : W → I)
    (safe : W → A → Prop) :
    (∃ f : I → A, ∀ r w, file r w → safe w (f (signal w))) ↔
    ∃ f : I → A, ∀ w, (∃ r, file r w) → safe w (f (signal w)) :=
  ⟨fun ⟨f,h⟩ ↦ ⟨f, fun w ⟨r,hr⟩ ↦ h r w hr⟩,
   fun ⟨f,h⟩ ↦ ⟨f, fun r w hr ↦ h w ⟨r,hr⟩⟩⟩

/-- Once the old policy has a solution, each safe entry is used by
some solution. Checking every possible policy reduces to checking
individual responses. Use a separate coverage test for new signals. -/
theorem reuse_iff (old new : I → A → Prop) (ok : ∃ f : I → A, ∀ i, old i (f i)) :
    (∀ f : I → A, (∀ i, old i (f i)) → ∀ i, new i (f i)) ↔ ∀ i a, old i a → new i a := by
  classical
  constructor
  · rintro h i a ha
    obtain ⟨f,hf⟩ := ok
    let g := fun j ↦ if j = i then a else f j
    have good : ∀ j, old j (g j) := by
      intro j
      by_cases e : j = i
      · subst j
        simpa [g] using ha
      · simpa [g,e] using hf j
    simpa [g] using h g good i
  · exact fun h f hf i ↦ h i _ (hf i)

end Preservation
