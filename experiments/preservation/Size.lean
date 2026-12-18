import Criterion

/-! The size of a separating decision. The file bound works across
amendments. The converse here concerns changes of information alone. -/
namespace Preservation
variable {S I J A : Type} {old : S → I → Prop} {new : S → J → Prop}
    {before after L : S → A → Prop} {F : S → Prop} {M : A → Prop}

theorem Works.restrict {G : S → Prop} (h : Works old before F M) (sub : ∀ s, G s → F s) :
    Works old before G M := by
  rintro i ⟨s, hs, hi⟩
  obtain ⟨a, ha, safe⟩ := h i ⟨s, sub s hs, hi⟩
  exact ⟨a, ha, fun t ht ↦ safe t (sub t ht)⟩

/-- Keep one rejecting situation per action. This justifies stopping the
file search at the number of actions even if permissions have changed. -/
theorem file_bound (total : ∀ s, ∃ i, old s i) {xs : List A}
    (ok : Works old before F (· ∈ xs)) (bad : ¬ Works new after F (· ∈ xs)) :
    ∃ ys : List S, ys.length ≤ xs.length ∧
      Works old before (· ∈ ys) (· ∈ xs) ∧ ¬ Works new after (· ∈ ys) (· ∈ xs) := by
  obtain ⟨j, ⟨s, hs, _⟩, fails⟩ := obstruction bad
  obtain ⟨i, hi⟩ := total s
  obtain ⟨a, ha, _⟩ := ok i ⟨s, hs, hi⟩
  let pick := fun x : {x // x ∈ xs} ↦ (fails x x.property).choose
  have hit (x : {x // x ∈ xs}) : F (pick x) ∧ new (pick x) j ∧ ¬ after (pick x) x :=
    (fails x x.property).choose_spec
  let ys := xs.attach.map pick
  have mem (x) : pick x ∈ ys := List.mem_map_of_mem (List.mem_attach _ x)
  refine ⟨ys, by simp [ys], ok.restrict ?_, fun works ↦ ?_⟩
  · intro t ht
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp ht
    exact (hit x).1
  · obtain ⟨b, hb, safe⟩ := works j ⟨_, mem ⟨a,ha⟩, (hit _).2.1⟩
    exact (hit ⟨b,hb⟩).2.2 (safe _ (mem _) (hit _).2.1)

/-- Fix a separating file and discard dispensable situations. Once
deleting any row restores success, take one action per deletion that
the new report would permit without that row. These actions suffice
for the old report because both sides use the same permission sets. -/
theorem menu_bound (total : ∀ s, ∃ i, old s i) {ys : List S}
    (ok : Works old L (· ∈ ys) M) (bad : ¬ Works new L (· ∈ ys) M) :
    ∃ xs : List A, xs.length ≤ ys.length ∧ ∃ G, Works old L G (· ∈ xs) ∧
      ¬ Works new L G (· ∈ xs) := by
  classical
  induction ys using WellFounded.induction (measure List.length).wf with
  | h ys ih =>
    by_cases removable : ∃ s ∈ ys, ¬ Works new L (· ∈ ys.erase s) M
    · obtain ⟨s, hs, no⟩ := removable
      have smaller : (ys.erase s).length < ys.length := by
        rw [List.length_erase_of_mem hs]
        exact Nat.sub_lt (List.length_pos_of_mem hs) Nat.one_pos
      obtain ⟨xs, le, rest⟩ := ih (ys.erase s) smaller
        (ok.restrict fun _ h ↦ List.mem_of_mem_erase h) no
      exact ⟨xs, Nat.le_trans le (Nat.le_of_lt smaller), rest⟩
    obtain ⟨j, ⟨s, hs, hj⟩, fails⟩ := obstruction bad
    obtain ⟨i, hi⟩ := total s
    obtain ⟨defaultAct, hm, _⟩ := ok i ⟨s, hs, hi⟩
    have omitOne (t : {t // t ∈ ys}) :
        ∃ a, M a ∧ ∀ u ∈ ys, new u j → u ≠ t.val → L u a := by
      by_cases active : ∃ u ∈ ys.erase t.val, new u j
      · have works := Classical.byContradiction fun no ↦ removable ⟨t,t.property,no⟩
        obtain ⟨a, ha, safe⟩ := works j active
        exact ⟨a, ha, fun u hu r ne ↦ safe u ((List.mem_erase_of_ne ne).mpr hu) r⟩
      · exact ⟨defaultAct, hm, fun u hu r ne ↦
          (active ⟨u, (List.mem_erase_of_ne ne).mpr hu, r⟩).elim⟩
    let pick := fun t ↦ (omitOne t).choose
    have together (t : {t // t ∈ ys}) : new t.val j := by
      obtain ⟨u, hu, r, reject⟩ := fails (pick t) (omitOne t).choose_spec.1
      by_cases e : u = t.val
      · exact e ▸ r
      · exact (reject ((omitOne t).choose_spec.2 u hu r e)).elim
    refine ⟨ys.attach.map pick, by simp, (· ∈ ys), ?_, ?_⟩
    · rintro z ⟨u, hu, hz⟩
      obtain ⟨a, ha, safe⟩ := ok z ⟨u, hu, hz⟩
      obtain ⟨t, ht, _, reject⟩ := fails a ha
      refine ⟨pick ⟨t,ht⟩, List.mem_map_of_mem (List.mem_attach _ _), fun v hv h ↦ ?_⟩
      exact (omitOne ⟨t,ht⟩).choose_spec.2 v hv (together ⟨v,hv⟩)
        fun e ↦ reject (by change v = t at e; exact e ▸ safe v hv h)
    · intro works
      obtain ⟨a, ha, safe⟩ := works j ⟨s,hs,hj⟩
      obtain ⟨t, _, rfl⟩ := List.mem_map.mp ha
      obtain ⟨v, hv, r, reject⟩ := fails (pick t) (omitOne t).choose_spec.1
      exact reject (safe v hv r)

/-- The least finite sizes agree. Neither the surrounding space of
situations nor the space of possible actions needs to be finite. -/
theorem separation_size_iff (old : S → I → Prop) (new : S → J → Prop) (L : S → A → Prop)
    (total : ∀ s, ∃ i, old s i) (k : Nat) :
    (∃ ys : List S, ys.length ≤ k ∧ ∃ M, Works old L (· ∈ ys) M ∧ ¬ Works new L (· ∈ ys) M) ↔
    ∃ xs : List A, xs.length ≤ k ∧ ∃ F, Works old L F (· ∈ xs) ∧ ¬ Works new L F (· ∈ xs) := by
  constructor
  · rintro ⟨ys, le, M, ok, bad⟩
    obtain ⟨xs, h, rest⟩ := menu_bound total ok bad
    exact ⟨xs, Nat.le_trans h le, rest⟩
  · rintro ⟨xs, le, F, ok, bad⟩
    obtain ⟨ys, h, rest⟩ := file_bound total ok bad
    exact ⟨ys, Nat.le_trans h le, _, rest⟩

end Preservation
