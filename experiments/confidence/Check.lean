import Weights.Records
import Weights.Decide
import Weights.Menu
import Weights.Scouts

/-! Shares of weighted records, asked of ordinary books. The kernel lists
    the admissible records and gives none of them a weight. Every number
    below comes from a judgment or a weight with a stated source. -/
open Weights

private def get (e : Except String α) : IO α := do
  match e with
  | .ok v => return v
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def rejects (e : Except String α) (reason : String) : IO Unit := do
  let .error msg := e | throw (IO.userError ("expected rejection for " ++ reason))
  expect (msg.contains reason) msg

private def Weights.Limit.text (l : Limit) : String :=
  if l.den == 1 then toString l.num else s!"{l.num}/{l.den}"

private def span (r : Bounds) : String :=
  if r.lower.text == r.upper.text then r.lower.text else r.lower.text ++ " to " ++ r.upper.text

private def frac (p : Nat × Nat) : String :=
  if p.2 == 1 then toString p.1 else s!"{p.1}/{p.2}"

private def folder := "experiments/confidence/"

private def parse (src : String) : Except String Law.Model := (Law.Text.read src).bind Law.Book.build

private def load (path : String) : IO Law.Model := do get (parse (← IO.FS.readFile path))

private def everywhere {t : Table} : Event t := fun _ => true

-- Even with matching pattern counts, a second table cannot borrow an
-- event, judgment or exact weighting. These snippets must fail to elaborate.
#guard_msgs (drop info) in
#check_failure (fun (t u : Table) (j : Judgment t) => range u [j] everywhere everywhere)
#guard_msgs (drop info) in
#check_failure (fun (t u : Table) (e : Event t) => range u [] e everywhere)
#guard_msgs (drop info) in
#check_failure (fun (t u : Table) (w : Mass t) => portion u w everywhere everywhere)

private def kind (t : Table) (js : List (Judgment t)) (h : Threshold) (event within : Event t) : IO Kind := do
  get (← get (h.problem t js event within)).kind

private def reasons (t : Table) (js : List (Judgment t)) (h : Threshold) (event within : Event t) :
    IO (List String) := do
  get ((← get (h.problem t js event within)).reasons js)

private def half : Threshold := ⟨.gt,1,2⟩

private def chosen {t : Table} {menu : List (Offer t)} (r : Review t menu) :
    Option (String × Nat × Threshold) := do
  let .surveyed _ survey := r | none
  let .cheapest s _ := survey.advice | none
  return (s.offer.name,s.offer.cost,s.cut.cutoff)

private def insufficient {t : Table} {menu : List (Offer t)} (r : Review t menu) : Bool :=
  match r with
  | .surveyed _ s => match s.advice with
    | .impossible _ => true
    | _ => false
  | _ => false

private def offers (t : Table) (released knew liable : Event t) (js : List (Judgment t)) : IO Unit := do
  let audit : Offer t := ⟨"knowledge on release","Audit",3,knew,released⟩
  let reverse : Offer t := ⟨"ignorance on release","Interviews",5,(fun r => !knew r),released⟩
  let marginal : Offer t := ⟨"knowledge","Clerk",1,knew,everywhere⟩
  let missing : Offer t := ⟨"knowledge on mismatches","Log",1,knew,fun r => released r != knew r⟩
  let alias : Offer t := ⟨"renamed","File",0,(fun r => knew r && released r),everywhere⟩
  let opposite : Offer t := ⟨"opposite","File",0,(fun r => !liable r),everywhere⟩
  let menu := [reverse,marginal,alias,missing,opposite,audit]
  let review := fun candidates => get (half.review t js liable everywhere candidates)
  let result ← review menu
  let expected := some (audit.name,3,(⟨.gt,5,6⟩ : Threshold))
  expect (chosen result == expected && chosen (← review menu.reverse) == expected)
    "the least cost is independent of menu order"
  let .surveyed d s := result | throw (IO.userError "expected a survey")
  let reasons := s.entries.map fun row => match row.snd with
    | .sufficient .. => "cut"
    | .repeated .. => "repeat"
    | .insufficient .. => "pair"
    | .undefined .. => "empty"
    | .unresolved .. => "unresolved"
  expect (reasons == ["cut","pair","repeat","empty","repeat","cut"])
    "expected two cutoffs, an inconclusive rate, two repeats and an undefined rate"
  let tie := { reverse with cost := 3 }
  expect (chosen (← review [tie,audit]) == some (tie.name,3,⟨.lt,1,6⟩) &&
    chosen (← review [audit,tie]) == expected) "equal prices use the author's order"
  expect (insufficient (← review [marginal,missing,alias,opposite]) && insufficient (← review []))
    "exclude only the listed options"
  rejects (half.review t js liable everywhere [audit,audit]) "duplicate offer"
  rejects (half.review t js liable everywhere [{ audit with source := "" }]) "name and source"
  -- Only the observation guarantees this population exists. The first
  -- offer agrees with the target on the observation and differs elsewhere.
  let same : Offer t := ⟨"same on releases","Log",0,liable,released⟩
  let constant : Offer t := ⟨"constant","Log",1,everywhere,released⟩
  let .surveyed _ conditional ← get (half.review t [] knew released [same,constant])
    | throw (IO.userError "expected an open conditional decision")
  let [⟨_,.repeated ..⟩,⟨_,.insufficient ..⟩] := conditional.entries
    | throw (IO.userError "check the denominator and repeated event inside the observation")
  -- Exercise the cost proof independently of search. Losing a cheaper
  -- assessment must change the claim, even when a valid cutoff remains.
  let .cheapest best _ := s.advice | throw (IO.userError "missing cost proof")
  let unknown : Entry d := ⟨marginal,.unresolved "search interrupted"⟩
  let found : Entry d := ⟨best.offer,.sufficient best.allowed best.cut⟩
  let partialSurvey : Survey d [marginal,best.offer] := ⟨[unknown,found],rfl⟩
  let .incomplete (some _) := partialSurvey.advice | throw (IO.userError "a cheaper offer is unresolved")
  let emptySurvey : Survey d [marginal] := ⟨[unknown],rfl⟩
  let .incomplete none := emptySurvey.advice | throw (IO.userError "an unresolved menu is inconclusive")
  let costly : Survey d [reverse,best.offer] := ⟨[⟨reverse,.unresolved "interrupted"⟩,found],rfl⟩
  let .cheapest .. := costly.advice | throw (IO.userError "a dearer offer cannot lower the price")
  IO.println "Menu · knowledge on release above 5/6 costs 3 · cheaper offers repeat the target, lack support or fail on a pair"

/-- Every condition the judgments speak of can carry weight. -/
private def outright (t : Table) (lists : List (List (Judgment t))) : IO Unit := do
  for js in lists do
    let found ← get (standing t js)
    expect (found.layers.length == 1 && found.clash.isEmpty) "a list with a dead condition"

