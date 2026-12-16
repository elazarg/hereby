import Law.Focus.Bindings

/-! Project an ordered trace onto the requested cells. Skipping a rule
    binding is safe only if it cannot contribute to that projection. -/
namespace Law.Focus
open Law.Rel Law.Indexed

def visible (d : Request) (hs : List Hit) := hs.filter fun h => d.allows h.conclusion

def Agree (d : Request) (xs ys : Array Hit) := visible d xs.toList = visible d ys.toList

private theorem visit {d : Request} {r : Rel.Rule} {p : Program} {f : Frame} {a b : Lookup}
    {env : Env} {xs ys us vs : Array Hit} (ext : Extends a b) (same : Agree d xs ys)
    (left : r.visit p f a xs env = .ok us) (right : r.visit p f b ys env = .ok vs) :
    Agree d us vs := by
  unfold Rel.Rule.visit at left right
  rw [bind_ok] at left
  obtain ⟨tests,h,one⟩ := left
  have eq := map (ext.guard p f env) r.tests _ h
  rw [bind_ok] at right
  obtain ⟨_,h₂,right⟩ := right
  cases Except.ok.inj (eq.symm.trans h₂)
  split at one
  next pass =>
    rw [ite_eq_left pass] at right
    rw [bind_ok] at one right
    obtain ⟨x,hx,ex⟩ := one
    obtain ⟨y,hy,ey⟩ := right
    have := Except.ok.inj (hx.symm.trans hy)
    subst y
    cases ex; cases ey
    unfold Agree visible at *
    simpa [List.filter_append] using congrArg (· ++
      [Hit.mk r.label env x].filter (fun h => d.allows h.conclusion)) same
  next fail =>
    rw [ite_eq_right fail] at right
    cases one; cases right; exact same

private theorem skip {d : Request} {r : Rel.Rule} {p : Program} {f : Frame} {ask : Lookup}
    {env : Env} {xs ys : Array Hit}
    (omitted : ∀ a, ground env r.result = .ok a → d.allows a → False)
    (ok : r.visit p f ask xs env = .ok ys) : Agree d xs ys := by
  unfold Rel.Rule.visit at ok
  rw [bind_ok] at ok
  obtain ⟨_,_,ok⟩ := ok
  split at ok
  · rw [bind_ok] at ok
    obtain ⟨a,ha,eq⟩ := ok
    cases eq
    simp [Agree,visible,List.filter_append,show d.allows a = false from by
      simpa using omitted a ha]
  · cases ok; rfl

private theorem evaluate {d : Request} {r : Rel.Rule} {p : Program} {f : Frame} {a b : Lookup}
    {xs ys us vs : Array Hit} {small full : List Env}
    (ext : Extends a b) (same : Agree d xs ys) (kept : Retains d r.result small full)
    (left : r.evaluate p f a xs small = .ok us) (right : r.evaluate p f b ys full = .ok vs) :
    Agree d us vs := by
  obtain ⟨keep,rfl,needed⟩ := kept
  unfold Rel.Rule.evaluate at left right
  induction full generalizing xs ys with
  | nil => simp at left right; cases left; cases right; exact same
  | cons env rest ih =>
    rw [List.foldlM_cons,bind_ok] at right
    obtain ⟨next,one,more⟩ := right
    have tail := fun e (he : e ∈ rest) => needed e (by simp [he])
    cases hk : keep env with
    | true =>
      rw [List.filter_cons_of_pos hk,List.foldlM_cons,bind_ok] at left
      obtain ⟨_,start,last⟩ := left
      exact ih (visit ext same start one) more tail last
    | false =>
      rw [List.filter_cons_of_neg (by simp [hk])] at left
      have no := skip (d := d) (fun a ha yes => by
        have h := needed env (by simp) a ha yes
        simp [hk] at h) one
      exact ih (Eq.trans same no) more tail left

def Adequate (d : Request) (fast : Assignments) (p : Program) (f : Frame) :=
  ∀ r ∈ p.rules, ∀ xs ys, fast p f r = .ok xs → exhaustive p f r = .ok ys →
    Retains d r.result xs ys

theorem rules {d : Request} {p : Program} {f : Frame} {a b : Lookup} {fast : Assignments}
    {key : Option String} {rs : List Rel.Rule} {xs ys us vs : Array Hit}
    (ext : Extends a b) (same : Agree d xs ys) (good : Adequate d fast p f) (sub : rs ⊆ p.rules)
    (left : runRules fast p f a key rs xs = .ok us)
    (right : runRules exhaustive p f b key rs ys = .ok vs) : Agree d us vs := by
  unfold runRules at left right
  induction rs generalizing xs ys with
  | nil => simp at left right; cases left; cases right; exact same
  | cons r rs ih =>
    rw [List.foldlM_cons,bind_ok] at left right
    obtain ⟨_,one,rest⟩ := left
    obtain ⟨_,two,more⟩ := right
    rw [bind_ok] at one two
    obtain ⟨_,x,start⟩ := one
    obtain ⟨_,y,second⟩ := two
    have kept := good r (sub (by simp)) _ _ x y
    have eq : (r.active key).result = r.result := by cases key <;> rfl
    rw [← eq] at kept
    exact ih (evaluate ext same kept start second) (fun _ h => sub (by simp [h])) rest more

end Law.Focus
