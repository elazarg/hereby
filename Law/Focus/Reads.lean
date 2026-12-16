import Law.Indexed.Validation

/-! Extending a partial lookup preserves every successful guard evaluation.
    The premise places no condition on lookups that return an error. -/
namespace Law.Focus
open Law.Rel

def Preserves (x y : Except String α) := ∀ v, x = .ok v → y = .ok v

def Extends (small full : Lookup) := ∀ a, Preserves (small a) (full a)

theorem refl (x : Except String α) : Preserves x x := fun _ h => h

theorem bind {x y : Except String α} {k l : α → Except String β}
    (h : Preserves x y) (step : ∀ a, Preserves (k a) (l a)) :
    Preserves (x >>= k) (y >>= l) := by
  intro v ok
  rw [Indexed.bind_ok] at ok ⊢
  obtain ⟨a,ha,hv⟩ := ok
  exact ⟨a,h _ ha,step a _ hv⟩

theorem fold {k l : α → β → Except String α}
    (step : ∀ a b, Preserves (k a b) (l a b)) (xs : List β) (start : α) :
    Preserves (xs.foldlM k start) (xs.foldlM l start) := by
  induction xs generalizing start with
  | nil => exact refl _
  | cons x xs ih =>
    rw [List.foldlM_cons,List.foldlM_cons]
    exact bind (step _ _) ih

theorem map {k l : α → Except String β}
    (step : ∀ a, Preserves (k a) (l a)) (xs : List α) :
    Preserves (xs.mapM k) (xs.mapM l) := by
  induction xs with
  | nil => exact refl _
  | cons x xs ih =>
    rw [List.mapM_cons,List.mapM_cons]
    exact bind (step _) fun _ => bind ih fun _ => refl _

variable {small full : Lookup} (h : Extends small full)
include h

theorem Extends.view (p : Program) (f : Frame) :
    Extends (viewed p f small) (viewed p f full) := by
  intro a
  unfold viewed
  apply bind (h a)
  intro b
  split <;> try exact refl _
  split <;> try exact refl _
  split <;> try exact refl _
  dsimp only
  split <;> try exact refl _
  apply bind (refl _)
  intro
  split <;> try exact refl _
  apply bind (refl _)
  intro
  apply bind _ (fun _ => refl _)
  apply fold
  intro times other
  exact bind (h _) fun _ => refl _

theorem Extends.count (xs : Names) (env : Env) (k : String) (a : Atom) :
    Preserves (countColumn small xs env k a) (countColumn full xs env k a) := by
  apply fold
  intro n x
  exact bind (refl _) fun _ => bind (h _) fun _ => refl _

theorem Extends.reduce (m : Reduction) (p : Program) (f : Frame) (env : Env) (a : Atom) :
    Preserves (m.observe p f small env a) (m.observe p f full env a) := by
  cases m with
  | count => exact bind (refl _) fun _ => h.count _ _ _ _
  | total =>
    simp only [Reduction.observe]
    apply bind (refl _)
    intro
    apply bind (refl _)
    intro
    split
    · exact refl _
    apply fold
    intro n x
    exact bind (refl _) fun _ => bind (h.count _ _ _ _) fun _ => refl _

theorem Extends.guard (p : Program) (f : Frame) (env : Env) (g : Guard) :
    Preserves (checkGuard p f small env g) (checkGuard p f full env g) := by
  cases g <;> try exact refl _
  · exact bind (refl _) fun _ => bind (h _) fun _ => refl _
  · exact bind (h.reduce _ _ _ _ _) fun _ => refl _

end Law.Focus