private def release : IO Unit := do
  let m ← load (folder ++ "release.law")
  let t ← get (Table.read m ["released","knew"] [finding "released",finding "knew",cell "liable"])
  expect (t.n == 4 && t.rows.length == 4) "four records, each its own pattern"
  let released ← get (t.event (finding "released"))
  let knew ← get (t.event (finding "knew"))
  let liable ← get (t.event (cell "liable"))
  let share := fun label source event within op num den =>
    get (Judgment.share label source t event within op num den)
  -- Weights for both, release only, knowledge only and neither.
  let table := fun (both alone aware neither : Nat) => t.indices.map fun r =>
    if released r && knew r then both else if released r then alone else if knew r then aware else neither
  -- Two shares and nothing about how they go together.
  let ledger ← share "release three in five" "Ledger entry" released everywhere .eq 3 5
  let clerk ← share "knowledge three in five" "Clerk's assessment" knew everywhere .eq 3 5
  let loose ← get (range t [ledger,clerk] liable everywhere)
  expect (span loose == "1/5 to 3/5") "bounds from two shares"
  expect (loose.lower.attained == table 1 2 2 0 && loose.upper.attained == table 3 0 0 2) "extreme tables"
  expect ((← kind t [ledger,clerk] half liable everywhere) == .open &&
    (← get (half.ask t [ledger,clerk] liable everywhere)) == ⟨.open,[],[]⟩) "two shares leave it open"
  -- High enough shares settle the claim with no judgment about dependence.
  let sure ← share "release nine in ten" "Ledger entry" released everywhere .ge 9 10
  let known ← share "knowledge nine in ten" "Clerk's assessment" knew everywhere .ge 9 10
  let tight ← get (range t [sure,known] liable everywhere)
  expect (span tight == "4/5 to 1") "bounds from high shares"
  expect ((← kind t [sure,known] half liable everywhere) == .always) "high shares settle it"
  expect ((← reasons t [sure,known] half liable everywhere) ==
    ["release nine in ten","knowledge nine in ten"]) "both judgments are needed"
  -- One conditional judgment does the work the missing table would have done.
  let linked ← share "knowledge given release nine in ten" "Clerk, on a keeper who released"
    knew released .ge 9 10
  let joined ← get (range t [ledger,clerk,linked] liable everywhere)
  expect (span joined == "27/50 to 3/5") "bounds with a conditional"
  expect ((← kind t [ledger,clerk,linked] half liable everywhere) == .always) "a conditional settles it"
  expect ((← reasons t [ledger,clerk,linked] half liable everywhere) ==
    ["release three in five","knowledge given release nine in ten"]) "the separate assessment is spare"
  IO.println (s!"Bounds · two shares of 3/5 leave the claim at {span loose} and open" ++
    s!" · at least 9/10 each gives {span tight} and settles it" ++
    s!" · 3/5 each with knowledge given release at least 9/10 gives {span joined}")
  -- Which further judgment would decide? Compare the two sides of the line.
  let passing ← share "claim at least half" "Supposed" liable everywhere .ge 1 2
  let failing ← share "claim at most half" "Supposed" liable everywhere .le 1 2
  let above ← get (range t [ledger,clerk,passing] knew released)
  let below ← get (range t [ledger,clerk,failing] knew released)
  expect (above.lower.text == "5/6" && below.upper.text == "5/6") "one deciding share"
  let doubtful ← share "knowledge given release at most four in five" "Clerk, on a keeper who released"
    knew released .le 4 5
  expect ((← kind t [ledger,clerk,doubtful] half liable everywhere) == .never) "below the deciding share"
  expect (span (← get (range t [ledger,clerk,doubtful] liable everywhere)) == "1/5 to 12/25") "bounds with doubt"
  let cut ← get (half.elicit t [ledger,clerk] liable everywhere knew released)
  let reverse ← get (half.elicit t [ledger,clerk] liable everywhere (fun r => !knew r) released)
  expect (cut.map (·.cutoff) == some ⟨.gt,5,6⟩ && reverse.map (·.cutoff) == some ⟨.lt,1,6⟩)
    "discover the deciding question in either orientation, preserving the strict tie"
  expect ((← get (half.elicit t [ledger,clerk] liable everywhere knew everywhere)).isNone)
    "a fixed marginal does not decide the conjunction"
  expect ((← get (half.elicit t [sure,known] liable everywhere knew released)).isNone)
    "do not ask about a settled decision"
  let some sameShare ← get (half.counterexample t [ledger,clerk] liable everywhere knew everywhere)
    | throw (IO.userError "missing counterexample for the marginal")
  expect ((← get (portion t sameShare.yes knew everywhere)) == (3,5) &&
    (← get (portion t sameShare.no knew everywhere)) == (3,5) &&
    (← get (half.holds t sameShare.yes liable everywhere)) &&
    !(← get (half.holds t sameShare.no liable everywhere))) "strict counterexample replay"
  expect ((← get (half.counterexample t [ledger,clerk] liable everywhere knew released)).isNone)
    "the certified cutoff has no counterexample"
  IO.println "Next question · the claim turns on whether knowledge given release exceeds 5/6"
  offers t released knew liable [ledger,clerk]
  -- Judgments with no numbers at all.
  let others : List (Event t) := [fun r => released r && !knew r,fun r => !released r && knew r,
    fun r => !released r && !knew r]
  let rivals := others.map fun rival => Judgment.noLess "the claim is the likeliest account" "Judge" t liable rival
  let likeliest : Judgment t :=
    ⟨"the claim is the likeliest account","Judge",rivals.flatMap (·.forms),mark t.n (fun _ => true)⟩
  let outweighs := Judgment.noLess "the claim is as likely as all else together" "Judge" t
    liable (fun r => !liable r)
  let ranked ← get (range t [likeliest] liable everywhere)
  expect (span ranked == "1/4 to 1") "likeliest of four"
  expect ((← kind t [likeliest] half liable everywhere) == .open) "likeliest is not likely"
  expect ((← kind t [outweighs] ⟨.ge,1,2⟩ liable everywhere) == .always) "half by comparison"
  expect ((← kind t [outweighs] half liable everywhere) == .open) "a tie is allowed"
  IO.println (s!"Comparisons · the likeliest of four accounts has {span ranked}" ++
    " · as likely as the rest together gives at least half and leaves more than half open")
  -- Judgments that cannot all stand, and the ones responsible.
  let capped ← share "release at most three in five" "Ledger entry" released everywhere .le 3 5
  let claimed ← share "liability at least seven in ten" "Judge" liable everywhere .ge 7 10
  let aside ← share "knowledge at least half" "Clerk's assessment" knew everywhere .ge 1 2
  expect ((← kind t [capped,aside,claimed] half liable everywhere) == .incoherent) "claim above its element"
  rejects (half.review t [capped,aside,claimed] liable everywhere []) "cannot all stand"
  expect ((← reasons t [capped,aside,claimed] half liable everywhere) ==
    ["release at most three in five","liability at least seven in ten"]) "only the clashing pair"
  expect ((← kind t [capped,aside] half liable everywhere) == .open) "coherent without the claim"
  IO.println "Clash · release at most 3/5 and liability at least 7/10 cannot both stand · a third judgment is not blamed"
  -- Learning either answer about knowledge widens a share that was exact.
  let unaware : Event t := fun r => !knew r
  let before ← get (range t [ledger,clerk] released everywhere)
  let after ← get (range t [ledger,clerk] released knew)
  let otherwise ← get (range t [ledger,clerk] released unaware)
  expect (span before == "3/5" && span after == "1/3 to 1" && span otherwise == "0 to 1") "dilation"
  IO.println (s!"Dilation · release is {span before} · {span after} if he knew · {span otherwise} if he did not")
  -- "Whether he knew makes no difference" is a judgment once the share is stated.
  let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
    t released [knew] 3 5)
  let exact ← get (range t (clerk :: same) liable everywhere)
  expect (same.length == 2 && span exact == "9/25" && exact.lower.attained == table 9 6 6 4)
    "no difference, with a number"
  -- The same table from separate weights, when someone vouches for multiplying them.
  let stated : Separate := ⟨[⟨"released",3,2,"Ledger entry"⟩,⟨"knew",3,2,"Clerk's assessment"⟩],
    "Assumed independent for this comparison"⟩
  let weights ← get (t.weigh stated)
  expect (weights.values == table 9 6 6 4 && (← get (portion t weights liable everywhere)) == (9,25) &&
    !(← get (half.holds t weights liable everywhere))) "separate weights"
  -- With a band in place of the number the claim keeps a band.
  let band ← [(knew,"if he knew"),(unaware,"if he did not")].mapM fun (side,name) => do
    return [← share s!"release at least half {name}" "Ledger entry" released side .ge 1 2,
      ← share s!"release at most seven in ten {name}" "Ledger entry" released side .le 7 10]
  let banded ← get (range t (clerk :: band.flatten) liable everywhere)
  expect (span banded == "3/10 to 21/50") "no difference, with a band"
  IO.println (s!"Unrelated · release 3/5 whether or not he knew gives the claim exactly {span exact}," ++
    s!" as separate weights do · 1/2 to 7/10 either way gives {span banded}")
  outright t [[ledger,clerk],[sure,known],[ledger,clerk,linked],[ledger,clerk,doubtful],[likeliest],
    [outweighs],[capped,aside],clerk :: same,clerk :: band.flatten]
  -- Two judgments that contradict each other about a keeper who released.
  let likely ← share "knowledge given release at least three in five" "Clerk, on a keeper who released"
    knew released .ge 3 5
  let unlikely ← share "ignorance given release at least one in two" "Keeper's witness"
    unaware released .ge 1 2
  -- Both are allowed by a weighting with no release at all, and the claim then looks refuted.
  expect ((← kind t [likely,unlikely,aside] half liable everywhere) == .never) "what the plain check says"
  rejects (range t [likely,unlikely,aside] released everywhere) "cannot all stand"
  expect ((← get (half.ask t [likely,unlikely,aside] liable everywhere)) ==
    ⟨.incoherent,[likely.label,unlikely.label],[]⟩) "the question reports the clash"
  expect ((← get (standing t [likely,unlikely,aside])) == ⟨[[aside.label]],[likely.label,unlikely.label]⟩)
    "the contradiction is found"
  let spare ← share "nonnegative" "Arithmetic" knew released .ge 0 1
  expect ((← get (half.ask t [likely,unlikely,spare] liable everywhere)).reasons ==
    [likely.label,unlikely.label]) "a redundant judgment on a dead condition was blamed"
  -- A further judgment may make the observation impossible. Only an explicit
  -- supposition can then change which judgments are retained.
  let certain ← share "knew for sure" "Clerk" knew everywhere .eq 1 1
  let contrary ← share "never knew on release" "Keeper" knew released .eq 0 1
  expect ((← get (half.ask t [certain] knew released)).kind == .always) "before the new judgment"
  rejects (half.ask t [certain,contrary] knew released) "positive weight"
  rejects (range t [certain,contrary] knew released) "positive weight"
  let revised ← get (range t [certain,contrary] knew released .suppose)
  expect (span revised == "0" && revised.aside == [certain.label] &&
    (← get (half.ask t [certain,contrary] knew released .suppose)) ==
      ⟨.never,[contrary.label],[certain.label]⟩) "a supposition must disclose the change"
  -- A finding in the alternative is not a contradiction.
  rejects (half.elicit t [likely,unlikely] liable everywhere knew released) "clashing judgments"
  let denied ← share "no release" "Ledger entry" released everywhere .le 0 1
  expect ((← get (standing t [denied,linked])) == ⟨[[denied.label],[linked.label]],[]⟩) "two layers"
  expect ((← kind t [denied,linked] ⟨.ge,1,2⟩ knew released) == .incoherent) "a supposition ruled out"
  rejects (range t [denied,linked] knew released) "positive weight"
  rejects (half.ask t [denied,linked] knew released) "positive weight"
  rejects (half.elicit t [denied,linked] knew released knew everywhere) "positive weight"
  let alternative ← get (range t [denied,linked] knew released .suppose)
  expect (alternative.aside == [denied.label] && span alternative == "9/10 to 1")
    "the finding in the alternative answers"
  expect ((← get ((Threshold.mk .ge 1 2).ask t [denied,linked] knew released .suppose)) ==
    ⟨.always,[linked.label],[denied.label]⟩) "the first finding is set aside and named"
  -- The layered question changes nothing where every condition carries weight.
  expect ((← get (half.ask t [ledger,clerk,linked] liable everywhere)) ==
    ⟨.always,[ledger.label,linked.label],[]⟩) "an ordinary question"
  expect ((← get (half.ask t [capped,aside,claimed] liable everywhere)) ==
    ⟨.incoherent,[capped.label,claimed.label],[]⟩) "an ordinary clash"
  expect ((← get (range t [denied,aside] knew released .suppose)).aside == [denied.label,aside.label] &&
    (← get (standing t [denied,aside])).layers.length == 1) "nothing speaks of a release"
  -- A comparison binds the share between two accounts even where neither need have weight.
  let ratio : Judgment t := ⟨"the claim is at least nine times as likely as release without knowledge","Judge",
    [t.indices.map fun r => if liable r then 1 else if released r then -9 else 0],mark t.n (fun _ => true)⟩
  expect (span (← get (range t [ratio] released everywhere)) == "0 to 1" &&
    span (← get (range t [ratio] knew released)) == "9/10 to 1") "weightings without the observation"
  IO.println ("Conditions · two opposed judgments about a keeper who released pass the plain check and refute the claim" ++
    " · the layered check names both" ++
    s!" · with no release found, knowledge supposing one is still {span alternative}")

