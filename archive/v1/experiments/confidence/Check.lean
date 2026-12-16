import Law.Hebrew
import Law.Quantification
import Law.Weights

open Law.Book Law.Rel Law.Draft Law.Weights

private def get (e : Except String α) : IO α := do
  match e with
  | .ok v => return v
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def rejects (e : Except String α) (reason : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("expected rejection for " ++ reason))
  expect (msg.contains reason) msg

private def share (n d : Nat) : String :=
  let g := Nat.gcd n d
  if d / g == 1 then toString (n / g) else s!"{n / g}/{d / g}"

private def Law.Book.Tally.share (t : Tally) : String :=
  if t.lower == t.upper then _root_.share t.lower t.total
  else _root_.share t.lower t.total ++ "–" ++ _root_.share t.upper t.total

private def Law.Book.Verdict.word : Verdict → String
  | .yes => "Yes" | .no => "No" | .unresolved => "Open" | .pending => "Pending"

/-- The rules run once per reading. Weights and observations select and
    count readings afterwards and never reach the evaluator. -/
structure Study where
  doc : Checked
  rows : Family Nat
  hits : Array (List Hit)

private def Study.load (src : String) (weights : List Nat) : IO Study := do
  let doc ← get (Surface.read src)
  let reports := (← get doc.run).reports
  expect (reports.length == weights.length) "one weight per reading"
  let hits ← reports.mapM fun r => match r.results with
    | some hits => pure hits
    | none => throw (IO.userError "pending reading")
  return ⟨doc,(weights.zipIdx.filter (·.1 != 0)),hits.toArray⟩

private def Study.votes (s : Study) (rows : Family Nat) (target : Atom) : IO (Family Verdict) := do
  let answers := ((← get (s.doc.query target)).map (·.2.verdict)).toArray
  return rows.map fun (w,i) => (w,answers.getD i .pending)

private def Study.tally (s : Study) (seen : List (Nat → Bool)) (target : Atom) : IO Tally := do
  let votes ← s.votes (seen.foldl given s.rows) target
  expect (total votes > 0) "no reading with positive weight"
  expect (!votes.any (·.2 == .pending)) "pending reading"
  return Law.Weights.tally votes

private def Study.decide (s : Study) (h : Threshold) (seen : List (Nat → Bool)) (target : Atom) :
    IO Verdict := do
  get (h.evaluate (← s.votes (seen.foldl given s.rows) target))

private def tide : Variable :=
  { name := "depth", source := "Tide table, deep one day in three", table := [([],[("3",1),("2",2)])] }

/-- A scout who reports the true state `right` times in `outOf`. -/
private def scout (name : String) (right outOf : Nat) (apart : List (String × String) := []) : Variable :=
  { name, source := s!"{name}'s record, {right} of {outOf} notes confirmed", parents := ["depth"], apart,
    table := [(["3"],[("affirms",right),("denies",outOf - right)]),
              (["2"],[("affirms",outOf - right),("denies",right)])] }

private def echo : Variable :=
  { name := "Mo", source := "Mo copies Ira's note", parents := ["Ira"],
    apart := [("depth","Mo copies without looking at the gate")],
    table := [(["affirms"],[("affirms",5)]),(["denies"],[("denies",5)])] }

private def notes := [("Ira","N1"),("Mo","N2")]

private def passageFacts (gate : String) (w : World) : List String :=
  ((w.lookup "depth").toList.map fun d => "Yes " ++ (Atom.mk "depth observed" [gate,d]).text) ++
  notes.flatMap fun (who,id) => (w.lookup who).toList.flatMap fun sign =>
    ["Yes " ++ (Atom.mk "filed" [id,who,gate]).text,"Yes " ++ (Atom.mk sign [id]).text]

private def passage (header : String) (model : List Variable) (gate := "East") :
    IO (Study × Family World) := do
  let ws ← get (worlds model)
  let readings := ws.zipIdx.map fun ((_,w),i) =>
    String.intercalate "\n" (("Reading " ++ quote (toString (i + 1))) :: passageFacts gate w)
  let s ← Study.load (String.intercalate "\n\n" (header :: readings)) (ws.map Prod.fst)
  return (s,ws)

