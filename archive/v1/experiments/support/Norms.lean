import Law.Support.Testimony

/-! Fictional registrar. A standing instruction requires sending a requested
    copy. A hold forbids sending it. Both policies keep the duty to log the
    request. No rule uses a normative result as a premise in this example. -/
namespace Registrar
open Law.Support.Testimony

inductive Act where
  | send | log
  deriving Repr, DecidableEq

inductive Source where
  | desk | board
  deriving Repr, DecidableEq

structure Duty where
  act : Act
  perform : Bool
  deriving Repr, DecidableEq

abbrev Trace := List (Entry Duty Source)

def rules : List (Clause Duty Source) := [
  ⟨.desk, [.finding "requested" true], .effect ⟨.send,true⟩⟩,
  ⟨.desk, [.finding "requested" true], .effect ⟨.log,true⟩⟩,
  ⟨.board, [.finding "hold" true], .effect ⟨.send,false⟩⟩]

def audit (request hold : Bool) : Trace :=
  let s : Law.Testimony.Statement :=
    ⟨"record","registrar",⟨1,1⟩,[("requested",request),("hold",hold)]⟩
  run rules ⟨none,[s]⟩

def equalRank : Source → Nat := fun _ => 0
def boardFirst : Source → Nat
  | .desk => 0
  | .board => 1

/-- All top-ranked answers survive, including ties. Only the same action
    for this registrar and request can compete. Keep the original trace. -/
def answers (rank : Source → Nat) (trace : Trace) (act : Act) : List Bool :=
  let candidates := trace.filterMap fun g =>
    match g.source, g.head with
    | .clause src, .effect d => if d.act == act then some (rank src,d.perform) else none
    | _, _ => none
  let top := candidates.filter fun c => candidates.all fun other => other.1 ≤ c.1
  (top.map Prod.snd).eraseDups

def test : IO Unit := do
  for requested in [false,true] do
    for held in [false,true] do
      let trace := audit requested held
      for t in [trace,trace.reverse] do
        let equal := answers equalRank t .send
        let priority := answers boardFirst t .send
        unless equal.contains true == requested && equal.contains false == held &&
            priority.contains true == (requested && !held) && priority.contains false == held &&
            [equalRank,boardFirst].all (fun rank =>
              answers rank t .log == (if requested then [true] else [])) do
          throw (IO.userError "priority changed a tie, unrelated duty or missing answer")
  let trace := audit true true
  for (src,b) in [(Source.desk,true),(.board,false)] do
    unless trace.any (fun g => g.source == .clause src && g.head == .effect ⟨.send,b⟩) do
      throw (IO.userError "missing ground")
  IO.println "Request under hold. Equal rank retains both duties about sending."
  IO.println "Board priority forbids sending. Both policies require logging. Audit preserves both sources."

end Registrar

def main : IO Unit := Registrar.test
