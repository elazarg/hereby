import Law.Hebrew
import Law.Quantification
import Law.Weights.Judgments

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

private def Law.Weights.Limit.text (l : Limit) : String :=
  if l.den == 1 then toString l.num else s!"{l.num}/{l.den}"

private def span (r : Limit × Limit) : String :=
  if r.1.text == r.2.text then r.1.text else r.1.text ++ " to " ++ r.2.text

/-- An event is the set of readings in which the book supports a result.
    The judgments below never mention a reading directly. -/
private def events (d : Checked) : IO (Atom → Event) := do
  let hits ← (← get d.run).reports.mapM fun r => match r.results with
    | some hits => pure hits
    | none => throw (IO.userError "pending reading")
  let table := hits.toArray
  return fun a i => (table.getD i []).any (·.conclusion == a)

private def everywhere : Event := fun _ => true

private def kind (n : Nat) (js : List Judgment) (h : Threshold) (event within : Event) : IO Kind := do
  get (← get (h.problem n js event within)).kind

private def reasons (n : Nat) (js : List Judgment) (h : Threshold) (event within : Event) :
    IO (List String) := do
  get ((← get (h.problem n js event within)).reasons js)

private def half : Threshold := ⟨.above,1,2⟩

/-- Every condition the judgments speak of can carry weight. -/
private def outright (n : Nat) (lists : List (List Judgment)) : IO Unit := do
  for js in lists do
    let found ← get (standing n js)
    expect (found.layers.length == 1 && found.clash.isEmpty) "a list with a dead condition"

