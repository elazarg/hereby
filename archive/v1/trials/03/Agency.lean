import Law.Inquiry
import Law.Delegation

/-! Revision after scoring. A mandate is a complete, stipulated list of
    currently covered acts. A judgment is supplied for each full query.
    The result concerns only the authority defect in the scoped exercise. -/
namespace Agency
open Law

structure Query where
  principal : Nat
  agent : Nat
  counterparty : Nat
  act : Nat
  deriving DecidableEq

structure Findings where
  caused : Bool
  reasonableRepresentative : Bool
  reasonableScope : Bool
  deriving DecidableEq

structure Record where
  grants : Nat → Nat → List Nat
  findings : Query → Findings

inductive Authority where
  | absent | exceeded | covered
  deriving DecidableEq, Repr

def extent (grants : List Nat) (act : Nat) : Authority :=
  if grants.isEmpty then .absent
  else if grants.contains act then .covered else .exceeded

inductive Answer where
  | outside | noEffect | precluded
  deriving DecidableEq, Repr

def classify (a : Authority) (f : Findings) : Answer :=
  match a, f with
  | .covered, _ => .outside
  | _, ⟨true, true, true⟩ => .precluded
  | _, _ => .noEffect

def decideCase (r : Record) (q : Query) : Answer :=
  classify (extent (r.grants q.principal q.agent) q.act) (r.findings q)

theorem locality {r s : Record} {q : Query}
    (grants : r.grants q.principal q.agent = s.grants q.principal q.agent)
    (facts : r.findings q = s.findings q) :
    decideCase r q = decideCase s q := by
  unfold decideCase
  rw [grants, facts]

/-- Supplying even the complete actual mandates and full query, as well
    as the old event projection, cannot replace the communication findings. -/
def history (r : Record) (q : Query) : List Delegation.Event :=
  let log := if (r.grants q.principal q.agent).isEmpty then []
             else [Delegation.Event.grant q.principal q.agent]
  log ++ [.exercise q.agent]

theorem grants_insufficient :
    ¬ ∃ f : (Nat → Nat → List Nat) → List Delegation.Event → Query → Answer,
      ∀ r q, f r.grants (history r q) q = decideCase r q := by
  rintro ⟨f, correct⟩
  let q : Query := ⟨1,2,3,4⟩
  let r : Record := ⟨fun _ _ => [5], fun _ => ⟨true,true,true⟩⟩
  let s := { r with findings := fun _ => ⟨false,true,true⟩ }
  have impossible : Answer.precluded = Answer.noEffect :=
    (correct r q).symm.trans (correct s q)
  contradiction

/-- The same principal, agent, act and grants, two counterparty-specific findings. -/
theorem different_recipients :
    let r : Record := ⟨fun _ _ => [5], fun q => ⟨q.counterparty == 3,true,true⟩⟩
    let u : Query := ⟨1,2,3,4⟩
    let v := {u with counterparty := 6}
    history r u = history r v ∧ decideCase r u = .precluded ∧
      decideCase r v = .noEffect := by decide +kernel

def asWorld (r : Record) (q : Query) : World :=
  let f := r.findings q
  let gs := r.grants q.principal q.agent
  let answers := [
    ("the principal granted the agent any authority", !gs.isEmpty),
    ("the mandate covers this act", gs.contains q.act),
    ("the principal caused this third party's belief", f.caused),
    ("this third party reasonably believed the agent could represent the principal",
      f.reasonableRepresentative),
    ("this third party reasonably believed the mandate covered this act", f.reasonableScope)]
  {judge := fun k => answers.lookup k}

def expected : Answer → List Effect
  | .outside => []
  | .noEffect => [⟨"the act", .countsAs,
      "without effect on relations between this principal and this third party under this article"⟩]
  | .precluded => [⟨"this principal", .countsAs,
      "barred from invoking lack of authority against this third party for this act"⟩]

def bits (k : Nat) : Findings := ⟨k.testBit 0,k.testBit 1,k.testBit 2⟩

def check : IO Unit := do
  let file ← IO.FS.readFile "trials/03/agency.law"
  let .ok d := Draft.load file | throw (IO.userError "bad agency draft")
  unless file == Draft.printLines d.lines ++ "\n" do throw (IO.userError "round trip")
  let mut changed := 0
  let mut totals := [0,0,0]
  for gs in [[], [5], [4,5]] do
    for i in [0:8] do
      for j in [0:8] do
        let r : Record := {
          grants := fun p a => if p == 1 && a == 2 then gs else [4]
          findings := fun q => if q.counterparty == 3 then bits i else bits j }
        let u : Query := ⟨1,2,3,4⟩
        let v := {u with counterparty := 6}
        if decideCase r u != decideCase r v then changed := changed + 1
        for (q,k) in [(u,i), (v,j)] do
          let answer := decideCase r q
          let reference := if gs.length == 2 then Answer.outside
                           else if k == 7 then .precluded else .noEffect
          let .ok rules := support d.book (asWorld r q)
            | throw (IO.userError "missing agency finding")
          unless answer == reference && rules.map Rule.effect == expected answer do
            throw (IO.userError s!"mismatch for grants {gs}, beliefs {i} / {j}")
          let idx := match answer with
            | .outside => 0 | .noEffect => 1 | .precluded => 2
          totals := totals.modify idx (· + 1)
        unless (gs.isEmpty || decideCase r {u with act := 5} == .outside) &&
          decideCase r {u with agent := 9} == .outside &&
          decideCase r {u with principal := 9} == .outside do
          throw (IO.userError "wrong scope")
  unless totals == [128,224,32] && changed == 28 do throw (IO.userError "wrong counts")
  IO.println s!"192 paired scenarios. Different answers for the two recipients in {changed}."
  IO.println s!"384 queries agreed. [Outside, no effect, precluded] = {totals}."

#print axioms grants_insufficient
#print axioms different_recipients
#print axioms locality
end Agency

def main : IO Unit := Agency.check
