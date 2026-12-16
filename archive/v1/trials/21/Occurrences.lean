import Law.BookRun
import Law.Library.Occurrences

open Law.Book

/- Both messages were sent by the same person, only A was timely.
   Keep the occurrence until after joining the timeliness and classification.
   The last two clauses deliberately erase identity to demonstrate the bug. -/
private def messages := r#"Roles
  "message" from "occurrences"
  "sender" from "people"
  "kind" from "kinds"
  "purpose" from "purposes"
  "category" from "categories"

Findings
  import "Occurrences — classification by purpose" using "message" as "occurrence" using "sender" as "actor"
  fixed "on time" for "message"

In each reading
  "timely notice" for "sender", "purpose"
    under "same message" for some "message", "kind", "category"
      if "classified act" and "category" has value "notice" and "on time"
  "some timely act" for "sender", "kind"
    under "erase message" for some "message" if "act occurred" and "on time"
  "loose match" for "sender", "purpose"
    under "same sender and kind" for some "message", "kind", "category"
      if "classified act" and "category" has value "notice" and "some timely act"

Evidence
Domain "occurrences" contains "A", "B"
Domain "people" contains "Jo"
Domain "kinds" contains "email"
Domain "purposes" contains "appeal", "audit"
Domain "categories" contains "notice", "receipt"
Complete "act occurred"
Complete "occurrence counts as"
Complete "on time"
Yes "on time" for "A""#

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main : IO Unit := do
  let mut src := messages
  for id in ["A","B"] do
    src := src ++ "\n\nReading \"" ++ id ++ "\"\n" ++
      "Yes \"act occurred\" for \"A\", \"Jo\", \"email\"\n" ++
      "Yes \"act occurred\" for \"B\", \"Jo\", \"email\"\n" ++
      "Yes \"occurrence counts as\" for \"A\", \"notice\", \"audit\"\n" ++
      "Yes \"occurrence counts as\" for \"A\", \"receipt\", \"appeal\"\n" ++
      "Yes \"occurrence counts as\" for \"" ++ id ++ "\", \"notice\", \"appeal\""
  let d ← get (loadWith [Library.Occurrences.classification] src)
  let t ← get d.run
  let supported := fun name purpose => t.reports.map fun r =>
    (r.results.getD []).any (·.conclusion == ⟨name,["Jo",purpose]⟩)
  unless supported "timely notice" "appeal" == [true,false] &&
         supported "timely notice" "audit" == [true,true] &&
         supported "loose match" "appeal" == [true,true] do
    throw (IO.userError "occurrence, category or purpose mismatch")
  IO.println "Occurrence identity and purpose preserved. Erasing identity gave a false positive."