private def release : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "experiments/confidence/release.book"))
  let n := d.source.readings.length
  let result ← events d
  let released := result ⟨"release shown",["Bo"]⟩
  let knew := result ⟨"knowledge shown",["Bo"]⟩
  let liable := result ⟨"liable",["Bo"]⟩
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  -- Two shares and nothing about how they go together.
  let ledger ← share "release three in five" "Ledger entry" released everywhere .equal 3 5
  let clerk ← share "knowledge three in five" "Clerk's assessment" knew everywhere .equal 3 5
  let loose ← get (range n [ledger,clerk] liable everywhere)
  expect (span loose == "1/5 to 3/5") "bounds from two shares"
  -- In lowest terms these are the apart and together tables of the first check.
  expect (loose.1.attained == [1,2,2,0] && loose.2.attained == [3,0,0,2]) "extreme tables"
  expect ((← kind n [ledger,clerk] half liable everywhere) == .open) "two shares leave it open"
  -- High enough shares settle the claim with no judgment about dependence.
  let sure ← share "release nine in ten" "Ledger entry" released everywhere .atLeast 9 10
  let known ← share "knowledge nine in ten" "Clerk's assessment" knew everywhere .atLeast 9 10
  let tight ← get (range n [sure,known] liable everywhere)
  expect (span tight == "4/5 to 1") "bounds from high shares"
  expect ((← kind n [sure,known] half liable everywhere) == .always) "high shares settle it"
  expect ((← reasons n [sure,known] half liable everywhere) ==
    ["release nine in ten","knowledge nine in ten"]) "both judgments are needed"
  -- One conditional judgment does the work the missing table would have done.
  let linked ← share "knowledge given release nine in ten" "Clerk, on a keeper who released"
    knew released .atLeast 9 10
  let joined ← get (range n [ledger,clerk,linked] liable everywhere)
  expect (span joined == "27/50 to 3/5") "bounds with a conditional"
  expect ((← kind n [ledger,clerk,linked] half liable everywhere) == .always) "a conditional settles it"
  expect ((← reasons n [ledger,clerk,linked] half liable everywhere) ==
    ["release three in five","knowledge given release nine in ten"]) "the separate assessment is spare"
  IO.println (s!"Bounds · two shares of 3/5 leave the claim at {span loose} and open" ++
    s!" · at least 9/10 each gives {span tight} and settles it" ++
    s!" · 3/5 each with knowledge given release at least 9/10 gives {span joined}")
  -- Which further judgment would decide? Compare the two sides of the line.
  let passing ← share "claim at least half" "Supposed" liable everywhere .atLeast 1 2
  let failing ← share "claim at most half" "Supposed" liable everywhere .atMost 1 2
  let above ← get (range n [ledger,clerk,passing] knew released)
  let below ← get (range n [ledger,clerk,failing] knew released)
  expect (above.1.text == "5/6" && below.2.text == "5/6") "one deciding share"
  let doubtful ← share "knowledge given release at most four in five" "Clerk, on a keeper who released"
    knew released .atMost 4 5
  expect ((← kind n [ledger,clerk,doubtful] half liable everywhere) == .never) "below the deciding share"
  expect (span (← get (range n [ledger,clerk,doubtful] liable everywhere)) == "1/5 to 12/25") "bounds with doubt"
  IO.println "Next question · the claim turns on whether knowledge given release exceeds 5/6"
  -- Judgments with no numbers at all.
  let rivals := [1,2,3].map fun r => Judgment.noLess "the claim is the likeliest account" "Judge" n
    liable (· == r)
  let likeliest : Judgment :=
    ⟨"the claim is the likeliest account","Judge",rivals.flatMap (·.forms),[1,1,1,1]⟩
  let outweighs := Judgment.noLess "the claim is as likely as all else together" "Judge" n
    liable (fun r => !liable r)
  let ranked ← get (range n [likeliest] liable everywhere)
  expect (span ranked == "1/4 to 1") "likeliest of four"
  expect ((← kind n [likeliest] half liable everywhere) == .open) "likeliest is not likely"
  expect ((← kind n [outweighs] ⟨.atLeast,1,2⟩ liable everywhere) == .always) "half by comparison"
  expect ((← kind n [outweighs] half liable everywhere) == .open) "a tie is allowed"
  IO.println (s!"Comparisons · the likeliest of four accounts has {span ranked}" ++
    " · as likely as the rest together gives at least half and leaves more than half open")
  -- Judgments that cannot all stand, and the ones responsible.
  let capped ← share "release at most three in five" "Ledger entry" released everywhere .atMost 3 5
  let claimed ← share "liability at least seven in ten" "Judge" liable everywhere .atLeast 7 10
  let aside ← share "knowledge at least half" "Clerk's assessment" knew everywhere .atLeast 1 2
  expect ((← kind n [capped,aside,claimed] half liable everywhere) == .incoherent) "claim above its element"
  expect ((← reasons n [capped,aside,claimed] half liable everywhere) ==
    ["release at most three in five","liability at least seven in ten"]) "only the clashing pair"
  expect ((← kind n [capped,aside] half liable everywhere) == .open) "coherent without the claim"
  IO.println "Clash · release at most 3/5 and liability at least 7/10 cannot both stand · a third judgment is not blamed"
  -- Learning either answer about knowledge widens a share that was exact.
  let before ← get (range n [ledger,clerk] released everywhere)
  let after ← get (range n [ledger,clerk] released knew)
  let otherwise ← get (range n [ledger,clerk] released (fun r => !knew r))
  expect (span before == "3/5" && span after == "1/3 to 1" && span otherwise == "0 to 1") "dilation"
  IO.println (s!"Dilation · release is {span before} · {span after} if he knew · {span otherwise} if he did not")
  -- "Whether he knew makes no difference" is two judgments once the share is stated.
  let unaware : Event := fun r => !knew r
  let same ← share "release three in five if he knew" "Ledger entry" released knew .equal 3 5
  let either ← share "release three in five if he did not" "Ledger entry" released unaware .equal 3 5
  let exact ← get (range n [clerk,same,either] liable everywhere)
  expect (span exact == "9/25" && exact.1.attained == [9,6,6,4]) "no difference, with a number"
  -- With a band in place of the number the claim keeps a band.
  let band ← [(knew,"if he knew"),(unaware,"if he did not")].mapM fun (side,name) => do
    return [← share s!"release at least half {name}" "Ledger entry" released side .atLeast 1 2,
      ← share s!"release at most seven in ten {name}" "Ledger entry" released side .atMost 7 10]
  let banded ← get (range n (clerk :: band.flatten) liable everywhere)
  expect (span banded == "3/10 to 21/50") "no difference, with a band"
  IO.println (s!"Unrelated · release 3/5 whether or not he knew gives the claim exactly {span exact}" ++
    s!" · 1/2 to 7/10 either way gives {span banded}")
  outright n [[ledger,clerk],[sure,known],[ledger,clerk,linked],[ledger,clerk,doubtful],[likeliest],
    [outweighs],[capped,aside],[clerk,same,either],clerk :: band.flatten]
  -- Two judgments that contradict each other about a keeper who released.
  let likely ← share "knowledge given release at least three in five" "Clerk, on a keeper who released"
    knew released .atLeast 3 5
  let unlikely ← share "ignorance given release at least one in two" "Keeper's witness"
    unaware released .atLeast 1 2
  -- Both are allowed by a weighting with no release at all, and the claim then looks refuted.
  expect ((← kind n [likely,unlikely,aside] half liable everywhere) == .never) "what the plain check says"
  rejects (range n [likely,unlikely,aside] released everywhere) "cannot all stand"
  expect ((← get (half.ask n [likely,unlikely,aside] liable everywhere)) ==
    ⟨.incoherent,[likely.label,unlikely.label],[]⟩) "the question reports the clash"
  expect ((← get (standing n [likely,unlikely,aside])) == ⟨[[aside.label]],[likely.label,unlikely.label]⟩)
    "the contradiction is found"
  -- A finding in the alternative is not a contradiction.
  let denied ← share "no release" "Ledger entry" released everywhere .atMost 0 1
  expect ((← get (standing n [denied,linked])) == ⟨[[denied.label],[linked.label]],[]⟩) "two layers"
  expect ((← kind n [denied,linked] ⟨.atLeast,1,2⟩ knew released) == .incoherent) "a supposition ruled out"
  let alternative ← get (range n [denied,linked] knew released)
  expect ((← get (bearing n [denied,linked] released)) == [linked] && span alternative == "9/10 to 1")
    "the finding in the alternative answers"
  expect ((← get ((Threshold.mk .atLeast 1 2).ask n [denied,linked] knew released)) ==
    ⟨.always,[linked.label],[denied.label]⟩) "the first finding is set aside and named"
  -- The layered question changes nothing where every condition carries weight.
  expect ((← get (half.ask n [ledger,clerk,linked] liable everywhere)) ==
    ⟨.always,[ledger.label,linked.label],[]⟩) "an ordinary question"
  expect ((← get (half.ask n [capped,aside,claimed] liable everywhere)) ==
    ⟨.incoherent,[capped.label,claimed.label],[]⟩) "an ordinary clash"
  rejects (half.ask n [ledger] liable fun _ => false) "no reading satisfies"
  expect ((← get (bearing n [denied,aside] released)).isEmpty &&
    (← get (standing n [denied,aside])).layers.length == 1) "nothing speaks of a release"
  -- A comparison binds the share between two accounts even where neither need have weight.
  let ratio : Judgment :=
    ⟨"the claim is nine times as likely as release without knowledge","Judge",[[1,-9,0,0]],[1,1,1,1]⟩
  expect (span (← get (range n [ratio] released everywhere)) == "0 to 1" &&
    span (← get (range n [ratio] knew released)) == "9/10 to 1") "weightings without the observation"
  IO.println ("Conditions · two opposed judgments about a keeper who released pass the plain check and refute the claim" ++
    " · the layered check names both" ++
    s!" · with no release found, knowledge supposing one is still {span alternative}")

