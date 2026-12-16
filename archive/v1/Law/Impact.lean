import Law.Quantification
import Law.Focus

/-! Withdraw named evidence and run the same question again. The edit acts
    on the source, before views, validation, induction and evaluation. -/
namespace Law.Book.Impact
open Law.Rel

/-- A shared finding occurs once in the source. A listed finding belongs
    to exactly one reading, numbered from one. Keep its original polarity. -/
structure Premise where
  reading : Option Nat
  atom : Atom
  positive : Bool
  deriving Repr, DecidableEq

def premises {catalog} (d : Certified catalog) : List Premise :=
  d.plan.base.fixed.map (fun (a,b) => ⟨none,a,b⟩) ++
  d.source.readings.zipIdx.flatMap fun (r,i) =>
    r.facts.map fun (a,b) => ⟨some (i+1),a,b⟩

/-- Only authored Yes/No entries are deletable. A field choice is one
    correlated assignment and cannot be edited as independent cells. -/
def withdraw {catalog} (d : Certified catalog) (edit : List Premise) :
    Except String (Certified catalog) := do
  unless edit.Nodup && edit.all (premises d).contains do
    throw "expected distinct explicit findings at their original locations"
  let keep := fun i (a,b) => !edit.contains ⟨i,a,b⟩
  let base := {d.plan.base with fixed := d.plan.base.fixed.filter (keep none)}
  let rows := d.source.readings.zipIdx.map fun (r,i) =>
    {r with facts := r.facts.filter (keep (some (i+1)))}
  let s := {d.source with readings := rows, evidence := {d.source.evidence with base := base.text}}
  s.checkWith catalog

inductive Outcome (α : Type) where
  | rejected (reason : String)
  | failed (reason : String)
  | evaluated (value : α)
  deriving Repr, DecidableEq

structure Trial (α : Type) where
  removed : List Premise
  after : Outcome α

structure Study (α : Type) where
  before : α
  trials : List (Trial α)

/-- Recheck each edited source independently. A successful compilation can
    still leave a missing lookup, a conflicting derived key or an overflow. -/
def experiment {catalog} (d : Certified catalog) (observe : Certified catalog → Except String α)
    (edits : List (List Premise)) : Except String (Study α) := do
  let before ← observe d
  let trials := edits.map fun edit =>
    let result := match withdraw d edit with
      | .error msg => Outcome.rejected msg
      | .ok other => match observe other with
        | .error msg => .failed msg
        | .ok value => .evaluated value
    Trial.mk edit result
  return ⟨before,trials⟩

def edits (xs : List Premise) (depth : Nat) :=
  (List.range (min depth xs.length)).flatMap fun k => Fields.pick xs (k+1)

def study {catalog} (d : Certified catalog) (q : Question) (cut : Option Cutoff := none)
    (depth : Nat := 1) : Except String (Study Response) :=
  experiment d (·.ask q cut) (edits (premises d) depth)

def focusedStudy {catalog} (d : Certified catalog) (target : Atom) (depth : Nat := 1) :
    Except String (Study Response) :=
  experiment d (fun other => do return ⟨.ground (← other.focus target),none⟩) (edits (premises d) depth)

/-- If the author asked a question about the family, changes to one
    reading can leave that answer intact. Otherwise compare each verdict. -/
def decision (r : Response) : List Verdict :=
  match r.across with
  | some (scope,t) => [(Quantifier.ofScope scope).evaluate t]
  | none => r.answers.votes.map Prod.snd

/-- Direct grounds and uncovered keys can change under the same verdict.
    This observation makes no assertion about deeper derivations. -/
def sameEvidence (x y : Response) : Bool :=
  match x.answers,y.answers with
  | .ground a,.ground b => a == b
  | .roster _ a,.roster _ b => a.map (·.members) == b.map (·.members)
  | _,_ => false

/-- A joint change requires actual, unchanged results for every nonempty
    proper subedit. In particular a rejected singleton cannot certify a pair.
    Do not assume monotonicity under removal. -/
def Study.joint [DecidableEq β] (s : Study α) (observe : α → β) (t : Trial α) : Bool :=
  let before := observe s.before
  t.removed.length > 1 && (match t.after with
    | .evaluated a => decide (observe a ≠ before)
    | _ => false) &&
  (edits t.removed (t.removed.length - 1)).all fun smaller =>
    s.trials.any fun other => other.removed == smaller && match other.after with
      | .evaluated a => decide (observe a = before)
      | _ => false

/-- Every proper nonempty subset in source order has a successful replay
    with an unchanged observation. Checking just immediate predecessors
    would be insufficient when negative premises can become enabled. -/
theorem Study.joint_proper [DecidableEq β] {s : Study α} {observe : α → β} {t : Trial α}
    (ok : s.joint observe t = true) {xs : List Premise} (sub : xs.Sublist t.removed)
    (nonempty : 0 < xs.length) (proper : xs.length < t.removed.length) :
    ∃ u ∈ s.trials, u.removed = xs ∧
      ∃ v, u.after = .evaluated v ∧ observe v = observe s.before := by
  have tested : xs ∈ edits t.removed (t.removed.length - 1) := by
    apply List.mem_flatMap.mpr
    refine ⟨xs.length-1,List.mem_range.mpr (by omega),Fields.pick_iff.mpr ⟨sub,by omega⟩⟩
  unfold joint at ok
  have replay := List.all_eq_true.mp (Bool.and_eq_true_iff.mp ok).2 xs tested
  obtain ⟨u,hu,h⟩ := List.any_eq_true.mp replay
  obtain ⟨same,valid⟩ := Bool.and_eq_true_iff.mp h
  refine ⟨u,hu,beq_iff_eq.mp same,?_⟩
  cases e : u.after <;> simp [e] at valid
  exact ⟨_,rfl,valid⟩

end Law.Book.Impact
