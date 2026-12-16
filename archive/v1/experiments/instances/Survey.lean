import Law.AuditReport
import Law.Explanation
open Law.Book

def main (paths : List String) : IO Unit := do
  let mut readings := 0
  let mut successes := 0
  let mut total := 0
  let mut hits := 0
  for path in paths do
    let src ← IO.FS.readFile path
    match Surface.read src >>= Explanation.initial with
    | .error e => throw (IO.userError (path ++ " — " ++ e))
    | .ok rows =>
      readings := readings + rows.length
      for row in rows do
        hits := hits + row.hits.length
        total := total + row.attempts.length
        successes := successes + row.attempts.countP Explanation.Attempt.passed
  IO.println s!"{paths.length} books · {readings} readings · {total} assignments · {successes} matches · {hits - successes} computed outputs"