private def passage : IO Unit := do
  let src ← IO.FS.readFile "experiments/reports/passage.book"
  let header := (src.splitOn "\n\nReading ").headD ""
  let cases := [("3","affirms"),("3","denies"),("2","affirms"),("2","denies")]
  let readings := cases.zipIdx.map fun ((depth,sign),i) => String.intercalate "\n"
    ["Reading " ++ quote (toString (i + 1)),"Yes " ++ (Atom.mk "depth observed" ["East",depth]).text,
     "Yes " ++ (Atom.mk "filed" ["N1","Ira","East"]).text,"Yes " ++ (Atom.mk sign ["N1"]).text]
  let d ← get (Surface.read (String.intercalate "\n\n" (header :: readings)))
  let n := cases.length
  let result ← events d
  let deep := result ⟨"deep enough",["East"]⟩
  let shallow := result ⟨"too shallow",["East"]⟩
  let said := result ⟨"affirmation",["East"]⟩
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  -- Ira's record says how often a note is right. It says nothing about the gate.
  let right ← share "Ira affirms a deep gate four times in five" "Ira's record" said deep .equal 4 5
  let wrong ← share "Ira affirms a shallow gate once in five" "Ira's record" said shallow .equal 1 5
  let record := [right,wrong]
  let most : Threshold := ⟨.atLeast,3,4⟩
  let bare ← get (range n record deep said)
  expect (span bare == "0 to 1" && (← kind n record most deep said) == .open) "no prior, no answer"
  let floor ← share "deep at least one day in five" "Tide table" deep everywhere .atLeast 1 5
  let ceiling ← share "deep at most one day in two" "Tide table" deep everywhere .atMost 1 2
  let ranged ← get (range n (record ++ [floor,ceiling]) deep said)
  expect (span ranged == "1/2 to 4/5" && (← kind n (record ++ [floor,ceiling]) most deep said) == .open)
    "a prior range gives a posterior range"
  -- The prior at which the note becomes enough.
  let enough ← share "deep given the note at least three in four" "Supposed" deep said .atLeast 3 4
  let short ← share "deep given the note at most three in four" "Supposed" deep said .atMost 3 4
  let lowest ← get (range n (record ++ [enough]) deep everywhere)
  let highest ← get (range n (record ++ [short]) deep everywhere)
  expect (lowest.1.text == "3/7" && highest.2.text == "3/7") "deciding prior"
  let often ← share "deep at least three days in seven" "Tide table" deep everywhere .atLeast 3 7
  let seldom ← share "deep at most two days in five" "Tide table" deep everywhere .atMost 2 5
  expect ((← kind n (record ++ [often]) most deep said) == .always) "prior above the line"
  expect ((← reasons n (record ++ [often]) most deep said) == [right.label,wrong.label,often.label])
    "record and prior together"
  expect ((← kind n (record ++ [seldom]) most deep said) == .never) "prior below the line"
  outright n [record,record ++ [floor,ceiling],record ++ [often],record ++ [seldom]]
  expect (span (← get (range n (record ++ [often]) deep said)) == "3/4 to 1" &&
    span (← get (range n (record ++ [seldom]) deep said)) == "0 to 8/11") "ranges on each side of the line"
  IO.println (s!"Passage · with Ira's record and no prior the gate is {span bare}" ++
    s!" · a prior of 1/5 to 1/2 gives {span ranged} · the note is enough from a prior of {lowest.1.text}")