/-- A disputed ground is a provision switch. It takes no weight. The
    share is reported for each reading of the statute. -/
private def statute : IO Unit := do
  let m ← load (folder ++ "strict.law")
  let events := [finding "released",finding "knew",cell "liable",ground "Release with knowledge" "liable"]
  let read := fun (o : Law.Options) => do
    let t ← get (Table.read m ["released","knew"] events o)
    let released ← get (t.event (finding "released"))
    let knew ← get (t.event (finding "knew"))
    let liable ← get (t.event (cell "liable"))
    let onKnowledge ← get (t.event (ground "Release with knowledge" "liable"))
    let clerk ← get (Judgment.share "knowledge three in five" "Clerk's assessment" t knew everywhere .eq 3 5)
    let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
      t released [knew] 3 5)
    let js := clerk :: same
    let pooled ← get (Judgment.share "half liable" "Disputed estimate" t liable everywhere .eq 1 2)
    expect ((← kind t (pooled :: js) half liable everywhere) == .incoherent)
      "pooled estimate should clash under each fixed interpretation"
    return (span (← get (range t js liable everywhere)),← kind t js half liable everywhere,
      span (← get (range t js onKnowledge everywhere)))
  let (narrow,narrowly,alsoKnowledge) ← read {repeal := ["Strict release"]}
  let (strict,strictly,onKnowledge) ← read {}
  rejects (Table.read m ["released","knew"] events {vary := ["Strict release"]})
    "§Strict release — fix the reading"
  expect (narrow == "9/25" && narrowly == .never) "knowledge required"
  expect (strict == "3/5" && strictly == .always) "release alone suffices"
  expect (onKnowledge == "9/25" && alsoKnowledge == onKnowledge) "the share of one ground"
  IO.println (s!"Statute · knowledge required {narrow} and No · release alone suffices {strict} and Yes" ++
    s!" · half is incompatible with either reading · the knowledge ground alone {onKnowledge}")

/-- A single fact has share 1/2. Permitting a different interpretation in
    every record would let eligibility follow the fact or its complement
    at will. Both single interpretations give exactly half. -/
private def readings : IO Unit := do
  let a ← Law.Compose.load (folder ++ "exchange.parts")
  let events := [finding "host",cell "eligible",cell "guaranteed"]
  let m ← get a.book.build
  rejects (Table.read m ["host"] events) "?interpretation — fix the reading"
  rejects (Table.byReading a ["host","interpretation"] events) "selects a reading"
  let cases ← get (Table.byReading a ["host"] events)
  expect (cases.map Prod.fst == [[("partner","host")],[("partner","visitor")]]) "reading names"
  for (profile,table) in cases do
    let some t := table | throw (IO.userError "missing exchange profile")
    expect (t.profile == profile && t.parameters == [.finding "host"] && t.n == 2) "selector in weights"
    let here ← get (t.event (finding "host"))
    let eligible ← get (t.event (cell "eligible"))
    let certain ← get (t.event (cell "guaranteed"))
    let js := [← get (Judgment.share "half at North" "Exchange rotation" t here everywhere .eq 1 2)]
    expect (span (← get (range t js eligible everywhere)) == "1/2" &&
      (← kind t js ⟨.ge,1,2⟩ eligible everywhere) == .always) "mixed the readings"
    expect (span (← get (range t js certain everywhere)) == "0")
      "selecting a reading changed a quantifier in the book"
    let mass ← get (t.weigh ⟨[⟨"host",1,1,"Exchange rotation"⟩],""⟩)
    expect ((← get (portion t mass eligible everywhere)) == (1,2)) "counted selectors as facts"
  -- The catalogue still matters if the question does not use its input.
  let hosts ← get (Table.byReading a ["host"] [finding "host"])
  expect (hosts.length == 2 && hosts.all fun (_,t) => t.isSome) "dropped an irrelevant selection"
  let restriction ← get (Law.Text.read "assume support_host()")
  let limited := {a with book := {a.book with assumptions := restriction.assumptions}}
  let remaining ← get (Table.byReading limited ["host"] events)
  expect (remaining.map (·.2.isSome) == [true,false]) "lost or averaged an inadmissible profile"
  let dairy ← Law.Compose.load "examples/parts/readings.parts"
  let claim := cell "exempt" ["driver"]
  rejects (Table.byReading dairy ["oakhurst"] [claim]) "selects a reading"
  let choices ← get (Table.byReading dairy [] [claim])
  expect (choices.length == 2) "missing overtime reading"
  for (profile,table) in choices do
    let some t := table | throw (IO.userError "missing overtime profile")
    let exempt ← get (t.event claim)
    let expected := if profile.lookup "distribution" == some "dairy" then "1" else "0"
    expect (span (← get (range t [] exempt everywhere)) == expected) "swapped overtime readings"
    rejects (t.weigh ⟨[⟨"oakhurst",1,1,"Unsupported estimate"⟩],""⟩) "none of these events"
  IO.println "Readings · North eligible 1/2 under each, never guaranteed · driver exempt only under the dairy reading"

