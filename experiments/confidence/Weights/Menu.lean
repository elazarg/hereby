import Weights.Elicit
import Weights.Meaning

/-! Which single assessment can settle the decision at least cost?
    A cutoff must work on every admitted weighting. A cheaper assessment
    can be ruled out by two answers to the decision at the same share,
    or by a weighting on which the proposed share is undefined. -/
namespace Weights

variable {t : Table}

/-- Link each of the four supported comparisons to the two counts a
    reader can get from a log. The denominator has to be positive. -/
theorem Threshold.problem_counts {h : Threshold} {js : List (Judgment t)} {event within : Event t}
    {p : Problem} (made : h.problem t js event within = .ok p) (w : Mass t) :
    (p.question.admits (weighting w.values) → 0 < w.count within) ∧
    (p.question.passes (weighting w.values) ↔
      h.op.test (h.den * w.count (fun r => within r && event r)) (h.num * w.count within) = true) := by
  let low := excess t.n (column event) (column within) h.num h.den
  have gap : dot (form low) (weighting w.values) t.n =
      h.den * w.count (fun r => within r && event r) - h.num * w.count within := by
    simp only [low, dot_excess, Mass.count, dot_mark]
    rfl
  have high : dot (form (low.map (0 - ·))) (weighting w.values) t.n =
      -dot (form low) (weighting w.values) t.n := by
    rw [← dot_neg]
    apply dot_same
    intro r _
    simp [form,List.getD_eq_getElem?_getD]
    cases low[r]? <;> simp
  unfold Threshold.problem at made
  simp only [bind,Except.bind,pure,Except.pure,throw,throwThe,MonadExceptOf.throw] at made
  repeat' split at made
  all_goals try contradiction
  all_goals
    injection made with made
    subst p
    constructor
    · exact fun adm => adm.2
    · dsimp [low] at high gap
      simp only [Problem.question,Question.passes,Law.Comparison.test, decide_eq_true_eq, *]
      simp <;> omega

/-- Cost is an author's estimate for asking this source one question. -/
structure Offer (t : Table) where
  name : String
  source : String
  cost : Nat
  event : Event t
  condition : Event t

/-- Exclude asking for the target share itself or its complement, even
    if the event uses another name or differs outside the observation. -/
def Offer.eligible (c : Offer t) (d : Issue t) : Bool :=
  !(t.indices.all fun r => c.condition r == d.within r) ||
    ((t.indices.any fun r => d.within r && c.event r == d.event r) &&
     (t.indices.any fun r => d.within r && c.event r != d.event r))

/-- A rule sees the numerator and denominator of the offered share.
    The population size is not a third input. Every admitted weighting
    must give this offer a defined rate. -/
def Usable (d : Issue t) (c : Offer t) : Prop :=
  c.eligible d = true ∧ ∃ rule : Int → Int → Prop, ∀ w : Mass t,
    d.problem.question.admits (weighting w.values) →
      0 < w.count c.condition ∧ (d.problem.question.passes (weighting w.values) ↔
        rule (w.count fun r => c.condition r && c.event r) (w.count c.condition))

abbrev Cut (d : Issue t) (c : Offer t) :=
  Separator d.standard t d.judgments d.event d.within c.event c.condition

abbrev Pair (d : Issue t) (c : Offer t) :=
  Counterexample d.standard t d.judgments d.event d.within c.event c.condition

theorem cut_usable {d : Issue t} {c : Offer t} (allowed : c.eligible d = true)
    (cut : Cut d c) : Usable d c := by
  refine ⟨allowed, fun a b => cut.cutoff.op.test (cut.cutoff.den * a) (cut.cutoff.num * b) = true, ?_⟩
  intro w adm
  have same : d.problem = cut.original := Except.ok.inj (d.compiled.symm.trans cut.asked)
  rw [same] at adm ⊢
  obtain ⟨defined,equiv⟩ := cut.correct _ adm
  obtain ⟨positive,counts⟩ := Threshold.problem_counts cut.compiled w
  exact ⟨positive defined, equiv.trans counts⟩

theorem pair_excludes {d : Issue t} {c : Offer t} (pair : Pair d c) : ¬ Usable d c := by
  rintro ⟨_,rule,good⟩
  have same : d.problem = pair.original := Except.ok.inj (d.compiled.symm.trans pair.asked)
  rw [same] at good
  exact pair.noRule rule fun w adm _ => (good w adm).2

/-- The witnesses stay available for explaining each exclusion. -/
inductive Assessment (d : Issue t) (c : Offer t) where
  | repeated (same : c.eligible d = false)
  | undefined (w : Mass t) (adm : d.problem.question.admits (weighting w.values))
      (empty : w.count c.condition = 0)
  | insufficient (pair : Pair d c)
  | sufficient (allowed : c.eligible d = true) (cut : Cut d c)
  | unresolved (reason : String)

variable {d : Issue t} {c : Offer t}

def Assessment.rejected : Assessment d c → Bool
  | .repeated .. | .undefined .. | .insufficient .. => true
  | .sufficient .. | .unresolved .. => false

theorem Assessment.excludes (a : Assessment d c) (h : a.rejected = true) : ¬ Usable d c := by
  cases a with
  | repeated same => simp [Usable,same]
  | undefined w adm empty =>
    rintro ⟨_,_,works⟩
    have := (works w adm).1
    omega
  | insufficient pair => exact pair_excludes pair
  | sufficient | unresolved => contradiction