/-- An observation is a ground the book itself found. A note outside the
    book's admission rule cannot be observed this way. -/
private def Study.said (s : Study) (id sign : String) (gate := "East") (i : Nat) : Bool :=
  s.hits[i]!.any fun h =>
    h.conclusion == ⟨if sign == "affirms" then "affirmation" else "denial",[gate]⟩ &&
      h.binding.lookup "note" == some id

private def east (name : String) : Atom := ⟨name,["East"]⟩

/-- Prior odds times one likelihood ratio per independent note. -/
private def bayes (prior : Rat) (ratios : List Rat) : Rat :=
  let odds := ratios.foldl (· * ·) (prior / (1 - prior))
  odds / (1 + odds)

private def Law.Book.Tally.exact (t : Tally) : Rat := (t.lower : Rat) / (t.total : Rat)

private def updating : IO Unit := do
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let header := (src.splitOn "\n\nReading ").headD ""
  let (one,ws) ← passage header [tide,scout "Ira" 4 5]
  for ((_,w),i) in ws.zipIdx do
    let deep := one.hits[i]!.any (·.conclusion == east "deep enough")
    expect (deep == (w.lookup "depth" == some "3")) "the book derives the hidden depth"
  let ira := one.said "N1" "affirms"
  let prior ← one.tally [] (east "deep enough")
  let first ← one.tally [ira] (east "deep enough")
  expect (prior == ⟨15,5,5⟩ && first == ⟨6,4,4⟩) "one note"
  expect (first.exact == bayes (1/3) [4]) "one note against Bayes' rule"
  -- A policy that leaves a conflict unsettled gives a range.
  let available ← one.tally [ira] (east "available")
  let unavailable ← one.tally [ira] (east "unavailable")
  let conflict ← one.tally [ira] (east "passage.conflicting evidence")
  let ranked ← one.tally [ira] (east "priority.accepted")
  expect (available == ⟨6,4,6⟩ && unavailable == ⟨6,0,2⟩ && conflict == ⟨6,2,2⟩ && ranked == first)
    "coverage bounds"
  let most : Threshold := ⟨.atLeast,3,4⟩
  let half : Threshold := ⟨.above,1,2⟩
  expect ((← one.decide most [ira] (east "available")) == .unresolved) "bounds straddle the share"
  expect ((← one.decide half [ira] (east "available")) == .yes) "lower bound suffices"
  expect ((← one.decide most [ira] (east "priority.accepted")) == .no) "one note falls short"
  -- A second note counts only as far as it is independent of the first.
  let (two,_) ← passage header [tide,scout "Ira" 4 5,scout "Mo" 4 5 [("Ira","Separate watches")]]
  let (copy,_) ← passage header [tide,scout "Ira" 4 5,echo]
  let both := fun (s : Study) => [s.said "N1" "affirms",s.said "N2" "affirms"]
  let agree ← two.tally (both two) (east "deep enough")
  let repeated ← copy.tally (both copy) (east "deep enough")
  let opposed ← two.tally [two.said "N1" "affirms",two.said "N2" "denies"] (east "deep enough")
  let unseen ← two.tally [two.said "N1" "affirms"] (east "deep enough")
  expect (agree == ⟨18,16,16⟩ && repeated == ⟨30,20,20⟩ && opposed == ⟨12,4,4⟩) "two notes"
  expect (agree.exact == bayes (1/3) [4,4] && opposed.exact == bayes (1/3) [4,1/4])
    "two notes against Bayes' rule"
  expect (unseen.exact == first.exact && repeated.exact == first.exact)
    "an unseen or repeated note adds nothing"
  for s in [two,copy] do
    -- Mo alone is equally reliable in both tables and the prior is untouched.
    for (depth,right) in [("deep enough",4),("too shallow",1)] do
      let truth := fun i => s.hits[i]!.any (·.conclusion == east depth)
      let mo := given (given s.rows truth) (s.said "N2" "affirms")
      expect (5 * total mo == right * total (given s.rows truth)) "Mo's own record"
    expect ((← s.tally [] (east "deep enough")).exact == prior.exact) "a new variable moved the prior"
  let cases := [(one,[]),(one,[ira]),(two,both two),(copy,both copy),
    (two,[two.said "N1" "affirms",two.said "N2" "denies"])]
  let decisions ← cases.mapM fun (s,seen) => s.decide most seen (east "priority.accepted")
  expect (decisions == [.no,.no,.yes,.no,.no]) "corroboration"
  IO.println (s!"Passage · prior {prior.share} · one note {first.share} · two independent notes {agree.share}" ++
    s!" · a repeated note {repeated.share} · opposed notes {opposed.share}")
  IO.println (s!"Coverage · available {available.share} · unavailable {unavailable.share}" ++
    s!" · conflict {conflict.share} · at least 3/4 stays open, more than half is settled")
  -- One evaluation of the four readings serves every table of weights.
  let (base,listed) ← passage header [tide,scout "Ira" 5 10]
  let mut reached := []
  for right in [5,6,7,8,9,10] do
    let table ← get (worlds [tide,scout "Ira" right 10])
    let rows := listed.zipIdx.filterMap fun ((_,w),i) =>
      (table.find? (·.2 == w)).map fun (n,_) => (n,i)
    let s := { base with rows }
    reached := reached ++ [← s.decide most [s.said "N1" "affirms"] (east "priority.accepted")]
  expect (reached == [.no,.no,.no,.no,.yes,.yes]) "least sufficient record"
  IO.println "Reliability · one note reaches 3/4 only from a record of 9 in 10"