private def passage : IO Unit := do
  let src ← IO.FS.readFile (folder ++ "passage.law")
  let m ← get (parse src)
  let copied ← get (parse (src.replace "= slipMo" "= slipIra"))
  let gate := cell "passable"
  let ira := cell "says" ["Ira"]
  let mo := cell "says" ["Mo"]
  let most : Threshold := ⟨.ge,3,4⟩
  let odds := fun (slips : List String) => Separate.mk
    (Odds.mk "clear" 1 2 "Tide table" :: slips.map fun s => Odds.mk s 1 4 "One error in five in each gate state")
    "The slips are independent of the gate and of each other"
  -- Separate weights: one for the gate and one for each scout's slip.
  let t ← get (Table.read m ["clear","slipIra","slipMo"] [gate,ira,mo])
  let deep ← get (t.event gate)
  let a ← get (t.event ira)
  let b ← get (t.event mo)
  let w ← get (t.weigh (odds ["slipIra","slipMo"]))
  let prior ← get (portion t w deep everywhere)
  let one ← get (portion t w deep a)
  let two ← get (portion t w deep fun r => a r && b r)
  let opposed ← get (portion t w deep fun r => a r && !b r)
  expect (prior == (1,3) && one == (2,3) && two == (8,9) && opposed == (1,3)) "notes from separate watches"
  expect (!(← get (most.holds t w deep everywhere)) && !(← get (most.holds t w deep a)) &&
    (← get (most.holds t w deep fun r => a r && b r)) &&
    !(← get (most.holds t w deep fun r => a r && !b r))) "only two separate notes decide"
  -- Follow Ira's note whatever it says. The rule is right four times in five
  -- overall and meets the standard. When the note says clear it does not.
  let follows : Event t := fun r => a r == deep r
  let overall ← get (portion t w follows everywhere)
  let blocked ← get (portion t w (fun r => !deep r) fun r => !a r)
  expect (blocked == (8,9)) "a blocked note"
  expect (overall == (4,5) && (← get (most.holds t w follows everywhere)) &&
    !(← get (most.holds t w deep a)) &&
    (← get (most.holds t w (fun r => !deep r) fun r => !a r))) "a rule judged overall and note by note"
  -- Mo copies Ira: one slip stands behind both notes. The book says so, and no table is needed.
  let e ← get (Table.read copied ["clear","slipIra"] [gate,ira,mo])
  let deepE ← get (e.event gate)
  let aE ← get (e.event ira)
  let bE ← get (e.event mo)
  rejects (e.weigh (odds ["slipIra","slipMo"])) "slipMo — none of these events depends on it"
  let v ← get (e.weigh (odds ["slipIra"]))
  let repeated ← get (portion e v deepE fun r => aE r && bE r)
  expect (repeated == (2,3) && !(← get (most.holds e v deepE fun r => aE r && bE r))) "a repeated note"
  rejects (portion e v deepE fun r => aE r && !bE r) "no record with weight satisfies"
  IO.println (s!"Passage · prior {frac prior} · one note {frac one} · two notes from separate watches {frac two}" ++
    s!" · a repeated note {frac repeated} · opposed notes {frac opposed}")
  IO.println (s!"Procedure · following Ira's note is right {frac overall} of the time overall" ++
    s!", {frac one} of the time when the note says clear and {frac blocked} when it says blocked")
  -- Symmetric state-specific rates alone leave the prior free.
  let t ← get (Table.read m ["clear","slipIra","slipMo"] [finding "clear",finding "slipIra",ira])
  let deep ← get (t.event (finding "clear"))
  let slip ← get (t.event (finding "slipIra"))
  let said ← get (t.event ira)
  let share := fun label source event within op num den =>
    get (Judgment.share label source t event within op num den)
  let record ← get (Judgment.regardless "Ira errs one time in five in each state" "Record by state"
    t slip [deep] 1 5)
  let bare ← get (range t record deep said)
  expect (span bare == "0 to 1" && (← kind t record most deep said) == .open) "no prior, no answer"
  let floor ← share "deep at least one day in five" "Tide table" deep everywhere .ge 1 5
  let ceiling ← share "deep at most one day in two" "Tide table" deep everywhere .le 1 2
  let ranged ← get (range t (record ++ [floor,ceiling]) deep said)
  expect (span ranged == "1/2 to 4/5" && (← kind t (record ++ [floor,ceiling]) most deep said) == .open)
    "a prior range gives a posterior range"
  -- The prior at which the note becomes enough.
  let enough ← share "deep given the note at least three in four" "Supposed" deep said .ge 3 4
  let short ← share "deep given the note at most three in four" "Supposed" deep said .le 3 4
  let lowest ← get (range t (record ++ [enough]) deep everywhere)
  let highest ← get (range t (record ++ [short]) deep everywhere)
  expect (lowest.lower.text == "3/7" && highest.upper.text == "3/7") "deciding prior"
  let cutoff ← get (most.elicit t record deep said deep everywhere)
  expect (cutoff.map (·.cutoff) == some ⟨.ge,3,7⟩) "recover the inclusive deciding prior"
  let often ← share "deep at least three days in seven" "Tide table" deep everywhere .ge 3 7
  let seldom ← share "deep at most two days in five" "Tide table" deep everywhere .le 2 5
  expect ((← kind t (record ++ [often]) most deep said) == .always) "prior above the line"
  expect ((← reasons t (record ++ [often]) most deep said) ==
    ["Ira errs one time in five in each state",often.label]) "record and prior together"
  expect ((← kind t (record ++ [seldom]) most deep said) == .never) "prior below the line"
  outright t [record,record ++ [floor,ceiling],record ++ [often],record ++ [seldom]]
  expect (span (← get (range t (record ++ [often]) deep said)) == "3/4 to 1" &&
    span (← get (range t (record ++ [seldom]) deep said)) == "0 to 8/11") "ranges on each side of the line"
  IO.println (s!"Record · with state-specific errors and no prior the gate is {span bare}" ++
    s!" · a prior of 1/5 to 1/2 gives {span ranged} · the note is enough from a prior of {lowest.lower.text}")

/-- Give the book all 28 feasible joint logs for 15 clear and 30 blocked
    days. Compare each decision with the independent count model. -/
private def logs (t : Table) (clear ira mo : Event t) (js : List (Judgment t)) : IO Unit := do
  let both : Event t := fun r => ira r && mo r
  for h in [Threshold.mk .ge 3 4,Threshold.mk .gt 3 4] do
    let p ← get (h.problem t js clear both)
    for a in [9:13] do
      for b in [0:7] do
        let xs := t.indices.map fun r =>
          let (m,k,j) := if clear r then (15,12,a) else (30,6,b)
          if both r then j else if ira r || mo r then k-j else m+j-2*k
        let strict := h.op == .gt
        letI : Decidable (Scouts.passes strict a b) := by unfold Scouts.passes; exact inferInstance
        expect (xs.sum == 45 && decide (p.question.admits (weighting xs)) &&
          decide (p.question.passes (weighting xs)) == decide (Scouts.passes strict a b))
          "the two-by-two tables and the scout book disagree"

private def corroboration (t : Table) (clear both blocked : Event t)
    (js : List (Judgment t)) : IO Unit := do
  let rates : List (Offer t) := [⟨"r","Blocked days",1,both,blocked⟩,⟨"q","Clear days",2,both,clear⟩]
  let most : Threshold := ⟨.ge,3,4⟩
  let strict : Threshold := ⟨.gt,3,4⟩
  let inspect := fun (h : Threshold) assumptions event population enough required => do
    let review ← get (h.review t assumptions clear both rates)
    expect (insufficient review) "neither rate alone decides corroboration"
    let .surveyed issue _ := review | throw (IO.userError "expected an open decision")
    let some screen ← get (issue.screen event population) | throw (IO.userError "missing partial test")
    expect (screen.sufficient == enough && screen.necessary == required) "wrong sufficient or necessary test"
  inspect most js both blocked ⟨.le,1,10⟩ ⟨.le,2,15⟩
  inspect strict js both blocked ⟨.lt,1,10⟩ ⟨.lt,2,15⟩
  inspect most js (fun r => !both r) blocked ⟨.ge,9,10⟩ ⟨.ge,13,15⟩
  let rate := fun op n k => get (Judgment.share "r" "Blocked days" t both blocked op n k)
  -- Ask q only if the answer on blocked days leaves a genuine choice.
  for (n,k,lo,hi) in [(0,1,Kind.always,Kind.always),(1,10,.always,.open),
      (3,25,.open,.open),(2,15,.open,.never),(1,5,.never,.never)] do
    let known ← rate .eq n k
    for (h,expected) in [(most,lo),(strict,hi)] do
      let result ← get (h.review t (known :: js) clear both rates)
      match result with
      | .settled reply => expect (reply.kind == expected) "wrong stopping decision at a boundary"
      | .surveyed .. =>
        let g := Nat.gcd (6*n) k
        expect (expected == .open && chosen result == some ("q",2,⟨h.op,6*n/g,k/g⟩))
          "after an exact answer ask for q compared with six times r"
  -- Only the actual bounds may be used. Their midpoint would give a
  -- spurious single cutoff. The second test itself now has a gap.
  let lower ← rate .ge 11 100
  let upper ← rate .le 3 25
  let interval := lower :: upper :: js
  inspect most interval both clear ⟨.ge,18,25⟩ ⟨.ge,33,50⟩
  for (n,k,expected) in [(13,20,Kind.never),(33,50,.open),(7,10,.open),(18,25,.always)] do
    let known ← get (Judgment.share "q" "Clear days" t both clear .eq n k)
    expect ((← get (most.ask t (known :: interval) clear both)).kind == expected)
      "interval answer should preserve uncertainty and exact ties"
  IO.println "Two scouts · ask r first · at most 1/10 suffices, above 2/15 fails, otherwise ask if q reaches 6r"
  IO.println "Interval · if 11/100 ≤ r ≤ 3/25, then q ≥ 18/25 suffices and q < 33/50 fails"

