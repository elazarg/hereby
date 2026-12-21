import Weights.Judgments

/-! Can one question about another share settle an open decision?
    Find a weighting exactly on the decision boundary. Its other share
    proposes a cutoff. Check both implications on all admitted weightings.
    For strict thresholds check the two closed complements instead. -/
namespace Weights

private def guaranteed (p : Problem) := ∀ w, p.question.admits w → p.question.passes w

private def check (p : Problem) : Except String (Option (PLift (guaranteed p))) := do
  let .always _ _ _ proof ← p.decide | return none
  return some ⟨proof⟩

private def closed (p : Problem) : List Int :=
  if p.strict then p.target.map (0 - ·) else p.target

private def implies (p : Problem) (a b : List Int) : Problem :=
  { p with statements := a :: p.statements, target := b, strict := false }

private theorem consequence {p : Problem} {a b : List Int} (ok : guaranteed (implies p a b))
    (w : Weighting) (adm : p.question.admits w) (ha : 0 ≤ dot (form a) w p.n) :
    0 ≤ dot (form b) w p.n := by
  apply ok w
  refine ⟨?_,adm.2⟩
  intro c mem
  rcases List.mem_cons.mp mem with eq | rest
  · exact eq ▸ ha
  · exact adm.1 c rest

private theorem closed_iff (p : Problem) (w : Weighting) :
    0 ≤ dot (form (closed p)) w p.n ↔
      if p.strict then ¬ p.question.passes w else p.question.passes w := by
  have neg : form (p.target.map (0 - ·)) = fun r => 0 - form p.target r := by
    funext r
    simp [form,List.getD_eq_getElem?_getD]
    cases p.target[r]? <;> simp
  cases h : p.strict
  · simp [closed, h, Question.passes, Problem.question]
  · simp only [closed, h, ite_true, neg, dot_neg]
    simp [Question.passes, Problem.question, h]

/-- A successful check proves the candidate is defined and agrees with
    the original decision for every weighting admitted by that decision. -/
def Separates (p q : Problem) : Prop :=
  ∀ w, p.question.admits w → q.question.admits w ∧ (p.question.passes w ↔ q.question.passes w)

/-- Passing the sufficient test settles the decision in favor. Failing
    the necessary test settles it against. There may be a gap. -/
def Brackets (p sufficient necessary : Problem) : Prop :=
  ∀ w, p.question.admits w → sufficient.question.admits w ∧ necessary.question.admits w ∧
    (sufficient.question.passes w → p.question.passes w) ∧
    (p.question.passes w → necessary.question.passes w)