private def release : IO Unit := do
  let src ← IO.FS.readFile "experiments/confidence/release.book"
  let name := fun (w : World) => match w.lookup "released",w.lookup "knew" with
    | some "yes",some "yes" => "Both" | some "yes",_ => "Release only"
    | _,some "yes" => "Knowledge only" | _,_ => "Neither"
  let act : Variable :=
    { name := "released", source := "Ledger entry, three chances in five",
      table := [([],[("yes",3),("no",2)])] }
  let mind := fun (source : String) (parents : List String) (apart : List (String × String)) table =>
    ({ name := "knew", source, parents, apart, table } : Variable)
  let tables := [
    ("independent",mind "Clerk's assessment" [] [("released","The clerk never saw the ledger")]
      [([],[("yes",3),("no",2)])]),
    ("together",mind "Only a keeper who knew would release" ["released"] []
      [(["yes"],[("yes",5)]),(["no"],[("no",5)])]),
    ("apart",mind "A keeper who knew would mostly refuse" ["released"] []
      [(["yes"],[("yes",1),("no",2)]),(["no"],[("yes",3)])])]
  let listed := (← get (Surface.read src)).source.readings.map (·.name)
  let half : Threshold := ⟨.above,1,2⟩
  let bo := fun name => Atom.mk name ["Bo"]
  let mut claims := []
  let mut whole := []
  for (_,knew) in tables do
    let ws ← get (worlds [act,knew])
    let s ← Study.load src (listed.map fun n => ((ws.filter (name ·.2 == n)).map Prod.fst).sum)
    for element in ["release shown","knowledge shown"] do
      let t ← s.tally [] (bo element)
      expect (5 * t.lower == 3 * t.total && t.lower == t.upper) "each element at three in five"
      expect ((← s.decide half [] (bo element)) == .yes) "each element more likely than not"
    claims := claims ++ [(← s.tally [] (bo "liable")).share]
    whole := whole ++ [← s.decide half [] (bo "liable")]
  expect (claims == ["9/25","3/5","1/5"] && whole == [.no,.yes,.no]) "joint weight decides the claim"
  IO.println ("Release · each element 3/5 under all three tables · the claim " ++
    String.intercalate ", " claims ++ " · more likely than not " ++
    String.intercalate ", " (whole.map (·.word)))