/-- Three places to put "more likely than not", on tables of weights for
    both, release only, knowledge only and neither. -/
private def placements : IO Unit := do
  let tables := [[9,6,6,4],[15,0,0,10],[3,6,6,0]]
  let sum := fun (w : List Nat) (rs : List Nat) => (rs.map fun r => w.getD r 0).sum
  let elements := tables.map fun w => decide (2 * sum w [0,1] > w.sum ∧ 2 * sum w [0,2] > w.sum)
  let whole := tables.map fun w => decide (2 * sum w [0] > w.sum)
  let rival := tables.map fun w => (w.drop 1).all (· < w.getD 0 0)
  expect (elements == [true,true,true] && whole == [false,true,false] && rival == [true,true,false])
    "three placements"
  -- Telling the claim as two stories, or the rivals as one, reverses the comparison.
  expect ((([6,6,4] : List Nat).all (· < 9)) && !(([6,6,4] : List Nat).all (· < 5)) && !(6 + 6 + 4 < 9))
    "the comparison depends on the division into accounts"
  IO.println ("Placement · each element Yes, Yes, Yes · whole claim No, Yes, No · likeliest account Yes, Yes, No" ++
    " · dividing the claim's account in two reverses the last")
  -- The linear forms and the tallies of the first check agree on every table.
  let mut compared := 0
  for w in tables do
    for event in [[0,1],[0,2],[0]] do
      for h in [half,⟨.atLeast,3,5⟩,⟨.atMost,1,5⟩,⟨.below,2,5⟩] do
        let inside : Event := fun r => event.contains r
        let p ← get (h.problem 4 [] inside everywhere)
        let votes : Family Verdict := w.zipIdx.map fun (x,r) => (x,if inside r then .yes else .no)
        expect (decide (p.question.passes (weighting w)) == (h.decide (tally votes) == .yes)) "two paths"
        compared := compared + 1
  IO.println s!"Agreement · forms and tallies give the same answer in {compared} comparisons"

