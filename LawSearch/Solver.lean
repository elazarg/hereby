import Law.Failure
import Std.Sat.CNF.Dimacs
import Std.Tactic.BVDecide.LRAT.Checker
import Std.Tactic.BVDecide.LRAT.Parser

/-! A solver proposes evidence. Every solver goes through the same checks
    on the original clauses, before projecting a model to Law parameters. -/

open Std.Sat Std.Tactic.BVDecide

namespace Law.Search

inductive Evidence where
  | model (on : Std.HashSet Nat)
  | proof (steps : Array LRAT.IntAction)

structure Solver where
  name : String
  proposeChecked : CNF Nat → Execution Evidence

namespace Solver

def propose (s : Solver) (cnf : CNF Nat) : IO Evidence :=
  Execution.text (s.proposeChecked cnf)

/-- Only a checked refutation can return none. An omitted model variable
    defaults to false and that completed assignment must pass evaluation. -/
def solveChecked (s : Solver) (cnf : CNF Nat) : Execution (Option (Std.HashSet Nat)) := do
  match ← s.proposeChecked cnf with
  | .model on =>
    unless cnf.eval on.contains do
      throw (Failure.rejected .search s!"{s.name} returned an invalid SAT assignment")
    return some on
  | .proof steps =>
    unless LRAT.check steps cnf do
      throw (Failure.rejected .search s!"{s.name} returned an invalid LRAT certificate")
    return none

def solve (s : Solver) (cnf : CNF Nat) : IO (Option (Std.HashSet Nat)) :=
  Execution.text (s.solveChecked cnf)

/-- The DIMACS variable numbered i + 1 denotes Lean variable i. Keep
    explicit negative literals until contradictions have been excluded. -/
private def decode (text : String) (limit : Nat) : Evaluation Evidence := do
  let mut on : Std.HashSet Nat := ∅
  let mut off : Std.HashSet Nat := ∅
  let mut ended := false
  for line in text.splitOn "\n" do
    let "v" :: tokens := (line.splitToList Char.isWhitespace).filter (!·.isEmpty) | continue
    if tokens.isEmpty then throw (Failure.rejected .search "empty SAT witness line")
    for token in tokens do
      if ended then throw (Failure.rejected .search "excess SAT witness data")
      if token == "0" then
        ended := true
        continue
      let some i := token.toInt? | throw (Failure.rejected .search "bad SAT literal")
      if i == 0 || i.natAbs > limit then throw (Failure.rejected .search "SAT literal out of range")
      let k := i.natAbs - 1
      if i > 0 then on := on.insert k else off := off.insert k
      if on.contains k && off.contains k then throw (Failure.rejected .search "contradictory SAT literals")
  unless ended do throw (Failure.incomplete .search "missing SAT witness terminator")
  return .model on

private def timeoutSeconds : Nat := 10

private def run (executable : String) (flags : Array String) (cnf : CNF Nat) : Execution Evidence := do
  -- Failure to run the process or retrieve its response leaves the search incomplete.
  letI : MonadLift IO Execution := ⟨fun x => x.toEIO (fun e => Failure.incomplete .search e.toString)⟩
  IO.FS.withTempDir fun dir => do
    let input := dir / "q.cnf"
    let proof := dir / "q.lrat"
    IO.FS.writeFile input cnf.dimacs
    let result ← IO.Process.output {
      cmd := "timeout"
      args := #["-k","1s","--",s!"{timeoutSeconds}s",executable] ++ flags ++ #[input.toString,proof.toString]}
    match result.exitCode with
    | 10 =>
      -- Std's DIMACS header declares at least one variable even on empty input.
      ofExcept (decode result.stdout (max 1 cnf.numLiterals))
    | 20 =>
      unless ← proof.pathExists do throw (Failure.incomplete .search "missing LRAT certificate")
      let bytes ← IO.FS.readBinFile proof
      if bytes.isEmpty then throw (Failure.incomplete .search "missing LRAT certificate")
      let parsed := LRAT.parseLRATProof bytes
      let steps ← ofExcept (parsed.mapError fun e => Failure.rejected .search s!"malformed LRAT certificate ({e})")
      return .proof steps
    -- 137 alone can also mean an external kill, with no elapsed-time evidence.
    | 124 => throw (⟨.search,.timeout timeoutSeconds,[]⟩ : Failure)
    | code => throw (Failure.incomplete .search s!"inconclusive solver exit {code} {result.stderr}")

def cadical (executable : String) : Solver :=
  ⟨"cadical",run executable #["-q","--lrat"]⟩

/-- An executable or wrapper receiving input.cnf and proof.lrat as its
    only arguments. A SAT run must write its 'v' lines to stdout. -/
def external (executable : String) : Solver :=
  ⟨"external",run executable #[]⟩

end Solver
end Law.Search
