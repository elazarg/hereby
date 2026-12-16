import Law.Across
open Law.Across Law.Rel

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def test (b : Bool) (msg : String) : IO Unit := unless b do throw (IO.userError msg)
def rejection (x : Except String α) (msg : String) : IO Unit := do
  let .error reason := x | throw (IO.userError ("unexpected success, expected " ++ msg))
  test (reason.contains msg) (reason ++ " instead of " ++ msg)
def runText (s : String) := (Law.Across.load s).bind Checked.run

#print axioms Law.Across.every_iff
#print axioms Law.Across.summary_suffices
#print axioms Law.Across.injective
#print axioms Law.Across.attached_injective
#print axioms Law.Balance.conserved
#print axioms Law.Balance.extensional

def market (dir : String) : IO Unit := do
  let s ← IO.FS.readFile s!"{dir}/m3.framework"
  let two ← IO.FS.readFile s!"{dir}/m2.framework"
  let t ← get (runText s)
  let [_,a,b] := s.splitOn "\n\nReading " | throw (IO.userError "two accounts expected")
  let head := (s.splitOn "\n\nReading ").headD ""
  let swapped ← get (runText (head ++ "\n\nReading " ++ b.trimAscii.toString ++ "\n\nReading " ++ a ++ "\n"))
  test (t.finalHits == swapped.finalHits && t.statement == swapped.statement &&
      t.reports.reverse == swapped.reports) "changed decision under permutation"
  let noPay := "Yes \"paid\" for \"stall\", \"1\""
  let notice := "Yes \"notice names\" for \"stall\", \"S\""
  let fee := "  require \"fee due\" for \"reservation\", \"fee\""
  let retained := "  deduct 1 once if \"retain\" for \"stall\", \"D\""
  let bad := [
    (head,"nonempty readings"),
    (s.replace "Reading \"2\"" "Reading \"1\"","distinct"),
    (s.replace noPay (noPay ++ "\nYes \"paid\" for \"stall\", \"0\""), "Found 2"),
    (s.replace ("\n" ++ noPay) "", "Found 0"),
    (s.replace "Yes \"pass\" for \"stall\"\n" "", "Reading \"2\" — no finding"),
    ((s.replace (notice ++ "\n") "").replace "Reading \"1\"" ("Reading \"1\"\n" ++ notice),"shared finding"),
    (s.replace fee "  require \"fee due\" for \"reservation\", \"payment\"", "expects role"),
    (s.replace fee "  require \"incurred\" for \"reservation\", \"ground\"", "unknown relation"),
    (s.replace "exclude \"transfer\"" "exclude \"pass\"", "unknown relation"),
    (s.replace "Keep \"covered\"" "Keep \"paid\"", "unknown result"),
    (s.replace "as \"transfer\"" "as \"incumbent\"", "distinct summary"),
    (s.replace "  \"payment\" is less than \"fee\"" "  \"payment\" is less than \"holder\"", "across domains"),
    (s.replace "contains \"0\", \"1\", \"2\"" "contains \"0\", \"1\", \"2\", \"01\"", "canonical decimal"),
    (s.replace "has value \"D\"" "has value \"Z\"", "outside grounds"),
    (s.replace retained (retained ++ "\n" ++ retained), "duplicate charge"),
    (s.replace retained "  deduct 1 once if \"retain\" for \"stall\", \"Z\"", "outside grounds"),
    (s.replace retained "  deduct 1 once if \"incurred\" for \"stall\", \"D\"", "unknown charge"),
    (two.replace "from 3" "from 2", "exceed")]
  for (src,reason) in bad do rejection (runText src) reason
  let _ ← get (runText (s.replace "\"retain\"" "\"retain once if merited\""))
  let d ← get (Law.Across.load s)
  rejection (carry d.source.post.links []) "incomplete"
  for r in t.reports do
    rejection (carry d.source.post.links ({r with results := none} :: t.reports)) "incomplete"
  let out ← get (runText two)
  let some fund := d.source.post.schedule | throw (IO.userError "schedule missing")
  let xs := out.finalHits.map Hit.conclusion
  let stmt ← get (Law.Balance.settle fund (xs ++ xs))
  test (some stmt == out.statement && stmt.returned == 0) "charged twice"
  let wrong ← get (runText (s.replace "Keep \"named and incurred\" in every" "Keep \"named and incurred\" in at least one"))
  test ((wrong.statement.map (·.returned)) == some 0 && (t.statement.map (·.returned)) == some 3)
    "some treated as every"
  IO.println s!"{bad.length} bad market drafts or inputs rejected. Order, quoted delimiters, gaps and duplicate witnesses checked."
  IO.println "Charging for a merely possible allegation changes the return on card 3 from 3 to 0."

def watches (dir : String) : IO Unit := do
  let rules ← IO.FS.readFile "trials/10/quay.rules"
  let window ← IO.FS.readFile "trials/10/quay.window"
  let roll ← IO.FS.readFile "trials/10/roll.txt"
  let post ← IO.FS.readFile "trials/11/roll.rules"
  for i in [1:10] do
    let f ← IO.FS.readFile s!"{dir}/{i}.fields"
    let d ← get (Law.Framework.pack rules f window)
    let src := d.source.text ++ "\n\n" ++ post
    let doc ← get (attach src)
    let t ← get (doc.run 9 9)
    let legacy ← get (Law.Framework.decision? (roll.dropSuffix "\n").toString)
    let some expected := legacy.answer (← get (d.run 9 9)) | throw (IO.userError "missing roll")
    test (t.finalHits.map Hit.conclusion == [⟨expected,["K"]⟩]) "wrong or extra decision"
    if i == 6 then
      rejection (doc.run 9 8) "incomplete"
      rejection (attach (src.replace "Keep \"stipend\"" "Keep \"defeater\"")) "downstream result"
      let edit ← get (attach (src.replace "  \"keeper\" has value \"K\"\n" ""))
      let wrong ← get (edit.run 9 9)
      test (wrong.finalHits.map Hit.conclusion == [⟨"Pay",["K"]⟩,⟨"Refuse",["V"]⟩]) "roster leak"
  IO.println "All 9 watch decisions agree, with no other claimant. Removing the K restriction also refuses V."
  IO.println "Insufficient coverage blocks the final rules. The event producer cannot be imported."

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "missing directory")
  market dir
  watches dir