/-- With no judgment at all, every weighting is allowed. The two questions
    a book can already ask across readings are then questions about shares. -/
private def quantifiers : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "experiments/confidence/release.book"))
  let n := d.source.readings.length
  let result ← events d
  let all := fun (event : Event) => do return (← kind n [] ⟨.atLeast,1,1⟩ event everywhere) == .always
  let any := fun (event : Event) => do return (← kind n [] ⟨.above,0,1⟩ event everywhere) != .never
  let mut asked := 0
  for name in ["release shown","knowledge shown","liable"] do
    let target := Atom.mk name ["Bo"]
    for (scope,derived) in [(Law.Across.Scope.every,← all (result target)),(.some,← any (result target))] do
      let reply ← get (d.ask ⟨some scope,.ground target⟩)
      let some (_,counted) := reply.across | throw (IO.userError "expected a count")
      expect ((Quantifier.ofScope scope).evaluate counted == (if derived then .yes else .no)) name
      asked := asked + 1
  expect ((← all everywhere) && (← any everywhere)) "a result in every reading"
  expect (!(← all fun _ => false) && !(← any fun _ => false)) "a result in no reading"
  expect ((← kind n [] half (result ⟨"liable",["Bo"]⟩) everywhere) == .open) "no judgment, no share"
  IO.println (s!"Quantifiers · with no judgment, every reading is share 1 always and some reading is share above 0 possible," ++
    s!" as the book answers on {asked} questions")

/-- How far separate shares for each element carry a claim that needs all
    of them, whatever the elements have to do with each other. -/
private def conjunctions : IO Unit := do
  let whole := fun (k num den : Nat) => do
    let n := 2 ^ k
    let js ← (List.range k).mapM fun j =>
      get (Judgment.share s!"element {j + 1}" "Supposed" n (·.testBit j) everywhere .atLeast num den)
    let claim : Event := fun r => r + 1 == n
    let (low,_) ← get (range n js claim everywhere)
    -- Each element can fail in its own part of the weight, and no more.
    expect (low.num * den == (den - k * (den - num)) * low.den) "the least share of a conjunction"
    return (low.text,← kind n js ⟨.atLeast,1,2⟩ claim everywhere)
  let found ← [(2,3,5),(3,4,5),(4,4,5),(4,9,10)].mapM fun (k,num,den) => whole k num den
  expect (found.map Prod.fst == ["1/5","2/5","1/5","3/5"]) "conjunction bounds"
  let enough ← [(2,3,4),(3,5,6),(4,7,8)].mapM fun (k,num,den) => whole k num den
  let short ← [(2,7,10),(3,4,5),(4,6,7)].mapM fun (k,num,den) => whole k num den
  expect (enough.all (· == ("1/2",.always)) && short.all (·.2 == .open)) "share needed for each element"
  IO.println ("Conjunction · four elements at 4/5 each guarantee the claim only 1/5" ++
    " · half is guaranteed from 3/4, 5/6 and 7/8 each for two, three and four elements")
  -- Two tables in which the elements are unrelated add up to one in which
  -- they are related. No list of linear judgments can say "unrelated".
  let unrelated := fun (w : List Nat) => w.getD 0 0 * w.getD 3 0 == w.getD 1 0 * w.getD 2 0
  let (a,b) : List Nat × List Nat := ([9,6,6,4],[1,4,4,16])
  expect (unrelated a && unrelated b && !unrelated (a.zipWith (· + ·) b)) "independence is not linear"
  IO.println "Independence · two unrelated tables add up to a related one, so it is no linear judgment"

