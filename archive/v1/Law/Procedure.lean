import Law.Review

/-! One file, one reviewer, finitely many one-use steps.
A step can report a membership truthfully, return a named non-answer,
or just record one of several external events. -/
namespace Law.Procedure
open Law.Fields Law.Questions Law.Rel

structure Test where
  key : String
  value : String
  deriving Repr, DecidableEq

def Test.holds (t : Test) (r : Case) : Bool :=
  ((r.evidence.selected.lookup t.key).getD []).contains t.value

structure Event where
  step : String
  reply : String
  deriving Repr, DecidableEq

inductive Gate where
  | seen (e : Event)
  | absent (e : Event)
  | certain (t : Test) (positive : Bool)
  deriving Repr, DecidableEq

structure Step where
  name : String
  test : Option Test
  other : Names
  gates : List Gate
  deriving Repr, DecidableEq

structure Exit where
  label : String
  gates : List Gate
  deriving Repr, DecidableEq

structure PolicyDoc where
  relation : String
  target : Target
  steps : List Step
  exits : List Exit
  deriving Repr, DecidableEq

structure State where
  records : List Case
  remaining : List Step
  log : List Event
  deriving Repr, DecidableEq

def PolicyDoc.start (p : PolicyDoc) (rs : List Case) : State := ⟨rs,p.steps,[]⟩

def Gate.holds (s : State) : Gate → Bool
  | .seen e => s.log.contains e
  | .absent e => !s.log.contains e
  | .certain t b => !s.records.isEmpty && s.records.all fun c => t.holds c == b

def State.menu (s : State) := s.remaining.filter fun m => m.gates.all (Gate.holds s)

def Step.alphabet (m : Step) : Names :=
  (if m.test.isSome then ["yes","no"] else []) ++ m.other

def Step.retain (m : Step) (rs : List Case) (r : String) :=
  match m.test with
  | none => rs
  | some t =>
    if r == "yes" || r == "no" then rs.filter fun c => t.holds c == (r == "yes")
    else rs

def Step.replies (m : Step) (s : State) :=
  m.alphabet.filter fun r => !(m.retain s.records r).isEmpty

def State.next (s : State) (m : Step) (r : String) : State :=
  ⟨m.retain s.records r, s.remaining.erase m, s.log ++ [⟨m.name,r⟩]⟩

def State.play (s : State) (e : Event) : Except String State := do
  let some m := s.menu.find? (·.name == e.step) | throw s!"step unavailable — {e.step}"
  unless (m.replies s).contains e.reply do throw s!"impossible reply — {e.reply}"
  return s.next m e.reply

theorem nonanswer (s : State) (m : Step) (r : String) (y : r ≠ "yes") (n : r ≠ "no") :
    (s.next m r).records = s.records := by
  simp only [State.next,Step.retain]
  split <;> simp [y,n]

theorem less (s : State) (m : Step) (r : String) (ok : m ∈ s.menu) :
    (s.next m r).remaining.length < s.remaining.length := by
  have mem := (List.mem_filter.mp ok).1
  have := List.length_pos_of_mem mem
  simp only [State.next, List.length_erase_of_mem mem]
  omega

/-- Two histories that leave the same evidence are indistinguishable
    to *every* records-only permission test. -/
theorem needs_history (a b : State) (eq : a.records = b.records)
    (m : Step) (yes : m ∈ a.menu) (no : m ∉ b.menu) :
    ¬ ∃ can : List Case → Prop, (can a.records ↔ m ∈ a.menu) ∧
                                 (can b.records ↔ m ∈ b.menu) := by
  rintro ⟨can,ha,hb⟩
  exact no (hb.mp (eq ▸ ha.mpr yes))

def PolicyDoc.known (p : PolicyDoc) (s : State) :=
  !s.records.isEmpty && s.records.all fun a => s.records.all (agree p.relation p.target a)

def PolicyDoc.routes (p : PolicyDoc) (s : State) :=
  (p.exits.filter fun e => e.gates.all (Gate.holds s)).map Exit.label

inductive Goal where
  | know
  | finish
  deriving Repr, DecidableEq

def done (p : PolicyDoc) (g : Goal) (s : State) :=
  p.known s || (g == .finish && !(p.routes s).isEmpty)

inductive Solvable (p : PolicyDoc) (g : Goal) : Nat → State → Prop
  | stop {n s} (ok : done p g s = true) : Solvable p g n s
  | ask {n s} (m : Step) (allowed : m ∈ s.menu)
      (all : ∀ r ∈ m.replies s, Solvable p g n (s.next m r)) :
      Solvable p g (n+1) s

def within (p : PolicyDoc) (g : Goal) : Nat → State → Bool
  | 0, s => done p g s
  | n+1, s => done p g s || s.menu.any fun m =>
    (m.replies s).all fun r => within p g n (s.next m r)

theorem exact (p : PolicyDoc) (g : Goal) (n : Nat) (s : State) :
    within p g n s = true ↔ Solvable p g n s := by
  induction n generalizing s with
  | zero =>
    exact ⟨Solvable.stop, fun h => by cases h with | stop e => exact e⟩
  | succ n ih =>
    simp only [within,Bool.or_eq_true,List.all_eq_true,List.any_eq_true,ih]
    constructor
    · rintro (h | ⟨m,mem,h⟩)
      · exact .stop h
      · exact .ask m mem h
    · intro h
      cases h with
      | stop h => exact .inl h
      | ask m mem next => exact .inr ⟨m,mem,next⟩

theorem enough {p : PolicyDoc} {g : Goal} {n : Nat} {s : State}
    (sol : Solvable p g n s) (k : Nat) (bound : s.remaining.length ≤ k) :
    Solvable p g k s := by
  induction sol generalizing k with
  | stop h => exact .stop h
  | @ask n s m mem _ ih =>
    cases k with
    | zero =>
      have := less s m "" mem
      omega
    | succ k =>
      refine .ask m mem fun r hr => ih r hr k ?_
      have := less s m r mem
      omega

def cost (p : PolicyDoc) (g : Goal) (s : State) :=
  (List.range (s.remaining.length+1)).find? fun k => within p g k s

theorem impossible (p : PolicyDoc) (g : Goal) (s : State) :
    cost p g s = none ↔ ∀ n, ¬ Solvable p g n s := by
  rw [cost,List.find?_eq_none]
  constructor
  · intro fail n sol
    have h := fail s.remaining.length (List.mem_range.mpr (Nat.lt_succ_self _))
    simp [(exact p g _ s).mpr (enough sol _ (Nat.le_refl _))] at h
  · intro fail n _
    simpa [exact] using fail n

theorem optimal {p : PolicyDoc} {g : Goal} {s : State} {n : Nat}
    (h : cost p g s = some n) :
    Solvable p g n s ∧ ∀ k < n, ¬Solvable p g k s := by
  unfold cost at h
  obtain ⟨works,i,hi,eq,neg⟩ := List.find?_eq_some_iff_getElem.mp h
  simp only [List.getElem_range] at eq neg
  subst i
  refine ⟨(exact p g n s).mp works,?_⟩
  intro k lt sol
  have hn := neg k lt
  simp [(exact p g k s).mpr sol] at hn

end Law.Procedure