/-- Separate total accuracy, calibration within each state, and dependence
    across scouts. Each step changes one assumption on the same records. -/
private def reliability : IO Unit := do
  let m ← load (folder ++ "passage.law")
  let t ← get (Table.read m ["clear","slipIra","slipMo"] [finding "clear",finding "slipIra",finding "slipMo",
    cell "says" ["Ira"],cell "says" ["Mo"]])
  let clear ← get (t.event (finding "clear"))
  let ira ← get (t.event (cell "says" ["Ira"]))
  let mo ← get (t.event (cell "says" ["Mo"]))
  let both : Event t := fun r => ira r && mo r
  let slip ← get (t.event (finding "slipIra"))
  let other ← get (t.event (finding "slipMo"))
  let tide ← get (Judgment.share "clear" "Tide table" t clear everywhere .eq 1 3)
  let errors := fun name e num => get (Judgment.share name "Overall record" t e everywhere .eq num 5)
  let a ← errors "Ira" slip 1
  let b ← errors "Mo" other 1
  let symmetric := fun name e => get (Judgment.regardless name "State-specific record" t e [clear] 1 5)
  let first ← symmetric "Ira by state" slip
  let second ← symmetric "Mo by state" other
  let most : Threshold := ⟨.ge,3,4⟩
  let check := fun js seen expected verdict => do
    let bounds ← get (range t js clear seen)
    expect (span bounds == expected && bounds.aside.isEmpty &&
      (← get (most.ask t js clear seen)).kind == verdict) s!"scout assumptions, expected {expected}"
  check [tide,a,b] ira "5/8 to 1" .open
  check [tide,a,b] both "0 to 1" .open
  check (tide :: first ++ second) ira "2/3" .never
  check (tide :: first ++ second) both "3/5 to 1" .open
  -- With an overall error rate, the false positive rate alone now decides.
  let blocked : Event t := fun r => !clear r
  let cutoff ← get (most.elicit t [tide,a] clear ira ira blocked)
  expect (cutoff.map (·.cutoff) == some ⟨.le,1,10⟩) "discover the false positive cutoff"
  let atCut ← get (Judgment.share "on the line" "Scenario" t ira blocked .eq 1 10)
  check [tide,a,atCut] ira "3/4" .always
  let high ← get (Judgment.share "above the line" "Scenario" t ira blocked .ge 11 100)
  expect ((← get (most.ask t [tide,a,high] clear ira)).kind == .never) "too many false positives"
  -- These two conditional rates can move independently. A question about
  -- just one does not suffice for corroboration.
  expect ((← get (most.elicit t (tide :: first ++ second) clear both both blocked)).isNone)
    "a joint false positive rate alone cannot decide"
  let some pair ← get (most.counterexample t (tide :: first ++ second) clear both both blocked)
    | throw (IO.userError "missing counterexample for the joint false positive rate")
  let shared ← get (portion t pair.yes both blocked)
  expect (shared == (← get (portion t pair.no both blocked)) &&
    (← get (most.holds t pair.yes clear both)) && !(← get (most.holds t pair.no clear both)))
    "inclusive counterexample replay"
  let leave ← get (portion t pair.yes clear both)
  let stay ← get (portion t pair.no clear both)
  IO.println s!"Counterexample · both positive on {frac shared} of blocked days allows {frac leave} and {frac stay}"
  expect ((← get (most.counterexample t [tide,a] clear ira ira blocked)).isNone &&
    (← get (most.counterexample t [tide,a] clear ira clear (fun _ => false))).isNone)
    "no counterexample for a valid cutoff or an impossible denominator"
  -- Two attained endpoints give different decisions at exactly the same
  -- joint false positive rate. Even an exact answer cannot distinguish them.
  let common ← get (Judgment.share "both on blocked days" "Scenario" t both blocked .eq 3 25)
  let fixed := tide :: common :: first ++ second
  check fixed both "5/7 to 10/13" .open
  let clearRate ← get (most.elicit t fixed clear both both clear)
  expect (clearRate.map (·.cutoff) == some ⟨.ge,18,25⟩) "the remaining rate decides after fixing one"
  let rates : List (Offer t) := [⟨"r","Blocked days",1,both,blocked⟩,⟨"q","Clear days",2,both,clear⟩]
  logs t clear ira mo (tide :: first ++ second)
  corroboration t clear both blocked (tide :: first ++ second)
  expect ((← get (most.elicit t [tide,a] clear ira clear (fun _ => false))).isNone)
    "an undefined share cannot be proposed"
  IO.println "Elicitation · one clear note suffices exactly when at most 1/10 of blocked days get one"
  let certain ← errors "Ira perfect" slip 0
  let flawless ← errors "Mo perfect" other 0
  let opposed : Event t := fun r => ira r && !mo r
  rejects (range t [tide,certain,flawless] clear opposed) "positive weight"
  rejects (most.ask t [tide,certain,flawless] clear opposed) "positive weight"
  rejects (most.review t [tide,certain,flawless] clear opposed rates) "positive weight"
  let alternative ← get (range t [tide,certain,flawless] clear opposed .suppose)
  expect (span alternative == "0 to 1" && alternative.aside == [tide.label,certain.label,flawless.label])
    "supposing a disagreement between perfect scouts"
  IO.println ("Accuracy · overall 4/5 gives 5/8 to 1 after one positive note and 0 to 1 after two" ++
    " · 4/5 in each state gives 2/3 and 3/5 to 1 with dependence left open")
  -- Independent choice to copy with probability k/4. The private errors
  -- and the gate are independent of each other and of that choice.
  let copying ← load (folder ++ "copying.law")
  let u ← get (Table.read copying ["clear","slipIra","slipMo","copy"] [finding "clear",cell "agreeClear"])
  let gate ← get (u.event (finding "clear"))
  let agree ← get (u.event (cell "agreeClear"))
  for k in [0:5] do
    let weights ← get (u.weigh ⟨[⟨"clear",1,2,"Tide table"⟩,⟨"slipIra",1,4,"Ira by state"⟩,
      ⟨"slipMo",1,4,"Mo by state"⟩,⟨"copy",k,4-k,"Copying scenario"⟩],
      "Independent copy choice, gate and private errors"⟩)
    let (num,den) ← get (portion u weights gate agree)
    expect (num * (18 + 3*k) == den * (16 + k) &&
      (← get (most.holds u weights gate agree)) == decide (k ≤ 2)) "partial copying"
  IO.println "Copying · at 0, 1/4, 1/2, 3/4 and 1 the shares are 8/9, 17/21, 3/4, 19/27 and 2/3"

/-- An answer nobody has recorded is one more unknown, shared wherever
    the rules read it. Nothing has to be divided. -/
