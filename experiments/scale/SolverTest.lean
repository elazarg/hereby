import LawSearch.Challenges

open Std.Sat

namespace Law.Search.Solver

private def reject (s : Solver) (cnf : CNF Nat) (reason : String) : IO Unit := do
  try
    discard <| s.solve cnf
  catch e =>
    if e.toString.contains reason then return
    throw e
  throw (IO.userError s!"expected solver error {reason}")

private def failure (work : Execution α) : IO Failure := do
  let .error e ← work.toBaseIO | throw (IO.userError "expected an incomplete or rejected check")
  return e

/-- Exercise the same typed entry point as verification. A diagnostic
    mentioning a timeout or a contradictory domain cannot change the tag. -/
private def verifyFailures (fake : String → IO Solver) : IO Unit := do
  let prepare := fun (assumptions body : String) => do
    let b ← (Text.read ("input filed() open\n" ++ assumptions)).bind Book.elaborate
    b.prepareContract (← Text.readContract
      ("define rule()\n  under \"no admissible world\" if " ++ body))
  let ordinary ← IO.ofExcept (prepare "" "filed()")
  for (script,reason) in [
      ("exit 124", "timeout"),
      ("exit 137", "incomplete"),
      ("exit 10", "incomplete"),
      ("exit 20", "incomplete"),
      (": > \"$2\"\nexit 20", "incomplete"),
      ("echo 'solver timed out' >&2\nexit 7", "incomplete"),
      ("echo 'v 1 -1 0'\nexit 10", "rejected"),
      ("echo bogus > \"$2\"\nexit 20", "rejected"),
      ("echo '3 0 1 2 0' > \"$2\"\nexit 20", "rejected")] do
    let e ← failure ((Scale.sat (← fake script)).verifyChecked ordinary)
    unless e.stage == .search && e.reason.name == reason && e.context.contains "rule()" do
      throw (IO.userError s!"wrong backend failure {repr e}")
    if reason == "timeout" && e.reason != .timeout 10 then throw (IO.userError "lost timeout duration")
  let modal ← IO.ofExcept (prepare "" "across some record (filed())")
  for c in [ordinary,modal] do
    let e ← failure ((Scale.diagramWithBudget 0).verifyChecked c)
    unless e.stage == .diagram && e.reason == .limit "nodes" 1 0 do
      throw (IO.userError s!"wrong diagram budget {repr e}")
  let (k,store) ← IO.ofExcept ((Diagram.branch 0 0 1).run {})
  let .error limit := (Diagram.choose k k 0).runChecked {store with budget := 0}
    | throw (IO.userError "missed diagram operation budget")
  unless limit == Failure.limit .diagram "operations" 1 0 do
    throw (IO.userError s!"wrong operation budget {repr limit}")
  let impossible ← IO.ofExcept (prepare "assume filed()\nassume not filed()" "filed()")
  let silent ← fake "exit 20"
  for engine in [Scale.diagram,Scale.sat silent] do
    let contradiction ← failure (engine.verifyChecked impossible)
    unless contradiction.stage == .admission && contradiction.reason == .inconsistent do
      throw (IO.userError s!"wrong contradiction {repr contradiction}")
  -- A wider assumption needs solver evidence before the book is admitted.
  let names := (List.range (Decision.maxParameters + 1)).map toString
  let source := "type Member = " ++ String.intercalate ", " names ++
    "\ninput signed(Member) open\nassume count x:Member (signed(x)) = 1"
  let wide ← IO.ofExcept ((Text.read source).bind Book.elaborate)
  let signature ← IO.ofExcept (Text.readContract "input signed(Member) open")
  let request ← IO.ofExcept (wide.prepareContract signature)
  let admission ← failure ((Scale.sat silent).verifyChecked request)
  unless admission.stage == .search && admission.reason.name == "incomplete" &&
      admission.context.contains "assumptions" do
    throw (IO.userError s!"lost admission failure {repr admission}")
  let dropped := {Scale.diagram with
    linkChecked := fun r => do return {(← Scale.diagram.linkChecked r) with outputs := []}}
  let coverage ← failure (dropped.verifyChecked ordinary)
  unless coverage.stage == .contract && coverage.reason.name == "rejected" do
    throw (IO.userError s!"lost missing-property failure {repr coverage}")
  -- The claimed counterexample sets the premise true. The linked model
  -- must reject it, while the genuine counterexample remains an answer.
  let bad := {Scale.diagram with
    refuteChecked := fun m => pure fun a =>
      pure (some ((m.parameters [.cell a]).map fun p => (p,true)))}
  let replay ← failure (bad.verifyChecked ordinary)
  unless replay.stage == .replay && replay.reason.name == "rejected" do
    throw (IO.userError s!"wrong replay failure {repr replay}")
  let real ← Execution.text (Scale.diagram.verifyChecked ordinary)
  unless real.failures.length == 1 do throw (IO.userError "lost counterexample")

/-- Exercise the executable protocol as well as the in-memory checker.
    The script must receive exactly the two filenames, even with spaces in
    its own path. No user-supplied text is used to construct the script. -/
def test : IO Unit := IO.FS.withTempDir fun dir => do
  let path := dir / "test solver"
  let fake := fun (body : String) => do
    IO.FS.writeFile path ("#!/bin/sh\nset -eu\n[ \"$#\" = 2 ]\n[ -s \"$1\" ]\n" ++ body ++ "\n")
    IO.setAccessRights path {user := {read := true,write := true,execution := true}}
    return external path.toString
  verifyFailures fake
  let unit : CNF Nat := CNF.empty.add (.ofLiterals [(0,true)])
  let sat := unit.add (.ofLiterals [(1,false)])
  let unsat := unit.add (.ofLiterals [(0,false)])
  let assign := fun (text : String) => fake ("printf '" ++ text ++ "\\n'\nexit 10")
  let some on ← (← assign "s SATISFIABLE\\nv 1\\nv\\t-2 0\\r").solve sat
    | throw (IO.userError "expected a model")
  unless on.size == 1 && on.contains 0 do throw (IO.userError "bad variable mapping")
  for (answer,error) in [("v 1 -1 0","contradictory"),("v -1\\nv 1 0","contradictory"),
      ("v -1 -2 0","invalid SAT"),("v 1 bad 0","bad SAT"),("v 1 -3 0","out of range"),
      ("v 1 -0","out of range"),("v 1","terminator"),("v 1 0\\nv -2 0","excess")] do
    reject (← assign answer) sat error
  -- The same proof derives a contradiction from x and ¬x, but fails
  -- against x and ¬y. Replaying must check the original clauses.
  let refute ← fake "echo '3 0 1 2 0' > \"$2\"\nexit 20"
  if (← refute.solve unsat).isSome then throw (IO.userError "expected a refutation")
  reject refute sat "invalid LRAT"
  reject (← fake "exit 20") unsat "missing LRAT"
  reject (← fake "echo bogus > \"$2\"\nexit 20") unsat "malformed LRAT"
  reject (← fake "echo 'v 1 0'\nexit 0") sat "inconclusive"
  reject (← fake "exit 124") sat "timed out"
  reject ⟨"empty proof",fun _ => pure (.proof #[])⟩ unsat "invalid LRAT"
  reject ⟨"empty model",fun _ => pure (.model ∅)⟩ sat "invalid SAT"

end Law.Search.Solver
