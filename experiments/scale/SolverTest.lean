import LawSearch.Solver

open Std.Sat

namespace Law.Search.Solver

private def reject (s : Solver) (cnf : CNF Nat) (reason : String) : IO Unit := do
  try
    discard <| s.solve cnf
  catch e =>
    if e.toString.contains reason then return
    throw e
  throw (IO.userError s!"expected solver error {reason}")

/-- Exercise the executable protocol as well as the in-memory checker.
    The script must receive exactly the two filenames, even with spaces in
    its own path. No user-supplied text is used to construct the script. -/
def test : IO Unit := IO.FS.withTempDir fun dir => do
  let path := dir / "test solver"
  let fake := fun (body : String) => do
    IO.FS.writeFile path ("#!/bin/sh\nset -eu\n[ \"$#\" = 2 ]\n[ -s \"$1\" ]\n" ++ body ++ "\n")
    IO.setAccessRights path {user := {read := true,write := true,execution := true}}
    return external path.toString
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
