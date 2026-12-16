import Law.Coverage

/-! The compiler substitutes the roles in a coverage guard. A ground
    query instead substitutes the actual values in the target tuple.
    Both routes must ask for the same evidence, including when the
    caller permutes roles or uses the same role twice. -/

namespace Law.Book.Coverage
open Law.Rel

private theorem lookup_value {env : Env} {args vals : Names}
    (ok : args.mapM (value env) = .ok vals)
    (slots : Names) (k x : String) (hx : (slots.zip args).lookup k = some x) :
    ∃ y, value env x = .ok y ∧ (slots.zip vals).lookup k = some y := by
  induction args generalizing slots vals with
  | nil => simp at hx
  | cons a args ih =>
    cases slots with
    | nil => simp at hx
    | cons b slots =>
      rw [List.mapM_cons] at ok
      cases ha : value env a <;> cases ht : args.mapM (value env) <;>
        simp [ha, ht, Bind.bind, Except.bind, pure, Except.pure] at ok
      subst vals
      simp only [List.zip_cons_cons, List.lookup_cons] at hx ⊢
      cases hb : k == b <;> simp [hb] at hx ⊢
      · exact ih ht slots hx
      · subst x
        exact ha

private theorem map_keys {env : Env} {args vals : Names}
    (ok : args.mapM (value env) = .ok vals) (slots keys : Names)
    {actual : Names} (h : keys.mapM ((slots.zip args).lookup ·) = some actual) :
    ∃ ys, actual.mapM (value env) = .ok ys ∧
      keys.mapM ((slots.zip vals).lookup ·) = some ys := by
  induction keys generalizing actual with
  | nil =>
    simp at h
    subst actual
    exact ⟨[],rfl,rfl⟩
  | cons k keys ih =>
    rw [List.mapM_cons] at h
    cases hk : (slots.zip args).lookup k <;>
      cases hr : keys.mapM ((slots.zip args).lookup ·) <;> simp [hk,hr] at h
    subst actual
    obtain ⟨y,hy,hl⟩ := lookup_value ok slots k _ hk
    obtain ⟨ys,hys,hs⟩ := ih hr
    refine ⟨y :: ys, ?_, ?_⟩
    · rw [List.mapM_cons,hy,hys]
      rfl
    · rw [List.mapM_cons,hl,hs]
      rfl

/-- A guard required by the static check grounds to exactly the one
    requested by the runtime coverage test for that tuple. -/
theorem Requirement.instantiate_ground {req : Requirement} {call gate target : Atom} {env : Env}
    (check : req.instantiate call = some gate) (ok : ground env call = .ok target) :
    ∃ evidence, ground env gate = .ok evidence ∧ req.instantiate target = some evidence := by
  unfold ground at ok
  cases hv : call.args.mapM (value env) <;>
    simp [hv, Bind.bind,Except.bind,pure,Except.pure] at ok
  subst target
  unfold Requirement.instantiate at check
  cases hg : req.guard with
  | none => simp [hg] at check
  | some g =>
    cases hk : g.args.mapM ((req.subject.args.zip call.args).lookup ·) <;> simp [hg,hk] at check
    subst gate
    obtain ⟨ys,hy,hs⟩ := map_keys hv req.subject.args g.args hk
    refine ⟨⟨g.name,ys⟩, ?_, ?_⟩
    · simp [ground,hy, Bind.bind,Except.bind,pure,Except.pure]
    · simp [Requirement.instantiate,hg,hs]

end Law.Book.Coverage