private def verify (p a b : Problem) : Except String (Option (PLift (Brackets p a b))) := do
  if same : p.n = a.n ∧ p.n = b.n ∧ p.statements = a.statements ∧ p.statements = b.statements ∧
      p.strict = a.strict ∧ p.strict = b.strict ∧ a.support = b.support then
    let some support ← check { p with target := a.support, strict := true } | return none
    -- For strict tests the closed sides are complements, reversing both arrows.
    let some left ← check (implies p (if p.strict then closed b else closed a) (closed p)) | return none
    let some right ← check (implies p (closed p) (if p.strict then closed a else closed b)) | return none
    return some ⟨by
      intro w adm
      obtain ⟨an,bn,ac,bc,as',bs,den⟩ := same
      have pos : 1 ≤ dot (form a.support) w p.n := support.down w adm
      have original := adm.1
      simp only [Problem.question] at original
      refine ⟨⟨by simpa only [Problem.question,← an,← ac] using original,
        by simpa only [Problem.question,← an] using pos⟩,
        ⟨by simpa only [Problem.question,← bn,← bc] using original,
        by simpa only [Problem.question,← bn,← den] using pos⟩,?_⟩
      have lo := consequence left.down w adm
      have hi := consequence right.down w adm
      have ca := closed_iff a w
      have cb := closed_iff b w
      rw [← an,← as'] at ca
      rw [← bn,← bs] at cb
      cases st : p.strict <;> simp only [st,ite_true,Bool.false_eq_true,ite_false] at ca cb lo hi
      · rw [ca,closed_iff,st] at lo
        rw [closed_iff,cb,st] at hi
        exact ⟨lo,hi⟩
      · rw [cb,closed_iff,st] at lo
        rw [closed_iff,ca,st] at hi
        exact ⟨fun yes => Classical.byContradiction fun no => hi no yes,
          fun yes => Classical.byContradiction fun no => lo no yes⟩⟩
  return none

/-- A decision and the linear problem actually compiled from it. -/
structure Issue (t : Table) where
  standard : Threshold
  judgments : List (Judgment t)
  event : Event t
  within : Event t
  problem : Problem
  compiled : standard.problem t judgments event within = .ok problem

private def boundary (p : Problem) : Problem :=
  { p with statements := p.target :: p.target.map (0 - ·) :: p.statements }

/-- The proposed comparison, the compiled question it denotes, and the
    proof that either answer decides the original question. -/
structure Separator (h : Threshold) (t : Table) (js : List (Judgment t))
    (event within candidate condition : Event t) where
  original : Problem
  asked : h.problem t js event within = .ok original
  cutoff : Threshold
  question : Problem
  compiled : cutoff.problem t js candidate condition = .ok question
  correct : Separates original question

def Issue.elicit {t : Table} (d : Issue t) (candidate condition : Event t) :
    Except String (Option (Separator d.standard t d.judgments d.event d.within candidate condition)) := do
  let p := d.problem
  let tie := boundary p
  let some w := tie.weighting none | return none
  unless tie.question.admits (weighting w) do throw "invalid boundary witness"
  if size : w.length = t.n then
    let .ok (num,den) := portion t ⟨w,size⟩ candidate condition | return none
    for op in (if p.strict then [Law.Comparison.gt,.lt] else [.ge,.le]) do
      let cutoff : Threshold := ⟨op,num,den⟩
      match compiled : cutoff.problem t d.judgments candidate condition with
      | .error e => throw e
      | .ok q =>
        if let some proof ← verify p q q then
          return some ⟨p,d.compiled,cutoff,q,compiled,by
            intro w adm
            obtain ⟨live,_,back,forth⟩ := proof.down w adm
            exact ⟨live,forth,back⟩⟩
    return none
  throw "invalid boundary witness size"

/-- Try a candidate chosen by the caller. Failure to find a separator
    makes no claim of impossibility. The observation and judgments stay fixed. -/
def Threshold.elicit (h : Threshold) (t : Table) (js : List (Judgment t))
    (event within candidate condition : Event t) :
    Except String (Option (Separator h t js event within candidate condition)) := do
  let answer ← h.ask t js event within
  if answer.kind == .incoherent then throw "cannot elicit from clashing judgments"
  if answer.kind != .«open» then return none
  match asked : h.problem t js event within with
  | .error e => throw e
  | .ok p => (Issue.mk h js event within p asked).elicit candidate condition

/-- A partial answer can be valuable even after a pair has ruled out a
    complete decision. Neither implication says what happens in the gap. -/
structure Screen {t : Table} (d : Issue t) (candidate condition : Event t) where
  sufficient : Threshold
  necessary : Threshold
  inner : Problem
  outer : Problem
  enough : sufficient.problem t d.judgments candidate condition = .ok inner
  required : necessary.problem t d.judgments candidate condition = .ok outer
  correct : Brackets d.problem inner outer

/-- Project the decision boundary onto a candidate share. Normalizing
    by its population can lose the original support restriction, so use
    these extrema only as proposals. Check both on the original problem. -/
def Issue.screen {t : Table} (d : Issue t) (candidate condition : Event t) :
    Except String (Option (Screen d candidate condition)) := do
  let p := d.problem
  let tie := { boundary p with support := mark t.n (column condition) }
  let part := mark t.n (column fun r => condition r && candidate r)
  let low ← tie.limit part false
  let high ← tie.limit part true
  for (op,strong,weak) in [(if p.strict then Law.Comparison.gt else .ge,high,low),
      (if p.strict then Law.Comparison.lt else .le,low,high)] do
    let sufficient : Threshold := ⟨op,strong.num,strong.den⟩
    let necessary : Threshold := ⟨op,weak.num,weak.den⟩
    match enough : sufficient.problem t d.judgments candidate condition,
        required : necessary.problem t d.judgments candidate condition with
    | .ok a, .ok b =>
      if let some proof ← verify p a b then
        return some ⟨sufficient,necessary,a,b,enough,required,proof.down⟩
    | .error e, _ | _, .error e => throw e
  return none

/-- Two copies of the original model and one positive unit. All constraints
    are homogeneous. Requiring a quantity to reach the unit makes it strictly
    positive. Equal conditional shares can be represented by equal numerators
    and equal denominators after scaling each copy by the other's denominator. -/
private def paired (p : Problem) (part whole : List Int) : Problem :=
  let zero := List.replicate p.n (0 : Int)
  let left := fun (xs : List Int) => xs ++ zero
  let right := fun (xs : List Int) => zero ++ xs
  let weak := fun (xs : List Int) => xs ++ [0]
  let positive := fun (xs : List Int) => xs ++ [-1]
  let neg := fun (xs : List Int) => xs.map (0 - ·)
  let same := fun xs => [weak (xs ++ neg xs),weak (neg xs ++ xs)]
  let pass := (if p.strict then positive else weak) (left p.target)
  let fail := (if p.strict then weak else positive) (right (neg p.target))
  let constraints := p.statements.flatMap (fun f => [weak (left f),weak (right f)]) ++
    [positive (left p.support), positive (right p.support), positive (left whole), pass, fail] ++
    same whole ++ same part
  let unit := zero ++ zero ++ [1]
  ⟨2*p.n + 1,constraints,unit,unit,false⟩

def Mass.count {t : Table} (w : Mass t) (e : Event t) : Int :=
  dot (form (mark t.n (column e))) (weighting w.values) t.n

/-- The two decisions disagree even though the proposed conditional share
    is defined and identical. Both witnesses refer to the same enumeration. -/
structure Counterexample (h : Threshold) (t : Table) (js : List (Judgment t))
    (event within candidate condition : Event t) where
  original : Problem
  asked : h.problem t js event within = .ok original
  yes : Mass t
  no : Mass t
  met : original.question.admits (weighting yes.values) ∧ original.question.passes (weighting yes.values)
  missed : original.question.admits (weighting no.values) ∧ ¬ original.question.passes (weighting no.values)
  positive : 0 < yes.count condition
  sameWhole : yes.count condition = no.count condition
  samePart : yes.count (fun r => condition r && candidate r) = no.count (fun r => condition r && candidate r)

/-- Even a rule that sees both counts separately must agree on this pair.
    In particular no threshold on their ratio can reproduce the decision. -/
theorem Counterexample.noRule {h : Threshold} {t : Table} {js : List (Judgment t)}
    {event within candidate condition : Event t}
    (c : Counterexample h t js event within candidate condition) (rule : Int → Int → Prop) :
    ¬ ∀ w : Mass t, c.original.question.admits (weighting w.values) → 0 < w.count condition →
      (c.original.question.passes (weighting w.values) ↔
        rule (w.count fun r => condition r && candidate r) (w.count condition)) := by
  intro agrees
  have yes := (agrees c.yes c.met.1 c.positive).mp c.met.2
  rw [c.sameWhole,c.samePart] at yes
  exact c.missed.2 ((agrees c.no c.missed.1 (c.sameWhole ▸ c.positive)).mpr yes)

def Issue.counterexample {t : Table} (d : Issue t) (candidate condition : Event t) :
    Except String (Option (Counterexample d.standard t d.judgments d.event d.within candidate condition)) := do
  let p := d.problem
  let part : Event t := fun r => condition r && candidate r
  let pair := paired p (mark t.n (column part)) (mark t.n (column condition))
  let some w := pair.weighting none | return none
  let x := w.take t.n
  let y := (w.drop t.n).take t.n
  if size : x.length = t.n ∧ y.length = t.n then
    let yes : Mass t := ⟨x,size.1⟩
    let no : Mass t := ⟨y,size.2⟩
    if ok : (p.question.admits (weighting x) ∧ p.question.passes (weighting x)) ∧
        (p.question.admits (weighting y) ∧ ¬ p.question.passes (weighting y)) ∧
        0 < yes.count condition ∧ yes.count condition = no.count condition ∧
        yes.count part = no.count part then
      let ⟨met,missed,pos,whole,equal⟩ := ok
      return some ⟨p,d.compiled,yes,no,met,missed,pos,whole,equal⟩
  throw "the proposed pair failed its check"

/-- A positive result rules out *every* decision rule using only this
    share. A failed search is inconclusive. Check the two original questions
    directly so the caller need not trust the encoding of the paired search. -/
def Threshold.counterexample (h : Threshold) (t : Table) (js : List (Judgment t))
    (event within candidate condition : Event t) :
    Except String (Option (Counterexample h t js event within candidate condition)) := do
  let answer ← h.ask t js event within
  if answer.kind == .incoherent then throw "cannot elicit from clashing judgments"
  if answer.kind != .«open» then return none
  match asked : h.problem t js event within with
  | .error e => throw e
  | .ok p => (Issue.mk h js event within p asked).counterexample candidate condition

end Weights