private def unsettled : IO Unit := do
  let m ← load (folder ++ "pilot.law")
  let t ← get (Table.read m ["deep"] [cell "deep",cell "pilot",cell "available",cell "blocked"])
  let deep ← get (t.event (cell "deep"))
  let pilot ← get (t.event (cell "pilot"))
  let available ← get (t.event (cell "available"))
  let blocked ← get (t.event (cell "blocked"))
  let share := fun label source event within op num den =>
    get (Judgment.share label source t event within op num den)
  let tide ← share "deep two days in three" "Tide table" deep everywhere .eq 2 3
  let alone ← get (range t [tide] available everywhere)
  let stopped ← get (range t [tide] blocked everywhere)
  expect (span alone == "0 to 2/3" && span stopped == "0 to 2/3") "an unrecorded roster"
  -- Both rules read the same missing answer, so the two results are tied to each other.
  let either ← get (range t [tide] (fun r => available r || blocked r) everywhere)
  expect (span either == "2/3") "one or the other"
  expect ((← kind t [tide] ⟨.le,0,1⟩ (fun r => available r && blocked r) everywhere) == .always) "never both"
  expect ((← kind t [tide] half available everywhere) == .open) "open without the roster"
  rejects (t.weigh ⟨[⟨"deep",2,1,"Tide table"⟩],""⟩) "awaiting pilot() — only a named finding takes a weight"
  -- A judgment about the missing answer narrows the range.
  let roster ← share "a pilot is on duty nine days in ten" "Harbour office" pilot everywhere .ge 9 10
  let narrowed ← get (range t [tide,roster] available everywhere)
  expect (span narrowed == "17/30 to 2/3" && (← kind t [tide,roster] half available everywhere) == .always)
    "a roster judgment"
  expect ((← reasons t [tide,roster] half available everywhere) == [tide.label,roster.label]) "both are needed"
  let onDeep ← share "a pilot is on duty nine deep days in ten" "Harbour office" pilot deep .ge 9 10
  let tied ← get (range t [tide,onDeep] available everywhere)
  expect (span tied == "3/5 to 2/3" && (← kind t [tide,onDeep] half available everywhere) == .always)
    "a roster judgment about deep days"
  -- An answer outside the book's coverage is one more unknown of the same kind.
  let mandate ← load "books/mandate.law"
  let review ← get (Table.read mandate ["reinstated"] [cell "review" ["Thu"]])
  let thursday ← get (review.event (cell "review" ["Thu"]))
  expect (review.n == 2 && span (← get (range review [] thursday everywhere)) == "0 to 1") "an outside answer"
  IO.println (s!"Unsettled · with the roster unrecorded, available is {span alone} and blocked is {span stopped}" ++
    s!" · one or the other is exactly {span either} and never both" ++
    s!" · a pilot on duty nine days in ten gives {span narrowed} · nine deep days in ten gives {span tied}")

/-- With no judgment at all, every weighting is allowed. The kernel's own
    questions across records are then questions about shares. -/
private def quantifiers : IO Unit := do
  let m ← load "books/inquiry.law"
  let districts := ["East","West"]
  let decisions := ["grant","refuse"]
  let plain := ["district","east","west","eligible","adaptive","fixed"].map fun name => Law.Atom.mk name []
  let derived := plain ++ decisions.map (fun a => Law.Atom.mk "correct" [a]) ++
    districts.map (fun d => Law.Atom.mk "extract" [d]) ++
    districts.flatMap fun d => decisions.map fun a => Law.Atom.mk "safe" [d,a]
  let t ← get (Table.read m ["livesEast","eastEntry","westEntry"] (derived.map Law.Wire.cell))
  let findings := ["livesEast","eastEntry","westEntry"]
  let mut asked := 0
  for atom in derived do
    let event ← get (t.event (.cell atom))
    let all := (← kind t [] ⟨.ge,1,1⟩ event everywhere) == .always
    let any := (← kind t [] ⟨.gt,0,1⟩ event everywhere) != .never
    expect ((← get (m.ask atom {hide := findings})) == .result all) s!"every record, {atom}"
    expect ((← get (m.ask atom {someOf := findings})) == .result any) s!"some record, {atom}"
    asked := asked + 2
  -- A decision is safe after two reports when it is correct in every
  -- record with the same replies. That is a share of 1 among them.
  let report ← get (t.event (cell "district"))
  let mut matched := 0
  for d in districts do
    let extract ← get (t.event (cell "extract" [d]))
    for a in decisions do
      let correct ← get (t.event (cell "correct" [a]))
      let safe ← get (t.event (cell "safe" [d,a]))
      for r in t.indices do
        let alike : Event t := fun s => report s == report r && extract s == extract r
        expect (safe r == ((← kind t [] ⟨.ge,1,1⟩ correct alike) == .always)) s!"safe({d},{a})"
        matched := matched + 1
  IO.println (s!"Quantifiers · with no judgment, every record is share 1 always and some record is share above 0 possible," ++
    s!" as the kernel answers on {asked} questions · safe after matching reports is share 1 among them on {matched}")

private def alike [BEq α] (a b : List α) : Bool := a.length == b.length && a.all b.contains && b.all a.contains