private def refusals : IO Unit := do
  rejects (Judgment.share "x" "Clerk" 4 everywhere everywhere .above 1 2) "at least, at most or exactly"
  rejects (Judgment.share "x" "Clerk" 4 everywhere everywhere .atLeast 1 0) "positive denominator"
  let unsourced : Judgment := ⟨"hunch","",[[1,0,0,0]],[1,1,1,1]⟩
  rejects (half.problem 4 [unsourced] everywhere everywhere) "needs a source"
  rejects ((Threshold.mk .equal 1 2).problem 4 [] everywhere everywhere) "at least or at most"
  -- A certificate that does not add up is refused whoever proposes it.
  let p ← get (half.problem 4 [] (· == 0) everywhere)
  expect ((p.question.always? ⟨1,1,[]⟩).isNone && (p.question.open? [1,0,0,0] [1,0,0,0]).isNone)
    "a false certificate was accepted"
  IO.println "Refused · open bound as a judgment, zero denominator, unsourced judgment, false certificate"

private def draw (seed count reach : Nat) : List Int × Nat := Id.run do
  let mut s := seed
  let mut xs := []
  for _ in [0:count] do
    s := (s * 1103515245 + 12345) % 2147483648
    xs := xs ++ [(((s / 65536) % (2 * reach + 1) : Nat) : Int) - reach]
  return (xs,s)

/-- Every problem has exactly one of the four answers, and the search is
    meant to find it. A gap in the search would show here as a refusal to
    answer. It could not show as a wrong answer, since findings are checked. -/
private def sweep : IO Unit := do
  let mut seed := 20261216
  let mut seen := [0,0,0,0]
  let mut ranges := 0
  let mut depths := [0,0,0]
  for round in [0:600] do
    let n := 3 + round % 3
    let mut statements := []
    for _ in [0:round % 4] do
      let (form,s) := draw seed n 3
      seed := s
      statements := statements ++ [form]
    let (target,s) := draw seed n 3
    seed := s
    let p : Problem := ⟨n,statements,List.replicate n 1,target,round % 2 == 0⟩
    let found ← get p.kind
    let slot := match found with | .always => 0 | .never => 1 | .open => 2 | .incoherent => 3
    seen := seen.zipIdx.map fun (c,i) => if i == slot then c + 1 else c
    if found != .incoherent then
      let event := (List.range n).map fun r => if r == 0 then (1 : Int) else 0
      let low ← get (p.limit event false)
      let high ← get (p.limit event true)
      expect (low.num * high.den ≤ high.num * low.den) "a least share above the greatest"
      ranges := ranges + 1
    -- The same statements as judgments, each about some of the readings.
    let mut js : List Judgment := []
    for (form,i) in statements.zipIdx do
      let (mask,s) := draw seed n 1
      seed := s
      let within := if mask.all (· ≤ 0) then List.replicate n 1 else mask.map fun x => if x > 0 then 1 else 0
      js := js ++ [⟨toString i,"Generated",[form],within⟩]
    let stand ← get (standing n js)
    expect ((stand.layers.flatten ++ stand.clash).mergeSort == (js.map (·.label)).mergeSort)
      "a judgment placed twice or not at all"
    expect (found != .incoherent || !stand.clash.isEmpty || js.isEmpty) "a clash the layers missed"
    let depth := if !stand.clash.isEmpty then 2 else if stand.layers.length > 1 then 1 else 0
    depths := depths.zipIdx.map fun (c,i) => if i == depth then c + 1 else c
  expect (seen.all (· > 0) && depths.all (· > 0)) "the sweep missed a kind of answer"
  IO.println (s!"Sweep · 600 generated problems answered and checked · always {seen.getD 0 0}," ++
    s!" never {seen.getD 1 0}, open {seen.getD 2 0}, incoherent {seen.getD 3 0} · {ranges} ranges" ++
    s!" · conditions live outright {depths.getD 0 0}, in layers {depths.getD 1 0}, clashing {depths.getD 2 0}")

def main : IO Unit := do
  release
  passage
  placements
  quantifiers
  conjunctions
  refusals
  sweep
