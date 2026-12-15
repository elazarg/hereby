import Law.Procedure

/-! Post-score alternative to carrying a transcript into every search.
    Keep the answers to just those history tests still in scope. -/
namespace Law.Procedure

private def watched : Gate → Option Event
  | .seen e | .absent e => some e
  | .certain _ _ => none

def tests (p : PolicyDoc) (s : State) :=
  s.remaining.flatMap Step.gates ++ p.exits.flatMap Exit.gates

def flags (p : PolicyDoc) (s : State) :=
  ((tests p s).filterMap watched).eraseDups.filter s.log.contains

/-- An internal search state only. This is not a transcript for an auditor. -/
def compact (p : PolicyDoc) (s : State) : State := {s with log := flags p s}

structure Related (p : PolicyDoc) (s t : State) : Prop where
  records : s.records = t.records
  remaining : s.remaining = t.remaining
  events : ∀ g ∈ tests p s, ∀ e, watched g = some e → s.log.contains e = t.log.contains e

variable {p : PolicyDoc} {s t : State}

theorem sufficient (p : PolicyDoc) (s : State) : Related p s (compact p s) := by
  refine ⟨rfl,rfl,?_⟩
  intro g mem e eq
  have he := List.mem_filterMap.mpr (show ∃ x ∈ tests p s, watched x = some e from ⟨g,mem,eq⟩)
  rw [Bool.eq_iff_iff]
  simp [compact,flags,he]

theorem Related.all (h : Related p s t) (gs : List Gate) (sub : gs ⊆ tests p s) :
    gs.all (Gate.holds s) = gs.all (Gate.holds t) := by
  have same : ∀ g ∈ gs, Gate.holds s g = Gate.holds t g := by
    intro g mem
    have he := h.events g (sub mem)
    cases g with
    | seen e => exact he e rfl
    | absent e => exact congrArg (!·) (he e rfl)
    | certain _ _ => simp only [Gate.holds,h.records]
  rw [Bool.eq_iff_iff,List.all_eq_true,List.all_eq_true]
  exact forall_congr' fun g => forall_congr' fun m => by rw [same g m]

theorem Related.menu (h : Related p s t) : s.menu = t.menu := by
  unfold State.menu
  rw [← h.remaining]
  apply List.filter_congr
  intro m hm
  exact h.all m.gates fun _ hg => List.mem_append_left _ (List.mem_flatMap.mpr ⟨m,hm,hg⟩)

theorem Related.routes (h : Related p s t) : p.routes s = p.routes t := by
  unfold PolicyDoc.routes
  congr 1
  apply List.filter_congr
  intro x hx
  exact h.all x.gates fun _ hg => List.mem_append_right _ (List.mem_flatMap.mpr ⟨x,hx,hg⟩)

theorem Related.next (h : Related p s t) (m : Step) (r : String) :
    Related p (s.next m r) (t.next m r) := by
  refine ⟨by simp only [State.next,h.records],by simp only [State.next,h.remaining],?_⟩
  intro g mem e eq
  have keep : g ∈ tests p s := by
    rcases List.mem_append.mp mem with left | right
    · obtain ⟨a,ha,hg⟩ := List.mem_flatMap.mp left
      exact List.mem_append_left _ (List.mem_flatMap.mpr ⟨a,List.mem_of_mem_erase ha,hg⟩)
    · exact List.mem_append_right _ right
  simp only [State.next,List.contains_append,h.events g keep e eq]

theorem Related.within (h : Related p s t) (goal : Goal) (n : Nat) :
    Procedure.within p goal n s = Procedure.within p goal n t := by
  induction n generalizing s t with
  | zero => simp only [Procedure.within,done,PolicyDoc.known,h.records,h.routes]
  | succ n ih =>
    simp only [Procedure.within,done,PolicyDoc.known,h.records,h.routes,h.menu]
    congr 1
    apply List.any_congr rfl
    intro m
    apply List.all_congr (by simp only [Step.replies,h.records])
    intro r
    exact ih (h.next m r)

theorem Related.cost (h : Related p s t) (goal : Goal) :
    Procedure.cost p goal s = Procedure.cost p goal t := by
  unfold Procedure.cost
  rw [h.remaining]
  exact congrArg (fun f => (List.range (t.remaining.length+1)).find? f)
    (funext (h.within goal))

end Law.Procedure
