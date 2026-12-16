import Law.Focus.Stages

/-! Selected layers can safely feed other layers. The continuation lookup
    may answer fewer questions, but every answer agrees with a full run. -/
namespace Law.Focus
open Law.Rel Law.Indexed

theorem contains {d : Request} {xs ys : List Hit} (same : visible d xs = visible d ys)
    {a : Atom} (yes : d.allows a) :
    a ∈ xs.map Hit.conclusion ↔ a ∈ ys.map Hit.conclusion := by
  have project (hs : List Hit) : a ∈ (visible d hs).map Hit.conclusion ↔
      a ∈ hs.map Hit.conclusion := by
    simp only [visible,List.mem_map,List.mem_filter]
    constructor
    · rintro ⟨h,⟨mem,_⟩,eq⟩
      exact ⟨h,mem,eq⟩
    · rintro ⟨h,mem,eq⟩
      exact ⟨h,⟨mem,by rw [eq]; exact yes⟩,eq⟩
  rw [← project xs,← project ys,same]

private theorem member (a : Atom) (hits : List Hit) :
    (Layers.rows hits a.name).contains a.args = (hits.map Hit.conclusion).contains a := by
  cases a
  rw [Bool.eq_iff_iff]
  simp only [List.contains_iff_mem,Layers.rows,List.mem_filterMap,List.mem_map]
  apply exists_congr
  rintro ⟨_,_,⟨_,_⟩⟩
  simp

private theorem lookup (ask : Lookup) (names : Names) (hits : List Hit) (a : Atom) :
    Layers.extend ask names hits a =
      if a.name ∈ names then .ok ((hits.map Hit.conclusion).contains a) else ask a := by
  unfold Layers.extend
  induction names generalizing ask with
  | nil => simp
  | cons name rest ih =>
    rw [List.foldl_cons,ih]
    by_cases eq : name = a.name
    · subst name; rw [member]; simp
    · simp [eq,Ne.symm eq]

theorem publish {d : Request} {xs ys : List Hit} {small full : Lookup}
    (ext : Extends small full) (same : visible d xs = visible d ys) (names : Names) :
    Extends (d.publish small names xs) (Layers.extend full names ys) := by
  intro a
  by_cases hn : a.name ∈ names
  · cases ha : d.allows a with
    | false =>
      intro v ok
      simp [Layers.Selection.publish,hn,ha] at ok
    | true =>
      have eq : (xs.map Hit.conclusion).contains a = (ys.map Hit.conclusion).contains a := by
        rw [Bool.eq_iff_iff,List.contains_iff_mem,List.contains_iff_mem,contains same ha]
      unfold Layers.Selection.publish
      simp only [ha,Bool.not_true,Bool.and_false,Bool.false_eq_true,↓reduceIte,lookup,hn,eq]
      exact refl _
  · simpa [Layers.Selection.publish,hn,lookup] using ext a

theorem walk {d : Request} {f : Frame} {stages : List (Layers.Stage pol)}
    {a b next last : Lookup} {xs ys : Array Hit} {us vs : List Hit}
    (ext : Extends a b) (same : Agree d xs ys)
    (left : d.walk f stages a xs = .ok (us,next))
    (right : Layers.evaluateStages exhaustive exhaustive f stages b ys = .ok (vs,last)) :
    visible d us = visible d vs ∧ Extends next last := by
  induction stages generalizing a b xs ys with
  | nil =>
    cases left; cases right
    exact ⟨same,ext⟩
  | cons st rest ih =>
    rw [Layers.Selection.walk,bind_ok] at left
    rw [Layers.evaluateStages,bind_ok] at right
    obtain ⟨u,one,left⟩ := left
    obtain ⟨v,two,right⟩ := right
    have eq := stage ext one two
    apply ih (publish ext eq _) _ left right
    unfold Agree visible at *
    simp [List.filter_append,same,eq]

theorem run {d : Request} {f : Frame} {plan : Layers.Checked pol} {a b : Lookup}
    {us vs : List Hit} (ext : Extends a b)
    (left : plan.runWith d f a = .ok us)
    (right : Layers.runStages exhaustive exhaustive f plan.stages b #[] = .ok vs) :
    visible d us = visible d vs := by
  cases x : d.walk f plan.stages a #[] with
  | error => simp [Layers.Checked.runWith,x,Except.map] at left
  | ok pair =>
    obtain ⟨u,next⟩ := pair
    cases y : Layers.evaluateStages exhaustive exhaustive f plan.stages b #[] with
    | error => simp [Layers.runStages,y,Except.map] at right
    | ok pair =>
      obtain ⟨v,last⟩ := pair
      simp [Layers.Checked.runWith,x,Except.map] at left
      simp [Layers.runStages,y,Except.map] at right
      subst us vs
      exact (walk ext rfl x y).1

end Law.Focus
