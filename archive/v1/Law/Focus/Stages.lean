import Law.Focus.Rules

/-! A recursive stage runs with all its candidates or is skipped in full.
    A plain stage may restrict individual result cells. -/
namespace Law.Focus
open Law.Rel Law.Indexed

private theorem document {doc : Document pol} {d : Request} {f : Frame}
    {a b : Lookup} {key : Option String} {fast : Assignments} {xs ys : List Hit}
    (ext : Extends a b) (good : Adequate d fast doc.body f)
    (left : runDeferring key fast doc f a = .ok xs)
    (right : runDeferring key exhaustive doc f b = .ok ys) :
    visible d xs = visible d ys := by
  unfold runDeferring at left right
  split at right
  next ok =>
    rw [ite_eq_left ok] at left
    cases x : runRules fast doc.body f (viewed doc.body f a) key doc.body.rules #[] <;>
      simp [x,Except.map] at left
    cases y : runRules exhaustive doc.body f (viewed doc.body f b) key doc.body.rules #[] <;>
      simp [y,Except.map] at right
    subst xs ys
    exact rules (ext.view _ _) rfl good (fun _ h => h) x y
  · contradiction

private def empty : Assignments := fun _ _ _ => .ok []

private theorem empty_rules (p : Program) (f : Frame) (a : Lookup)
    (key : Option String) (rs : List Rel.Rule) :
    runRules empty p f a key rs #[] = .ok #[] := by
  unfold runRules
  induction rs with
  | nil => rfl
  | cons r rs ih =>
    rw [List.foldlM_cons]
    exact ih

private theorem ignored {doc : Document pol} {d : Request} {f : Frame} {ask : Lookup}
    {key : Option String} {hits : List Hit}
    (skip : ¬doc.body.rules.any (fun r => d.includes r.result.name))
    (run : runDeferring key exhaustive doc f ask = .ok hits) :
    visible d hits = [] := by
  have good : Adequate d empty doc.body f := by
    intro r hr xs ys small _
    cases small
    refine ⟨fun _ => false,by simp,?_⟩
    intro env _ a hit yes
    exact False.elim (skip (List.any_eq_true.mpr ⟨r,hr,by rw [← head_name hit]; exact includes yes⟩))
  have other : runDeferring key empty doc f ask = .ok [] := by
    unfold runDeferring at run ⊢
    split
    · rw [empty_rules]; rfl
    next no => rw [ite_eq_right no] at run; contradiction
  exact (document (fun _ => refl _) good other run).symm

private theorem sources {g : Hit → Except String Induction.Instance}
    (keeps : ∀ h r, g h = .ok r → r.source = h)
    {hits : List Hit} {rs : List Induction.Instance} (ok : hits.mapM g = .ok rs) :
    rs.map Support.Ground.source = hits := by
  induction hits generalizing rs with
  | nil => cases ok; rfl
  | cons h hs ih =>
    rw [List.mapM_cons,bind_ok] at ok
    obtain ⟨r,hr,ok⟩ := ok
    rw [bind_ok] at ok
    obtain ⟨tail,ht,eq⟩ := ok
    cases eq
    rw [List.map_cons,keeps h r hr,ih ht]

private theorem ignored_step {step : Induction.Step pol} {d : Request} {f : Frame}
    {ask : Lookup} {rs : List Induction.Instance}
    (skip : ¬step.doc.body.rules.any (fun r => d.includes r.result.name))
    (run : step.instancesWith exhaustive f ask = .ok rs) :
    visible d (Induction.close rs) = [] := by
  rw [Induction.Step.instancesWith,bind_ok] at run
  obtain ⟨hits,read,more⟩ := run
  have none := ignored skip read
  have eq : rs.map Support.Ground.source = hits := by
    refine sources ?_ more
    intro h r ok
    dsimp only at ok
    split at ok <;> try contradiction
    rw [bind_ok] at ok
    obtain ⟨_,_,eq⟩ := ok
    cases eq; rfl
  apply List.filter_eq_nil_iff.mpr
  intro h hh
  obtain ⟨r,hr,rfl,_⟩ := (Induction.hit_iff _ _).mp hh
  exact List.filter_eq_nil_iff.mp none _ (by rw [← eq]; exact List.mem_map_of_mem hr)

private theorem all_bind (p : Program) (f : Frame) :
    Adequate {} Rel.bind p f := by
  intro r _ xs ys small full
  apply assign_retains (d := {}) _ full
  simp [Layers.Selection.assign,small]

private theorem step_eq {step : Induction.Step pol} {f : Frame} {a b : Lookup}
    {rs ss : List Induction.Instance} (ext : Extends a b)
    (left : step.instancesWith Rel.bind f a = .ok rs)
    (right : step.instancesWith exhaustive f b = .ok ss) : rs = ss := by
  rw [Induction.Step.instancesWith,bind_ok] at left right
  obtain ⟨xs,x,xs'⟩ := left
  obtain ⟨ys,y,ys'⟩ := right
  have eq := document ext (all_bind _ _) x y
  have all (hs : List Hit) : visible {} hs = hs := List.filter_eq_self.mpr (fun _ _ => rfl)
  rw [all,all] at eq
  subst ys
  exact Except.ok.inj (xs'.symm.trans ys')

theorem stage {st : Layers.Stage pol} {d : Request} {f : Frame}
    {a b : Lookup} {xs ys : List Hit} (ext : Extends a b)
    (left : d.evaluate f a st = .ok xs)
    (right : st.evaluate exhaustive exhaustive f b = .ok ys) :
    visible d xs = visible d ys := by
  unfold Layers.Selection.evaluate at left
  split at left
  · cases st with
    | plain doc =>
      exact document (doc := doc) (key := none) ext (fun _ _ _ _ => assign_retains) left right
    | inductiveRule step =>
      cases x : step.instancesWith Rel.bind f a <;> simp [Layers.Stage.evaluate,x,Except.map] at left
      cases y : step.instancesWith exhaustive f b <;> simp [Layers.Stage.evaluate,y,Except.map] at right
      rw [← left,← right,step_eq ext x y]
  next skip =>
    cases left
    cases st with
    | plain doc => exact (ignored (doc := doc) (key := none) skip right).symm
    | inductiveRule step =>
      cases y : step.instancesWith exhaustive f b <;> simp [Layers.Stage.evaluate,y,Except.map] at right
      subst ys
      exact (ignored_step skip y).symm

end Law.Focus
