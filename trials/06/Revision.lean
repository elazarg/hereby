import Law.Register
open Law.Window Law.Register Law.Rel

def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def input (s : String) := IO.FS.readFile ("trials/06/" ++ s)
def fails (x : Except String α) := match x with
  | .ok _ => false
  | .error _ => true

def statuses (rs : List Report) := rs.flatMap fun r => r.checks.map Finding.status
def result (r : Report) (out : String) :=
  (r.results.getD []).any (·.conclusion.name == out)

def runCase (name fields : String) (now through : Nat) : IO (List Report) := do
  let rules ← input (name ++ ".rules")
  let spec ← input (name ++ ".window")
  let c ← get (Law.Register.load rules spec)
  expect (c.spec.text ++ "\n" == spec) "round trip"
  get (Law.Register.run c (← get (Law.Fields.load fields)).file now through)

def us : IO Unit := do
  let f ← input "empty.fields"
  let g ← input "response.fields"
  let run := runCase "default"
  let effect := "conclusive as admitted"
  let later := "use against party prohibited"
  let early ← run f 29 29
  let gap ← run f 31 29
  let enough ← run f 31 30
  let timely ← run g 30 29
  let late ← run (g.replace "At 30 in \"responses\"" "At 31 in \"responses\"") 35 35
  expect (statuses early == [.waiting,.waiting] && early.all (·.results == some [])) "too soon"
  expect (statuses gap == [.gap,.gap] && gap.all (·.results.isNone)) "uncertified"
  for rs in [enough,late] do
    expect (statuses rs == [.applies,.applies] && rs.all (fun r => result r effect &&
      result r later) && (rs.map Report.evidence).eraseDups.length == 2) "default in A"
  expect (statuses timely == [.observed,.observed] && timely.all (·.results == some []))
    "no simultaneous positive and default"
  let both := g.replace "Field " ("Yes \"request\" for \"B\", \"delivery\", \"P\", \"D\", \"start\", \"end\"\nField ")
  let paired ← run both 30 30
  expect (paired.all fun r => r.checks.map Finding.status == [.observed,.applies] &&
    (r.results.getD []).any (·.conclusion == ⟨effect,["B","delivery"]⟩) &&
    !(r.results.getD []).any (·.conclusion == ⟨effect,["A","delivery"]⟩)) "same matter, other case"
  for word in ["withdrawal","amendment"] do
    let sat := f.replace "Field " ("Yes \"court permitted " ++ word ++ "\" for \"A\", \"delivery\"\nField ")
    let rs ← run sat 31 31
    expect (rs.all fun r => !result r effect && result r later) "original scope restriction"
  IO.println "US — pending, incomplete, default, late, observed despite a gap, two actions and two changes."

def uk : IO Unit := do
  let f ← input "qualification.fields"
  let run := runCase "qualification"
  let removes := "section 9 removes obligation"
  let duty := "obligation remains"
  let waiting ← run f 21 21
  let gap ← run f 111 90
  let after ← run f 132 111
  expect (waiting.all (fun r => result r removes && !result r duty)) "unpaid so far"
  expect (statuses gap == [.gap,.observed,.gap] && (gap.map (·.results.isSome)) ==
    [false,true,false]) "payment with missing dates"
  expect (statuses after == [.applies,.observed,.applies] && after.map (result · duty) ==
    [false,true,false]) "payment scope"
  let missing := f.replace "Yes \"otherwise obliged under section 1\" for \"Council\", \"file\"\n" ""
  let paid ← run missing 111 111
  expect (paid.all (fun r => !result r duty) && paid[1]?.bind Report.results == some [])
    "removed obstacle cannot create duty"
  let noneGiven := f.replace "Yes \"fees notice given\" for \"N\", \"file\", \"Council\", \"A\", \"last\"\n" ""
  let noNotice ← run noneGiven 111 0
  expect (noNotice.all fun r => r.checks.isEmpty && result r duty) "no trigger"
  for day in [19,20,110,111,112] do
    let g := f.replace "At 111 in \"payments\"" s!"At {day} in \"payments\""
    let rows ← run g 113 113
    expect (rows.map (result · removes) == [true,day < 20 || day > 111,true]) "payment endpoints"
  IO.println "UK — current qualification, no notice, incomplete register, boundaries and independent duty."

def edits : IO Unit := do
  let r ← input "default.rules"
  let f ← input "empty.fields"
  let w ← input "default.window"
  for bad in [w.replace "expiry" "closing",w.replace "reply" "typo",
    w.replace "cutoff" "service",w.replace "respondent" "requester"] do
    expect (fails (Law.Register.load r bad)) "bad document"
  let cycle := r.replace "  require \"written\"" ("  exclude \"admitted by default\" for \"action\", \"matter\", \"respondent\"\n  require \"written\"")
  expect (fails (Law.Register.load cycle w)) "cycle"
  let ghost := f.replace "Field " "Yes \"admitted by default\" for \"A\", \"delivery\", \"D\"\nField "
  expect (fails (study r ghost w 30 30) && fails (study r f w 30 31)) "forged or future"
  IO.println "Rejected invalid windows, circular dependence, asserted default and future coverage."

def brute : IO Unit := do
  let sets := (List.range 16).map fun n => (List.range 4).filter (fun i => n.testBit i)
  let mut count := 0
  for ts in sets do
    for lo in [0:4] do
      for hi in [lo:4] do
        for k in [0:4] do
          let compatible := sets.filter fun xs =>
            ts.all xs.contains && xs.all (fun x => x > k || ts.contains x)
          let witness := fun xs : List Nat => xs.any (fun x => lo ≤ x && x ≤ hi)
          let want := if compatible.all witness then Status.observed
            else if compatible.any witness then .gap else .applies
          expect (assess .atExpiry lo hi 3 k ts == want) "finite completion disagreement"
          count := count + 1
  IO.println s!"{count} interval cases matched exhaustive completion over four positions."

#print axioms Law.Window.absent_iff
#print axioms Law.Window.no_conflict
#print axioms Law.Window.waiting
#print axioms Law.Register.injective

def main : IO Unit := do
  brute
  us
  uk
  edits