private def counts : IO Unit := do
  let mut asked := 0
  for (file,subject,names) in [
      ("experiments/reports/passage.book","East",["available","unavailable","measured","deep enough",
        "priority.accepted","priority.rejected","passage.conflicting evidence"]),
      ("experiments/confidence/release.book","Bo",["release shown","knowledge shown","liable"])] do
    let d ← get (Surface.read (← IO.FS.readFile file))
    for name in names do
      let target := Atom.mk name [subject]
      let reply ← get (d.ask ⟨some .majority,.ground target⟩)
      let some (_,counted) := reply.across | throw (IO.userError "expected a count")
      let unit := (← get (d.query target)).map fun (_,a) => (1,a.verdict)
      expect ((← get ((Threshold.mk .above 1 2).evaluate unit)) ==
        (Quantifier.ofScope .majority).evaluate counted) name
      asked := asked + 1
  IO.println s!"Counts · unit weights give the listed majority on {asked} questions"

private def refusals : IO Unit := do
  let skewed := [(["3"],[("affirms",4),("denies",1)]),(["2"],[("affirms",1),("denies",2)])]
  let uneven := { scout "Ira" 4 5 with table := skewed }
  rejects (worlds [tide,uneven]) "one positive total"
  rejects (worlds [scout "Ira" 4 5,tide]) "not declared earlier"
  let short := { scout "Ira" 4 5 with table := [(["3"],[("affirms",4),("denies",1)])] }
  rejects (worlds [tide,short]) "each combination of parent values"
  rejects (worlds [{ tide with source := "" }]) "needs a source"
  rejects (worlds [tide,tide]) "declared twice"
  -- A second scout with no word on the first would be multiplied in as unrelated.
  rejects (worlds [tide,scout "Ira" 4 5,scout "Mo" 4 5]) "say whether it depends on Ira"
  rejects (worlds [tide,scout "Ira" 4 5,scout "Mo" 4 5 [("Ira","")]]) "being unrelated to Ira needs a source"
  rejects (worlds [tide,scout "Ira" 4 5 [("depth","A hunch")]]) "both a parent and unrelated"
  rejects (worlds [tide,scout "Ira" 4 5 [("Mo","A hunch")]]) "not declared earlier"
  let half : Threshold := ⟨.above,1,2⟩
  rejects (half.evaluate []) "no reading with positive weight"
  rejects ((Threshold.mk .above 1 0).evaluate [(1,.yes)]) "positive denominator"
  expect ((← get (half.evaluate [(3,.yes),(1,.pending)])) == .pending) "a pending reading blocks the family"
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let (s,_) ← passage ((src.splitOn "\n\nReading ").headD "") [tide,scout "Ira" 4 5]
  let header := (src.splitOn "\n\nReading ").headD ""
  let deep := Atom.mk "deep enough" ["West"]
  -- Mo is posted at West and Ira is not. Only Mo's note can be observed there.
  let (mo,_) ← passage header [tide,scout "Mo" 4 5] "West"
  let (ira,_) ← passage header [tide,scout "Ira" 4 5] "West"
  expect ((← mo.tally [mo.said "N2" "affirms" "West"] deep) == ⟨6,4,4⟩) "admitted scout"
  for attempt in [s.decide half [s.said "N1" "affirms",s.said "N1" "denies"] (east "deep enough"),
                  ira.decide half [ira.said "N1" "affirms" "West"] deep] do
    let .error e ← attempt.toBaseIO | throw (IO.userError "accepted an observation with no weight")
    expect (toString e == "no reading with positive weight") (toString e)
  IO.println ("Refused · uneven table, late parent, missing row, unsourced weight, unstated independence," ++
    " empty observation, note from an unadmitted scout, zero denominator")

def main : IO Unit := do
  updating
  release
  counts
  refusals
