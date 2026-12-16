import Law.AuditReport
open Law.Book Law.Rel

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (why : String) : IO Unit :=
  unless ok do throw (IO.userError why)

private def check (d : Checked) (target : Atom) (expected : String) : IO Unit := do
  let mut actual := ""
  for (_,a) in ← get (d.query target) do
    match a with
    | .supported _ => actual := actual ++ "+"
    | .absent => actual := actual ++ "-"
    | .uncovered [some k] =>
      expect (k == ⟨"access settled",target.args⟩) "wrong coverage key"
      actual := actual ++ "?"
    | _ => throw (IO.userError "unexpected result")
  expect (actual == expected) s!"{target.text} expected {expected}, got {actual}"

def main : IO Unit := do
  let raw ← IO.FS.readFile "experiments/promises/jam.book"
  let d ← get (Surface.read raw)
  let args := ["Queen","Ada","jam","Tuesday"]
  check d ⟨"assurance",args ++ ["Wednesday"]⟩ "---+----"
  check d ⟨"promised",args ++ ["Wednesday"]⟩ "--------"
  check d ⟨"promised",args ++ ["Monday"]⟩ "-++-++++"
  check d (Action.mk .must "Queen" "deliver" (some "Ada") "jam" (some "Tuesday")).atom "-++-++++"
  check d ⟨"promise kept",args⟩ "-----+--"
  check d ⟨"available",args⟩ "--?-++-?"
  check d ⟨"unavailable",args⟩ "++?+--+?"
  check d ⟨"promised but unavailable",args⟩ "-+?---+?"
  check d ⟨"conflicting access",args⟩ "-------+"
  let trace ← get d.run
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (d.source == copy.source && (← get copy.run) == trace) "round trip"
  -- The statement, its force and actual performance each have to match.
  for wrong in ["\"Ada\", \"Queen\", \"jam\", \"Tuesday\"",
                "\"Queen\", \"Ada\", \"jam\", \"Wednesday\"",
                "\"Queen\", \"Ada\", \"bread\", \"Tuesday\""] do
    let bad := raw.replace "\"undertaking\" for \"Queen\", \"Ada\", \"jam\", \"Tuesday\""
      ("\"undertaking\" for " ++ wrong)
    check (← get (Surface.read bad)) ⟨"promised",args ++ ["Monday"]⟩ "--------"
  for wrong in ["\"Ada\" did \"deliver\" towards \"Queen\" concerning \"jam\" at \"Tuesday\"",
                "\"Queen\" did \"deliver\" towards \"Ada\" concerning \"jam\" at \"Wednesday\""] do
    let bad := raw.replace "\"Queen\" did \"deliver\" towards \"Ada\" concerning \"jam\" at \"Tuesday\"" wrong
    check (← get (Surface.read bad)) ⟨"promise kept",args⟩ "--------"
  IO.println "Promises · 8 readings, 9 questions, 5 mismatches and six round trips"
