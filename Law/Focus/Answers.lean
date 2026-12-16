import Law.Focus.Execution
import Law.Query

/-! Agreement extends through coverage classification, including the list
    of unresolved keys and the ordered grounds for a supported answer. -/
namespace Law.Focus
open Law.Book Law.Rel Law.Indexed

def requested (policy : Coverage.Policy) (target : Atom) :=
  target :: (Coverage.required policy target).filterMap id

theorem classify {d : Request} {policy : Coverage.Policy} {target : Atom} {xs ys : List Hit}
    (asks : ∀ a ∈ requested policy target, d.allows a)
    (same : visible d xs = visible d ys) :
    Answer.classify policy target xs = Answer.classify policy target ys := by
  have project (hs : List Hit) :
      (visible d hs).filter (·.conclusion == target) = hs.filter (·.conclusion == target) := by
    rw [visible,List.filter_filter]
    apply List.filter_congr
    intro h _
    by_cases he : h.conclusion = target
    · simp [he,asks target (by simp [requested])]
    · simp [he]
  have grounds := (project xs).symm.trans
    ((congrArg (List.filter (fun h : Hit => h.conclusion == target)) same).trans (project ys))
  have gates :
      (Coverage.required policy target).filter (fun g => !(g.any (xs.map Hit.conclusion).contains)) =
      (Coverage.required policy target).filter (fun g => !(g.any (ys.map Hit.conclusion).contains)) := by
    apply List.filter_congr
    rintro (_|a) mem
    · rfl
    have yes := asks a (List.mem_cons_of_mem _ (List.mem_filterMap.mpr ⟨_,mem,rfl⟩))
    have eq : (xs.map Hit.conclusion).contains a = (ys.map Hit.conclusion).contains a := by
      rw [Bool.eq_iff_iff,List.contains_iff_mem,List.contains_iff_mem,contains same yes]
    simp only [Option.any,eq]
  simp only [Answer.classify,List.nil_append,grounds,gates]

def IndexedRows (p : Plan) := ∀ row ∈ p.rows, ∃ s,
  inputs p.program {p.base with fixed := p.base.fixed ++ row.facts} = some s

private theorem reading {p : Plan} {target : Atom} {d : Request}
    (plain : p.boundaries = []) (checked : Layers.check .sorts p.program true = .ok p.first)
    (indexed : IndexedRows p) (asks : ∀ a ∈ requested p.coverage target, d.allows a)
    {row : Fields.Reading} (mem : row ∈ p.rows)
    {xs ys : List Hit} {a b : Lookup}
    (small : p.initialWith {p.base with fixed := p.base.fixed ++ row.facts} (some d) = .ok (xs,a))
    (full : p.initialWith {p.base with fixed := p.base.fixed ++ row.facts} none = .ok (ys,b)) :
    Answer.classify p.coverage target xs = Answer.classify p.coverage target ys := by
  obtain ⟨_,start⟩ := Plan.initial_trace plain small
  obtain ⟨_,finish⟩ := Plan.initial_trace plain full
  obtain ⟨s,built⟩ := indexed _ mem
  have right := context_exhaustive checked built finish
  simp only [Context.start,Option.isSome_some,↓reduceIte,Context.run,Option.getD_some] at start
  rw [bind_ok] at start
  obtain ⟨⟨us,next⟩,left,eq⟩ := start
  cases eq
  exact classify asks (walk (fun _ => refl _) rfl left right).1

theorem answers {p : Plan} {target : Atom} {d : Request}
    (plain : p.boundaries = []) (checked : Layers.check .sorts p.program true = .ok p.first)
    (indexed : IndexedRows p) (asks : ∀ a ∈ requested p.coverage target, d.allows a)
    {xs ys : List (Option Nat × Answer)}
    (small : p.initialAnswers target (some d) = .ok xs)
    (full : p.initialAnswers target none = .ok ys) : xs = ys := by
  unfold Plan.initialAnswers at small full
  have sub : ∀ e ∈ p.rows.zipIdx, e.1 ∈ p.rows := by
    intro e h
    simpa using List.mem_map_of_mem (f := Prod.fst) h
  generalize p.rows.zipIdx = rows at sub small full
  induction rows generalizing xs ys with
  | nil => cases small; cases full; rfl
  | cons e rest ih =>
    obtain ⟨row,i⟩ := e
    rw [List.mapM_cons,bind_ok] at small full
    obtain ⟨_,one,tail⟩ := small
    obtain ⟨_,two,more⟩ := full
    rw [bind_ok] at tail more
    obtain ⟨_,x,ex⟩ := tail
    obtain ⟨_,y,ey⟩ := more
    have eq := ih (fun e he => sub e (by simp [he])) x y
    dsimp only at one two
    split at one <;> try contradiction
    next h =>
      split at two <;> try contradiction
      next k =>
        cases ex; cases ey; cases one; cases two
        rw [reading plain checked indexed asks (sub (row,i) (by simp)) h k,eq]

end Law.Focus