/-- Which act meets a standard of proof, and how many reports that takes. -/
private def decisions : IO Unit := do
  let m ← load "books/inquiry.law"
  let names := ["east","west","district"]
  let grant := cell "correct" ["grant"]
  let refuse := cell "correct" ["refuse"]
  let t ← get (Table.read m ["livesEast","eastEntry","westEntry"] ([grant,refuse] ++ names.map (cell ·)))
  let acts : List (Act t) := [("grant",← get (t.event grant)),("refuse",← get (t.event refuse))]
  let menu : List (Report t) ← names.mapM fun name => do return (name,[← get (t.event (cell name))])
  let sure : Threshold := ⟨.ge,1,1⟩
  -- With no judgment and a share of 1 these are the kernel's own plan and inquiry.
  let mut rows := 0
  for mask in List.range 8 do
    let chosen := names.zipIdx.filterMap fun (x,i) => if mask.testBit i then some x else none
    let reports := menu.filter fun r => chosen.contains r.1
    let p ← get (Law.Choice.prepare m "correct" chosen)
    let mine ← get (plan sure t [] acts reports)
    let ours := mine.map fun row => ((row.seen.filter (·.2 == [true])).map (·.1),row.met)
    let theirs := p.plan.map fun row => (row.signal.map (·.name),row.actions.map fun x => x.args.headD "")
    expect (alike (ours.map fun (x,y) => (x.mergeSort,y.mergeSort))
      (theirs.map fun (x,y) => (x.mergeSort,y.mergeSort))) s!"the plan after {chosen}"
    let found ← get (inquire sure t [] acts reports)
    expect (found.map (·.1) == (← get p.inquire).map (·.1)) s!"the shortest inquiry over {chosen}"
    if let some (depth,tree) := found then
      expect (← get (tree.valid depth sure t [] acts reports)) "an inquiry failed its replay"
    rows := rows + mine.length
    -- An act that is wrong in some record with the same replies is open, and
    -- one that is wrong in all of them is neither met nor open.
    expect (mask != 7 || mine.all fun row => row.met.length == 1 && row.undecided.isEmpty)
      "every reply read leaves one act and nothing open"
    expect (mask != 0 || mine.map (fun row => (row.met,row.undecided)) == [([],["grant","refuse"])])
      "nothing read leaves both acts open"
  -- A tree is accepted only if every act it offers meets the standard where it is offered.
  let both := fun (a b : String) => Inquiry.ask "district" [([true],.act [a]),([false],.act [b])]
  let full := Inquiry.ask "district" [
    ([true],.ask "east" [([true],.act ["grant"]),([false],.act ["refuse"])]),
    ([false],.ask "west" [([true],.act ["grant"]),([false],.act ["refuse"])])]
  expect (← get (full.valid 2 sure t [] acts menu)) "the two-step inquiry"
  expect (!(← get (full.valid 1 sure t [] acts menu))) "a tree deeper than claimed"
  expect (!(← get ((Inquiry.act ["grant"]).valid 0 sure t [] acts menu))) "an act offered with nothing read"
  expect (!(← get ((both "grant" "refuse").valid 1 sure t [] acts menu))) "an act offered too early"
  expect (!(← get ((Inquiry.ask "district" [([true],.act ["grant"])]).valid 1 sure t [] acts menu)))
    "a reply with no branch"
  let duplicate : List (Report t) := [("east",[everywhere])] ++ menu
  let sameName := acts ++ [("grant",← get (t.event refuse))]
  rejects (plan sure t [] acts duplicate) "duplicate report"
  rejects (inquire sure t [] acts duplicate) "duplicate report"
  rejects (full.valid 2 sure t [] acts duplicate) "duplicate report"
  expect ((full.run duplicate ⟨0⟩ 2).isNone) "ambiguous replay"
  rejects (plan sure t [] sameName menu) "duplicate act"
  rejects (inquire sure t [] sameName menu) "duplicate act"
  rejects (full.valid 2 sure t [] sameName menu) "duplicate act"
  -- The standard decides how much has to be asked.
  let district ← get (t.event (cell "district"))
  let east ← get (t.event (cell "east"))
  let west ← get (t.event (cell "west"))
  -- A certain district makes the Western branch unreachable. Omitting it
  -- is valid only under this judgment.
  let onlyEast ← get (Judgment.share "only East" "Census" t district everywhere .eq 1 1)
  let eastOnly := Inquiry.ask "district" [
    ([true],.ask "east" [([true],.act ["grant"]),([false],.act ["refuse"])])]
  let restricted ← get (plan sure t [onlyEast] acts menu)
  expect (restricted.length == 4 && (← get (eastOnly.valid 2 sure t [onlyEast] acts menu)) &&
    !(← get (eastOnly.valid 2 sure t [] acts menu))) "replay must use exactly the possible replies"
  let some (depth,tree) ← get (inquire sure t [onlyEast] acts menu) | throw (IO.userError "no Eastern inquiry")
  expect (depth == 1 && tree.first == "east") "an unreachable district adds no request"
  let residents ← get (Judgment.regardless "nine applicants in ten live in the East" "Census"
    t district [east,west] 9 10)
  let entries ← get (Judgment.share "eight Eastern entries in ten are clear" "Register office"
    t east everywhere .ge 8 10)
  let strong : Threshold := ⟨.ge,9,10⟩
  let asked := fun (h : Threshold) (js : List (Judgment t)) => do
    let some (depth,tree) ← get (inquire h t js acts menu) | throw (IO.userError "no inquiry")
    expect (← get (tree.valid depth h t js acts menu)) "an inquiry failed its replay"
    return (depth,tree.first)
  expect ((← asked sure []) == (2,"district") && (← asked sure residents) == (2,"district"))
    "certainty asks twice"
  expect ((← asked strong residents) == (1,"east") && (← asked half residents) == (1,"east"))
    "the census saves a request"
  expect ((← asked half (residents ++ [entries])) == (0,"grant") &&
    (← asked strong (residents ++ [entries])) == (1,"east")) "the register office saves the other"
  -- Reading only the Eastern register meets 9/10 after either reply. The
  -- judgments say nothing about how it does for a Western resident.
  let grants ← get (t.event grant)
  let refuses ← get (t.event refuse)
  let rule : Event t := fun r => if east r then grants r else refuses r
  let whole ← get (range t residents rule everywhere)
  let western ← get (range t residents rule fun r => !district r)
  let eastern ← get (range t residents rule district)
  expect (span whole == "9/10 to 1" && span western == "0 to 1" && span eastern == "1")
    "who bears the errors"
  IO.println (s!"Decisions · at certainty with no judgment the plan and the shortest inquiry are the kernel's" ++
    s!" on 8 report menus and {rows} observations · certainty asks twice, starting with the district" ++
    " · nine in ten living East brings a standard of 9/10 down to one request, the Eastern register" ++
    " · with eight clear Eastern entries in ten, more likely than not needs none" ++
    s!" · the one-request rule is right for {span whole} of applicants, for {span eastern} of Eastern residents" ++
    s!" and for {span western} of Western ones")
  -- A report can unsettle what was settled.
  let r ← load (folder ++ "release.law")
  let u ← get (Table.read r ["released","knew"] [finding "released",finding "knew"])
  let released ← get (u.event (finding "released"))
  let knew ← get (u.event (finding "knew"))
  let findings : List (Act u) := [("find a release",released),("find none",fun x => !released x)]
  let question : List (Report u) := [("what he knew",[knew])]
  let ledger ← get (Judgment.share "release three in five" "Ledger entry" u released everywhere .eq 3 5)
  let clerk ← get (Judgment.share "knowledge three in five" "Clerk's assessment" u knew everywhere .eq 3 5)
  let before ← get (plan half u [ledger,clerk] findings [])
  let after ← get (plan half u [ledger,clerk] findings question)
  expect (before.map (·.met) == [["find a release"]]) "settled without asking"
  expect (after.length == 2 && after.all fun row => row.met.isEmpty && row.undecided.length == 2)
    "open after either reply"
  let some (depth,tree) ← get (inquire half u [ledger,clerk] findings question)
    | throw (IO.userError "no inquiry")
  expect (depth == 0 && tree.first == "find a release") "the shortest inquiry asks nothing"
  -- Once the release is stated to be unrelated to what he knew, the reply changes nothing.
  let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
    u released [knew] 3 5)
  let steady ← get (plan half u (clerk :: same) findings question)
  expect (steady.length == 2 && steady.all fun row => row.met == ["find a release"] && row.undecided.isEmpty)
    "settled after either reply"
  IO.println ("Asking · a release is found without asking · after asking what he knew, neither finding" ++
    " meets the standard whatever the reply · stated as unrelated to what he knew, the finding survives the question")

private def elements (k : Nat) : String :=
  let names := (List.range k).map fun j => s!"e{j + 1}"
  String.intercalate "\n" (names.flatMap (fun e => [s!"input {e}()",s!"vary {e}() = {e}"]) ++
    ["define claim()","  under \"Every element\" if " ++ String.intercalate " and " (names.map (· ++ "()"))])

/-- With a of six records in A and b in B the overlap runs from
    max(0,a+b-6) to min(a,b). Both extremes and the tie at three are
    integral, so counting six records suffices for every comparison here. -/
private def menuSweep : IO Unit := do
  let mut settled := 0
  let mut selected := 0
  for renamed in [false,true] do
    let (x,y) := if renamed then ("red","blue") else ("e1","e2")
    let m ← get (parse (((elements 2).replace "e1" x).replace "e2" y))
    let events := if renamed then [cell "claim",finding y,finding x,finding y]
      else [finding x,finding y,cell "claim"]
    let t ← get (Table.read m [x,y] events)
    let first ← get (t.event (finding x))
    let second ← get (t.event (finding y))
    let claim ← get (t.event (cell "claim"))
    for a in [0:7] do
      for b in [0:7] do
        let ja ← get (Judgment.share x "Register A" t first everywhere .eq a 6)
        let jb ← get (Judgment.share y "Register B" t second everywhere .eq b 6)
        let menu : List (Offer t) := [
          ⟨"same","Copy",0,(fun r => second r && first r),everywhere⟩,
          ⟨"marginal","Register B",0,second,everywhere⟩,
          ⟨"A given B","Audit B",b,first,second⟩,
          ⟨"no B given A","Audit A",a,(fun r => !second r),first⟩]
        for (op,reverse) in [(Law.Comparison.gt,.lt),(.ge,.le),(.lt,.gt),(.le,.ge)] do
          let h : Threshold := ⟨op,1,2⟩
          let low := op.test (a+b-6 : Nat) 3
          let high := op.test (min a b) 3
          let result ← get (h.review t [ja,jb] claim everywhere menu)
          if low == high then
            let .settled reply := result | throw (IO.userError "a settled case triggered a question")
            expect (reply.kind == (if low then Kind.always else Kind.never)) "wrong endpoint decision"
            settled := settled + 1
          else
            let (name,cost,sign,num) := if b ≤ a then ("A given B",b,op,3)
              else ("no B given A",a,reverse,a-3)
            let g := Nat.gcd num cost
            expect (chosen result == some (name,cost,⟨sign,num/g,cost/g⟩))
              s!"wrong price, sign or tie for {a} and {b} of six"
            selected := selected + 1
  IO.println s!"Menu sweep · {settled} settled, {selected} checked minima · four comparisons, renamed and repeated events"

/-- How far separate shares for each element carry a claim that needs all
    of them, whatever the elements have to do with each other. -/
private def conjunctions : IO Unit := do
  let whole := fun (k num den : Nat) => do
    let m ← get (parse (elements k))
    let names := (List.range k).map fun j => s!"e{j + 1}"
    let t ← get (Table.read m names (cell "claim" :: names.map finding))
    expect (t.n == 2 ^ k) "one pattern for each combination of elements"
    let claim ← get (t.event (cell "claim"))
    let js ← names.mapM fun e => do
      get (Judgment.share e "Supposed" t (← get (t.event (finding e))) everywhere .ge num den)
    let low := (← get (range t js claim everywhere)).lower
    -- Each element can fail in its own part of the weight, and no more.
    expect (low.num * den == (den - k * (den - num)) * low.den) "the least share of a conjunction"
    return (low.text,← kind t js ⟨.ge,1,2⟩ claim everywhere)
  let found ← [(2,3,5),(3,4,5),(4,4,5),(4,9,10)].mapM fun (k,num,den) => whole k num den
  expect (found.map Prod.fst == ["1/5","2/5","1/5","3/5"]) "conjunction bounds"
  let enough ← [(2,3,4),(3,5,6),(4,7,8)].mapM fun (k,num,den) => whole k num den
  let short ← [(2,7,10),(3,4,5),(4,6,7)].mapM fun (k,num,den) => whole k num den
  expect (enough.all (· == ("1/2",.always)) && short.all (·.2 == .open)) "share needed for each element"
  IO.println ("Conjunction · four elements at 4/5 each guarantee the claim only 1/5" ++
    " · half is guaranteed from 3/4, 5/6 and 7/8 each for two, three and four elements")