/-- Always check the support against the original decision, including its
    observation. An unconditional test would discard legitimate candidates. -/
private def assess (d : Issue t) (c : Offer t) : Except String (Assessment d c) := do
  if allowed : c.eligible d = true then
    let positive := { d.problem with target := mark t.n (column c.condition), strict := true }
    if let some xs := positive.weighting (some false) then
      if size : xs.length = t.n then
        let w : Mass t := ⟨xs,size⟩
        if ok : d.problem.question.admits (weighting xs) ∧ w.count c.condition = 0 then
          return .undefined w ok.1 ok.2
      throw "invalid witness for a missing population"
    if let some cut ← d.elicit c.event c.condition then
      return .sufficient allowed cut
    if let some pair ← d.counterexample c.event c.condition then
      return .insufficient pair
    return .unresolved "neither a cutoff nor a counterexample was found"
  else
    return .repeated (by simpa using allowed)

/-- An offer and its assessment cannot be reassociated by position or name. -/
abbrev Entry (d : Issue t) := (c : Offer t) × Assessment d c

/-- Coverage is part of the input to the cost proof. An omitted candidate
    cannot simply disappear from the lower bound. -/
structure Survey (d : Issue t) (menu : List (Offer t)) where
  entries : List (Entry d)
  coverage : entries.map Sigma.fst = menu

structure Selection (d : Issue t) (menu : List (Offer t)) where
  offer : Offer t
  listed : offer ∈ menu
  allowed : offer.eligible d = true
  cut : Cut d offer

variable {menu : List (Offer t)}

theorem Selection.usable (s : Selection d menu) : Usable d s.offer := cut_usable s.allowed s.cut

/-- If a cheaper offer is unresolved, a verified cutoff remains useful,
    but its cost has not been proved minimal. -/
inductive Advice (d : Issue t) (menu : List (Offer t)) where
  | cheapest (s : Selection d menu)
      (minimal : ∀ c ∈ menu, Usable d c → s.offer.cost ≤ c.cost)
  | impossible (excluded : ∀ c ∈ menu, ¬ Usable d c)
  | incomplete (bestFound : Option (Selection d menu))

private def Survey.best (survey : Survey d menu) : Option (Selection d menu) := Id.run do
  let mut best : Option (Selection d menu) := none
  for row in survey.entries.attach do
    let .sufficient allowed cut := row.val.snd | continue
    if let some current := best then
      if current.offer.cost ≤ row.val.fst.cost then continue
    have listed : row.val.fst ∈ menu := by
      apply (congrArg (fun xs => row.val.fst ∈ xs) survey.coverage).mp
      exact List.mem_map_of_mem row.property
    best := some ⟨row.val.fst,listed,allowed,cut⟩
  return best

/-- Check a proposed lower bound on every row, independently of the
    procedure that proposed the cheapest offer. -/
private theorem Survey.bound (survey : Survey d menu) (keep : Offer t → Bool)
    (ok : survey.entries.all (fun row => row.snd.rejected || keep row.fst) = true) :
    ∀ c ∈ menu, Usable d c → keep c = true := by
  rw [← survey.coverage]
  intro c listed usable
  obtain ⟨⟨offer,a⟩,mem,rfl⟩ := List.mem_map.mp listed
  exact (Bool.or_eq_true_iff.mp (List.all_eq_true.mp ok _ mem)).resolve_left
    (fun rejected => a.excludes rejected usable)

def Survey.advice (survey : Survey d menu) : Advice d menu :=
  match survey.best with
  | some s =>
    let keep := fun (c : Offer t) => decide (s.offer.cost ≤ c.cost)
    if ok : survey.entries.all (fun row => row.snd.rejected || keep row.fst) then
      .cheapest s fun c mem works => of_decide_eq_true (survey.bound keep ok c mem works)
    else .incomplete (some s)
  | none =>
    if ok : survey.entries.all (fun row => row.snd.rejected || false) then
      .impossible fun c mem works => Bool.false_ne_true (survey.bound (fun _ => false) ok c mem works)
    else .incomplete none

/-- A decided case requires no assessment. A clash or an impossible
    observation is an error, not a reason to switch to a different model. -/
inductive Review (t : Table) (menu : List (Offer t)) where
  | settled (reply : Reply)
  | surveyed (issue : Issue t) (survey : Survey issue menu)

def Threshold.review (h : Threshold) (t : Table) (js : List (Judgment t))
    (event within : Event t) (menu : List (Offer t)) : Except String (Review t menu) := do
  unless (menu.map (·.name)).Nodup do throw "duplicate offer name"
  for c in menu do
    if c.name.isEmpty || c.source.isEmpty then throw "each offer needs a name and source"
  let answer ← h.ask t js event within
  if answer.kind == .incoherent then
    throw s!"these judgments cannot all stand — {String.intercalate ", " answer.reasons}"
  if answer.kind != .«open» then return .settled answer
  match compiled : h.problem t js event within with
  | .error e => throw e
  | .ok p =>
    let d : Issue t := ⟨h,js,event,within,p,compiled⟩
    let entry := fun (c : Offer t) => (⟨c,match assess d c with
      | .ok a => a
      | .error reason => .unresolved reason⟩ : Entry d)
    return .surveyed d ⟨menu.map entry,by simp [entry,Function.comp_def]⟩

end Weights