private def choose : Nat → Nat → Nat
  | _, 0 => 1
  | 0, _ + 1 => 0
  | t + 1, k + 1 => choose t k + choose t (k + 1)

/-- The search has one unknown for each pattern of answers to the events
    a question names, however many records lie behind them. -/
private def crowd : IO Unit := do
  let m ← load (folder ++ "crowd.law")
  let t ← get (Table.read m ("clear" :: (List.range 10).map fun i => s!"slip{i}") [cell "passable",cell "most"])
  expect (t.parameters.length == 11 && t.rows.length == 2048 && t.n == 4) "records and patterns"
  let deep ← get (t.event (cell "passable"))
  let most ← get (t.event (cell "most"))
  let odds : Separate := ⟨Odds.mk "clear" 1 2 "Tide table" ::
    (List.range 10).map fun i => Odds.mk s!"slip{i}" 1 4 "One error in five in each gate state","The slips are independent of the gate and of each other"⟩
  let w ← get (t.weigh odds)
  let exact ← get (portion t w deep most)
  -- Six or more of ten notes are right, or six or more are wrong.
  let right := ((List.range 5).map fun j => choose 10 (j + 6) * 4 ^ (j + 6)).sum
  let wrong := 2 * ((List.range 5).map fun j => choose 10 (j + 6) * 4 ^ (4 - j)).sum
  expect (exact.1 * (right + wrong) == right * exact.2) "the share by counting"
  -- Judgments about the two events alone, with nothing said of any scout.
  let share := fun label source event within op num den =>
    get (Judgment.share label source t event within op num den)
  let tide ← share "deep one day in three" "Tide table" deep everywhere .eq 1 3
  let sound ← share "most are right about a clear gate nine times in ten" "Convoy log" most deep .ge 9 10
  let fooled ← share "most are wrong about a blocked gate once in ten at most" "Convoy log"
    most (fun r => !deep r) .le 1 10
  let band ← get (range t [tide,sound,fooled] deep most)
  expect (span band == "9/11 to 1" && band.lower.num * exact.2 ≤ exact.1 * band.lower.den) "the band holds the exact share"
  expect ((← kind t [tide,sound,fooled] ⟨.ge,3,4⟩ deep most) == .always) "the convoy leaves"
  IO.println (s!"Size · {t.parameters.length} findings and {t.rows.length} records make {t.n} patterns for two events" ++
    s!" · most of ten notes give {span band} from three judgments, and {exact.1}/{exact.2} from separate weights")

private def refusals : IO Unit := do
  let m ← load (folder ++ "release.law")
  let t ← get (Table.read m ["released","knew"] [finding "released",cell "liable"])
  rejects (t.event (finding "knew")) "?knew was not read with the other events"
  rejects (Table.read m ["released","knew"] [cell "typo"]) "missing typo()"
  let full ← get (Table.read m ["released","knew"] [finding "released",finding "knew",cell "liable"])
  rejects (Judgment.share "x" "Clerk" full everywhere everywhere .gt 1 2) "at least, at most or exactly"
  rejects (Judgment.share "x" "Clerk" full everywhere everywhere .ge 1 0) "positive denominator"
  let unsourced : Judgment full := ⟨"hunch","",[[1,0,0,0]],[1,1,1,1]⟩
  rejects (half.problem full [unsourced] everywhere everywhere) "needs a source"
  rejects ((Threshold.mk .eq 1 2).problem full [] everywhere everywhere) "at least or at most"
  rejects (half.ask full [] everywhere fun _ => false) "no record satisfies"
  -- A certificate that does not add up is refused whoever proposes it.
  let p ← get (half.problem full [] (·.val == 0) everywhere)
  expect ((p.question.always? ⟨1,1,[]⟩ [1,0,0,0]).isNone && (p.question.open? [1,0,0,0] [1,0,0,0]).isNone)
    "a false certificate was accepted"
  -- The three certificates are all arithmetically valid. With no admitted
  -- witness only incoherence is a valid finding.
  let impossible : Problem := ⟨1,[[-1]],[1],[1],false⟩
  let q := impossible.question
  expect ((q.always? ⟨1,0,[]⟩ [1]).isNone && (q.never? ⟨1,1,[2]⟩ [1]).isNone &&
    (q.incoherent? ⟨1,0,[1]⟩).isSome && (← get impossible.kind) == .incoherent)
    "an infeasible question cannot have a decisive answer"
  rejects (half.ask full [{unsourced with source := "Test", forms := [[1,0]]}] everywhere everywhere)
    "one coefficient per pattern"
  rejects (range full [unsourced] everywhere everywhere) "needs a source"
  rejects (range full [] everywhere (fun _ => false) .suppose) "no record satisfies"
  -- Weights that would be multiplied without anyone having said they may be.
  let ledger := Odds.mk "released" 3 2 "Ledger entry"
  let clerk := Odds.mk "knew" 3 2 "Clerk's assessment"
  rejects (full.weigh ⟨[ledger],""⟩) "knew — no weight was stated"
  rejects (full.weigh ⟨[ledger,{clerk with source := ""}],"Separate"⟩) "knew — a weight needs a source"
  rejects (full.weigh ⟨[ledger,clerk],""⟩) "needs a source for treating the findings as unrelated"
  rejects (full.weigh ⟨[ledger,ledger,clerk],"Separate"⟩) "weighed twice"
  rejects (full.weigh ⟨[ledger,{clerk with yes := 0, no := 0}],"Separate"⟩) "positive total"
  -- Exactly one depot called. Separate weights for the three calls cannot all keep their shares.
  let dispatch ← load "books/dispatch.law"
  let d ← get (Table.read dispatch ["north","east","west"] [cell "deliver" ["North"],cell "deliver" ["West"]])
  let calls : Separate := ⟨["north","east","west"].map fun x => Odds.mk x 1 1 "Call log","Separate depots"⟩
  rejects (d.weigh calls) "the assumptions exclude some combinations"
  let north ← get (Judgment.share "north called half the time" "Call log" d
    (← get (d.event (cell "deliver" ["North"]))) everywhere .eq 1 2)
  expect (d.rows.length == 3 &&
    span (← get (range d [north] (← get (d.event (cell "deliver" ["West"]))) everywhere)) == "0 to 1/2")
    "judgments on admitted records"
  -- The kernel's own limit passes through.
  let wide ← get (parse (elements 17))
  rejects (Table.read wide [] [cell "claim"]) "enumeration limit is 16"
  IO.println ("Refused · event not read with the others, unknown result, open bound as a judgment, zero denominator," ++
    " unsourced judgment, empty observation, false certificate, missing weight, unsourced weight," ++
    " unstated independence, repeated weight, weight on a provision or an unrecorded answer," ++
    " separate weights under an assumption, seventeen findings")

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
  -- The generated forms need tables of three, four and five patterns.
  let three ← get (Table.read (← load "books/dispatch.law") ["north","east","west"] [cell "deliver" ["North"],cell "deliver" ["West"]])
  let four ← get (Table.read (← load (folder ++ "release.law")) ["released","knew"] [finding "knew",finding "released"])
  let names := ["e1","e2","e3"]
  let m ← get (parse (elements 3 ++ "\nassume not e3() or (e1() and e2())"))
  let five ← get (Table.read m names (names.map finding))
  let mut seed := 20261216
  let mut seen := [0,0,0,0]
  let mut ranges := 0
  let mut depths := [0,0,0]
  for round in [0:600] do
    let t := [three,four,five].getD (round % 3) three
    let n := t.n
    expect (n == 3 + round % 3) "generated problem size"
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
    -- The same statements as judgments, each about some of the records.
    let mut js : List (Judgment t) := []
    for (form,i) in statements.zipIdx do
      let (mask,s) := draw seed n 1
      seed := s
      let within := if mask.all (· ≤ 0) then List.replicate n 1 else mask.map fun x => if x > 0 then 1 else 0
      js := js ++ [⟨toString i,"Generated",[form],within⟩]
    let stand ← get (standing t js)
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
  statute
  readings
  passage
  reliability
  unsettled
  quantifiers
  decisions
  conjunctions
  menuSweep
  crowd
  refusals
  sweep
