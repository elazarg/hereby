import Weights.Records
import Weights.Decide
import Weights.Meaning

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

private def span (r : Limit × Limit) : String :=
  if r.1.text == r.2.text then r.1.text else r.1.text ++ " to " ++ r.2.text

private def frac (p : Nat × Nat) : String :=
  if p.2 == 1 then toString p.1 else s!"{p.1}/{p.2}"

private def folder := "experiments/confidence/"

private def parse (src : String) : Except String Law.Model := (Law.Text.read src).bind Law.Book.build

private def load (path : String) : IO Law.Model := do get (parse (← IO.FS.readFile path))

private def everywhere : Event := fun _ => true

private def kind (n : Nat) (js : List Judgment) (h : Threshold) (event within : Event) : IO Kind := do
  get (← get (h.problem n js event within)).kind

private def reasons (n : Nat) (js : List Judgment) (h : Threshold) (event within : Event) :
    IO (List String) := do
  get ((← get (h.problem n js event within)).reasons js)

private def half : Threshold := ⟨.gt,1,2⟩

/-- Every condition the judgments speak of can carry weight. -/
private def outright (n : Nat) (lists : List (List Judgment)) : IO Unit := do
  for js in lists do
    let found ← get (standing n js)
    expect (found.layers.length == 1 && found.clash.isEmpty) "a list with a dead condition"

private def release : IO Unit := do
  let m ← load (folder ++ "release.law")
  let t ← get (Table.read m [finding "released",finding "knew",cell "liable"])
  let n := t.n
  expect (n == 4 && t.rows.length == 4) "four records, each its own pattern"
  let released ← get (t.event (finding "released"))
  let knew ← get (t.event (finding "knew"))
  let liable ← get (t.event (cell "liable"))
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  -- Weights for both, release only, knowledge only and neither.
  let table := fun (both alone aware neither : Nat) => (List.range n).map fun r =>
    if released r && knew r then both else if released r then alone else if knew r then aware else neither
  -- Two shares and nothing about how they go together.
  let ledger ← share "release three in five" "Ledger entry" released everywhere .eq 3 5
  let clerk ← share "knowledge three in five" "Clerk's assessment" knew everywhere .eq 3 5
  let loose ← get (range n [ledger,clerk] liable everywhere)
  expect (span loose == "1/5 to 3/5") "bounds from two shares"
  expect (loose.1.attained == table 1 2 2 0 && loose.2.attained == table 3 0 0 2) "extreme tables"
  expect ((← kind n [ledger,clerk] half liable everywhere) == .open &&
    (← get (half.ask n [ledger,clerk] liable everywhere)) == ⟨.open,[],[]⟩) "two shares leave it open"
  -- High enough shares settle the claim with no judgment about dependence.
  let sure ← share "release nine in ten" "Ledger entry" released everywhere .ge 9 10
  let known ← share "knowledge nine in ten" "Clerk's assessment" knew everywhere .ge 9 10
  let tight ← get (range n [sure,known] liable everywhere)
  expect (span tight == "4/5 to 1") "bounds from high shares"
  expect ((← kind n [sure,known] half liable everywhere) == .always) "high shares settle it"
  expect ((← reasons n [sure,known] half liable everywhere) ==
    ["release nine in ten","knowledge nine in ten"]) "both judgments are needed"
  -- One conditional judgment does the work the missing table would have done.
  let linked ← share "knowledge given release nine in ten" "Clerk, on a keeper who released"
    knew released .ge 9 10
  let joined ← get (range n [ledger,clerk,linked] liable everywhere)
  expect (span joined == "27/50 to 3/5") "bounds with a conditional"
  expect ((← kind n [ledger,clerk,linked] half liable everywhere) == .always) "a conditional settles it"
  expect ((← reasons n [ledger,clerk,linked] half liable everywhere) ==
    ["release three in five","knowledge given release nine in ten"]) "the separate assessment is spare"
  IO.println (s!"Bounds · two shares of 3/5 leave the claim at {span loose} and open" ++
    s!" · at least 9/10 each gives {span tight} and settles it" ++
    s!" · 3/5 each with knowledge given release at least 9/10 gives {span joined}")
  -- Which further judgment would decide? Compare the two sides of the line.
  let passing ← share "claim at least half" "Supposed" liable everywhere .ge 1 2
  let failing ← share "claim at most half" "Supposed" liable everywhere .le 1 2
  let above ← get (range n [ledger,clerk,passing] knew released)
  let below ← get (range n [ledger,clerk,failing] knew released)
  expect (above.1.text == "5/6" && below.2.text == "5/6") "one deciding share"
  let doubtful ← share "knowledge given release at most four in five" "Clerk, on a keeper who released"
    knew released .le 4 5
  expect ((← kind n [ledger,clerk,doubtful] half liable everywhere) == .never) "below the deciding share"
  expect (span (← get (range n [ledger,clerk,doubtful] liable everywhere)) == "1/5 to 12/25") "bounds with doubt"
  IO.println "Next question · the claim turns on whether knowledge given release exceeds 5/6"
  -- Judgments with no numbers at all.
  let others : List Event := [fun r => released r && !knew r,fun r => !released r && knew r,
    fun r => !released r && !knew r]
  let rivals := others.map fun rival => Judgment.noLess "the claim is the likeliest account" "Judge" n liable rival
  let likeliest : Judgment :=
    ⟨"the claim is the likeliest account","Judge",rivals.flatMap (·.forms),mark n everywhere⟩
  let outweighs := Judgment.noLess "the claim is as likely as all else together" "Judge" n
    liable (fun r => !liable r)
  let ranked ← get (range n [likeliest] liable everywhere)
  expect (span ranked == "1/4 to 1") "likeliest of four"
  expect ((← kind n [likeliest] half liable everywhere) == .open) "likeliest is not likely"
  expect ((← kind n [outweighs] ⟨.ge,1,2⟩ liable everywhere) == .always) "half by comparison"
  expect ((← kind n [outweighs] half liable everywhere) == .open) "a tie is allowed"
  IO.println (s!"Comparisons · the likeliest of four accounts has {span ranked}" ++
    " · as likely as the rest together gives at least half and leaves more than half open")
  -- Judgments that cannot all stand, and the ones responsible.
  let capped ← share "release at most three in five" "Ledger entry" released everywhere .le 3 5
  let claimed ← share "liability at least seven in ten" "Judge" liable everywhere .ge 7 10
  let aside ← share "knowledge at least half" "Clerk's assessment" knew everywhere .ge 1 2
  expect ((← kind n [capped,aside,claimed] half liable everywhere) == .incoherent) "claim above its element"
  expect ((← reasons n [capped,aside,claimed] half liable everywhere) ==
    ["release at most three in five","liability at least seven in ten"]) "only the clashing pair"
  expect ((← kind n [capped,aside] half liable everywhere) == .open) "coherent without the claim"
  IO.println "Clash · release at most 3/5 and liability at least 7/10 cannot both stand · a third judgment is not blamed"
  -- Learning either answer about knowledge widens a share that was exact.
  let unaware : Event := fun r => !knew r
  let before ← get (range n [ledger,clerk] released everywhere)
  let after ← get (range n [ledger,clerk] released knew)
  let otherwise ← get (range n [ledger,clerk] released unaware)
  expect (span before == "3/5" && span after == "1/3 to 1" && span otherwise == "0 to 1") "dilation"
  IO.println (s!"Dilation · release is {span before} · {span after} if he knew · {span otherwise} if he did not")
  -- "Whether he knew makes no difference" is a judgment once the share is stated.
  let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
    n released [knew] 3 5)
  let exact ← get (range n (clerk :: same) liable everywhere)
  expect (same.length == 2 && span exact == "9/25" && exact.1.attained == table 9 6 6 4)
    "no difference, with a number"
  -- The same table from separate weights, when someone vouches for multiplying them.
  let stated : Separate := ⟨[⟨"released",3,2,"Ledger entry"⟩,⟨"knew",3,2,"Clerk's assessment"⟩],
    "The clerk never saw the ledger"⟩
  let weights ← get (t.weigh stated)
  expect (weights == table 9 6 6 4 && (← get (portion n weights liable everywhere)) == (9,25) &&
    !(← get (half.holds n weights liable everywhere))) "separate weights"
  -- With a band in place of the number the claim keeps a band.
  let band ← [(knew,"if he knew"),(unaware,"if he did not")].mapM fun (side,name) => do
    return [← share s!"release at least half {name}" "Ledger entry" released side .ge 1 2,
      ← share s!"release at most seven in ten {name}" "Ledger entry" released side .le 7 10]
  let banded ← get (range n (clerk :: band.flatten) liable everywhere)
  expect (span banded == "3/10 to 21/50") "no difference, with a band"
  IO.println (s!"Unrelated · release 3/5 whether or not he knew gives the claim exactly {span exact}," ++
    s!" as separate weights do · 1/2 to 7/10 either way gives {span banded}")
  outright n [[ledger,clerk],[sure,known],[ledger,clerk,linked],[ledger,clerk,doubtful],[likeliest],
    [outweighs],[capped,aside],clerk :: same,clerk :: band.flatten]
  -- Two judgments that contradict each other about a keeper who released.
  let likely ← share "knowledge given release at least three in five" "Clerk, on a keeper who released"
    knew released .ge 3 5
  let unlikely ← share "ignorance given release at least one in two" "Keeper's witness"
    unaware released .ge 1 2
  -- Both are allowed by a weighting with no release at all, and the claim then looks refuted.
  expect ((← kind n [likely,unlikely,aside] half liable everywhere) == .never) "what the plain check says"
  rejects (range n [likely,unlikely,aside] released everywhere) "cannot all stand"
  expect ((← get (half.ask n [likely,unlikely,aside] liable everywhere)) ==
    ⟨.incoherent,[likely.label,unlikely.label],[]⟩) "the question reports the clash"
  expect ((← get (standing n [likely,unlikely,aside])) == ⟨[[aside.label]],[likely.label,unlikely.label]⟩)
    "the contradiction is found"
  -- A finding in the alternative is not a contradiction.
  let denied ← share "no release" "Ledger entry" released everywhere .le 0 1
  expect ((← get (standing n [denied,linked])) == ⟨[[denied.label],[linked.label]],[]⟩) "two layers"
  expect ((← kind n [denied,linked] ⟨.ge,1,2⟩ knew released) == .incoherent) "a supposition ruled out"
  let alternative ← get (range n [denied,linked] knew released)
  expect ((← get (bearing n [denied,linked] released)) == [linked] && span alternative == "9/10 to 1")
    "the finding in the alternative answers"
  expect ((← get ((Threshold.mk .ge 1 2).ask n [denied,linked] knew released)) ==
    ⟨.always,[linked.label],[denied.label]⟩) "the first finding is set aside and named"
  -- The layered question changes nothing where every condition carries weight.
  expect ((← get (half.ask n [ledger,clerk,linked] liable everywhere)) ==
    ⟨.always,[ledger.label,linked.label],[]⟩) "an ordinary question"
  expect ((← get (half.ask n [capped,aside,claimed] liable everywhere)) ==
    ⟨.incoherent,[capped.label,claimed.label],[]⟩) "an ordinary clash"
  expect ((← get (bearing n [denied,aside] released)).isEmpty &&
    (← get (standing n [denied,aside])).layers.length == 1) "nothing speaks of a release"
  -- A comparison binds the share between two accounts even where neither need have weight.
  let ratio : Judgment := ⟨"the claim is nine times as likely as release without knowledge","Judge",
    [(List.range n).map fun r => if liable r then 1 else if released r then -9 else 0],mark n everywhere⟩
  expect (span (← get (range n [ratio] released everywhere)) == "0 to 1" &&
    span (← get (range n [ratio] knew released)) == "9/10 to 1") "weightings without the observation"
  IO.println ("Conditions · two opposed judgments about a keeper who released pass the plain check and refute the claim" ++
    " · the layered check names both" ++
    s!" · with no release found, knowledge supposing one is still {span alternative}")

/-- A disputed ground is a provision switch. It takes no weight. The
    share is reported for each reading of the statute. -/
private def statute : IO Unit := do
  let m ← load (folder ++ "strict.law")
  let events := [finding "released",finding "knew",cell "liable",ground "Release with knowledge" "liable"]
  let read := fun (o : Law.Options) => do
    let t ← get (Table.read m events o)
    let released ← get (t.event (finding "released"))
    let knew ← get (t.event (finding "knew"))
    let liable ← get (t.event (cell "liable"))
    let onKnowledge ← get (t.event (ground "Release with knowledge" "liable"))
    let clerk ← get (Judgment.share "knowledge three in five" "Clerk's assessment" t.n knew everywhere .eq 3 5)
    let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
      t.n released [knew] 3 5)
    let js := clerk :: same
    return (t,span (← get (range t.n js liable everywhere)),← kind t.n js half liable everywhere,
      span (← get (range t.n js onKnowledge everywhere)))
  let (_,narrow,narrowly,_) ← read {repeal := ["Strict release"]}
  let (_,strict,strictly,onKnowledge) ← read {}
  let (t,either,unsettled,stillKnowledge) ← read {vary := ["Strict release"]}
  expect (narrow == "9/25" && narrowly == .never) "knowledge required"
  expect (strict == "3/5" && strictly == .always) "release alone suffices"
  expect (onKnowledge == "9/25" && stillKnowledge == "9/25") "the share of one ground"
  expect (t.n == 5 && either == "9/25 to 3/5" && unsettled == .open) "the reading left open"
  let stated : Separate := ⟨[⟨"released",3,2,"Ledger entry"⟩,⟨"knew",3,2,"Clerk's assessment"⟩],
    "The clerk never saw the ledger"⟩
  rejects (t.weigh stated) "§Strict release — only a named finding takes a weight"
  IO.println (s!"Statute · knowledge required {narrow} and No · release alone suffices {strict} and Yes" ++
    s!" · the reading left open {either} and open · the knowledge ground alone {onKnowledge} either way")

private def passage : IO Unit := do
  let src ← IO.FS.readFile (folder ++ "passage.law")
  let m ← get (parse src)
  let copied ← get (parse (src.replace "= slipMo" "= slipIra"))
  let gate := cell "passable"
  let ira := cell "says" ["Ira"]
  let mo := cell "says" ["Mo"]
  let most : Threshold := ⟨.ge,3,4⟩
  let odds := fun (slips : List String) => Separate.mk
    (Odds.mk "clear" 1 2 "Tide table" :: slips.map fun s => Odds.mk s 1 4 "The scout's record")
    "Separate watches"
  -- Separate weights: one for the gate and one for each scout's slip.
  let t ← get (Table.read m [gate,ira,mo])
  let deep ← get (t.event gate)
  let a ← get (t.event ira)
  let b ← get (t.event mo)
  let w ← get (t.weigh (odds ["slipIra","slipMo"]))
  let prior ← get (portion t.n w deep everywhere)
  let one ← get (portion t.n w deep a)
  let two ← get (portion t.n w deep fun r => a r && b r)
  let opposed ← get (portion t.n w deep fun r => a r && !b r)
  expect (prior == (1,3) && one == (2,3) && two == (8,9) && opposed == (1,3)) "notes from separate watches"
  expect (!(← get (most.holds t.n w deep everywhere)) && !(← get (most.holds t.n w deep a)) &&
    (← get (most.holds t.n w deep fun r => a r && b r)) &&
    !(← get (most.holds t.n w deep fun r => a r && !b r))) "only two separate notes decide"
  -- Follow Ira's note whatever it says. The rule is right four times in five
  -- overall and meets the standard. When the note says clear it does not.
  let follows : Event := fun r => a r == deep r
  let overall ← get (portion t.n w follows everywhere)
  let blocked ← get (portion t.n w (fun r => !deep r) fun r => !a r)
  expect (blocked == (8,9)) "a blocked note"
  expect (overall == (4,5) && (← get (most.holds t.n w follows everywhere)) &&
    !(← get (most.holds t.n w deep a)) &&
    (← get (most.holds t.n w (fun r => !deep r) fun r => !a r))) "a rule judged overall and note by note"
  -- Mo copies Ira: one slip stands behind both notes. The book says so, and no table is needed.
  let e ← get (Table.read copied [gate,ira,mo])
  let deepE ← get (e.event gate)
  let aE ← get (e.event ira)
  let bE ← get (e.event mo)
  rejects (e.weigh (odds ["slipIra","slipMo"])) "slipMo — none of these events depends on it"
  let v ← get (e.weigh (odds ["slipIra"]))
  let repeated ← get (portion e.n v deepE fun r => aE r && bE r)
  expect (repeated == (2,3) && !(← get (most.holds e.n v deepE fun r => aE r && bE r))) "a repeated note"
  rejects (portion e.n v deepE fun r => aE r && !bE r) "no record with weight satisfies"
  IO.println (s!"Passage · prior {frac prior} · one note {frac one} · two notes from separate watches {frac two}" ++
    s!" · a repeated note {frac repeated} · opposed notes {frac opposed}")
  IO.println (s!"Procedure · following Ira's note is right {frac overall} of the time overall" ++
    s!", {frac one} of the time when the note says clear and {frac blocked} when it says blocked")
  -- Ira's record says how often a note is right. It says nothing about the gate.
  let j ← get (Table.read m [finding "clear",finding "slipIra",ira])
  let n := j.n
  let deep ← get (j.event (finding "clear"))
  let slip ← get (j.event (finding "slipIra"))
  let said ← get (j.event ira)
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  let record ← get (Judgment.regardless "Ira's notes are wrong one time in five" "Ira's record"
    n slip [deep] 1 5)
  let bare ← get (range n record deep said)
  expect (span bare == "0 to 1" && (← kind n record most deep said) == .open) "no prior, no answer"
  let floor ← share "deep at least one day in five" "Tide table" deep everywhere .ge 1 5
  let ceiling ← share "deep at most one day in two" "Tide table" deep everywhere .le 1 2
  let ranged ← get (range n (record ++ [floor,ceiling]) deep said)
  expect (span ranged == "1/2 to 4/5" && (← kind n (record ++ [floor,ceiling]) most deep said) == .open)
    "a prior range gives a posterior range"
  -- The prior at which the note becomes enough.
  let enough ← share "deep given the note at least three in four" "Supposed" deep said .ge 3 4
  let short ← share "deep given the note at most three in four" "Supposed" deep said .le 3 4
  let lowest ← get (range n (record ++ [enough]) deep everywhere)
  let highest ← get (range n (record ++ [short]) deep everywhere)
  expect (lowest.1.text == "3/7" && highest.2.text == "3/7") "deciding prior"
  let often ← share "deep at least three days in seven" "Tide table" deep everywhere .ge 3 7
  let seldom ← share "deep at most two days in five" "Tide table" deep everywhere .le 2 5
  expect ((← kind n (record ++ [often]) most deep said) == .always) "prior above the line"
  expect ((← reasons n (record ++ [often]) most deep said) ==
    ["Ira's notes are wrong one time in five",often.label]) "record and prior together"
  expect ((← kind n (record ++ [seldom]) most deep said) == .never) "prior below the line"
  outright n [record,record ++ [floor,ceiling],record ++ [often],record ++ [seldom]]
  expect (span (← get (range n (record ++ [often]) deep said)) == "3/4 to 1" &&
    span (← get (range n (record ++ [seldom]) deep said)) == "0 to 8/11") "ranges on each side of the line"
  IO.println (s!"Record · with Ira's record and no prior the gate is {span bare}" ++
    s!" · a prior of 1/5 to 1/2 gives {span ranged} · the note is enough from a prior of {lowest.1.text}")

/-- An answer nobody has recorded is one more unknown, shared wherever
    the rules read it. Nothing has to be divided. -/
private def unsettled : IO Unit := do
  let m ← load (folder ++ "pilot.law")
  let t ← get (Table.read m [cell "deep",cell "pilot",cell "available",cell "blocked"])
  let n := t.n
  let deep ← get (t.event (cell "deep"))
  let pilot ← get (t.event (cell "pilot"))
  let available ← get (t.event (cell "available"))
  let blocked ← get (t.event (cell "blocked"))
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  let tide ← share "deep two days in three" "Tide table" deep everywhere .eq 2 3
  let alone ← get (range n [tide] available everywhere)
  let stopped ← get (range n [tide] blocked everywhere)
  expect (span alone == "0 to 2/3" && span stopped == "0 to 2/3") "an unrecorded roster"
  -- Both rules read the same missing answer, so the two results are tied to each other.
  let either ← get (range n [tide] (fun r => available r || blocked r) everywhere)
  expect (span either == "2/3") "one or the other"
  expect ((← kind n [tide] ⟨.le,0,1⟩ (fun r => available r && blocked r) everywhere) == .always) "never both"
  expect ((← kind n [tide] half available everywhere) == .open) "open without the roster"
  rejects (t.weigh ⟨[⟨"deep",2,1,"Tide table"⟩],""⟩) "awaiting pilot() — only a named finding takes a weight"
  -- A judgment about the missing answer narrows the range.
  let roster ← share "a pilot is on duty nine days in ten" "Harbour office" pilot everywhere .ge 9 10
  let narrowed ← get (range n [tide,roster] available everywhere)
  expect (span narrowed == "17/30 to 2/3" && (← kind n [tide,roster] half available everywhere) == .always)
    "a roster judgment"
  expect ((← reasons n [tide,roster] half available everywhere) == [tide.label,roster.label]) "both are needed"
  let onDeep ← share "a pilot is on duty nine deep days in ten" "Harbour office" pilot deep .ge 9 10
  let tied ← get (range n [tide,onDeep] available everywhere)
  expect (span tied == "3/5 to 2/3" && (← kind n [tide,onDeep] half available everywhere) == .always)
    "a roster judgment about deep days"
  -- An answer outside the book's coverage is one more unknown of the same kind.
  let mandate ← load "books/mandate.law"
  let review ← get (Table.read mandate [cell "review" ["Thu"]])
  let thursday ← get (review.event (cell "review" ["Thu"]))
  expect (review.n == 2 && span (← get (range review.n [] thursday everywhere)) == "0 to 1") "an outside answer"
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
  let t ← get (Table.read m (derived.map Law.Wire.cell))
  let n := t.n
  let findings := ["livesEast","eastEntry","westEntry"]
  let mut asked := 0
  for atom in derived do
    let event ← get (t.event (.cell atom))
    let all := (← kind n [] ⟨.ge,1,1⟩ event everywhere) == .always
    let any := (← kind n [] ⟨.gt,0,1⟩ event everywhere) != .never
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
      for r in List.range n do
        let alike : Event := fun s => report s == report r && extract s == extract r
        expect (safe r == ((← kind n [] ⟨.ge,1,1⟩ correct alike) == .always)) s!"safe({d},{a})"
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
  let t ← get (Table.read m ([grant,refuse] ++ names.map (cell ·)))
  let n := t.n
  let acts : List Act := [("grant",← get (t.event grant)),("refuse",← get (t.event refuse))]
  let menu : List Report ← names.mapM fun name => do return (name,[← get (t.event (cell name))])
  let sure : Threshold := ⟨.ge,1,1⟩
  -- With no judgment and a share of 1 these are the kernel's own plan and inquiry.
  let mut rows := 0
  for mask in List.range 8 do
    let chosen := names.zipIdx.filterMap fun (x,i) => if mask.testBit i then some x else none
    let reports := menu.filter fun r => chosen.contains r.1
    let p ← get (Law.Choice.prepare m "correct" chosen)
    let mine ← get (plan sure n [] acts reports)
    let ours := mine.map fun row => ((row.seen.filter (·.2 == [true])).map (·.1),row.met)
    let theirs := p.plan.map fun row => (row.signal.map (·.name),row.actions.map fun x => x.args.headD "")
    expect (alike (ours.map fun (x,y) => (x.mergeSort,y.mergeSort))
      (theirs.map fun (x,y) => (x.mergeSort,y.mergeSort))) s!"the plan after {chosen}"
    let found ← get (inquire sure n [] acts reports)
    expect (found.map (·.1) == (← get p.inquire).map (·.1)) s!"the shortest inquiry over {chosen}"
    if let some (depth,tree) := found then
      expect (← get (tree.valid depth sure n [] acts reports)) "an inquiry failed its replay"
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
  expect (← get (full.valid 2 sure n [] acts menu)) "the two-step inquiry"
  expect (!(← get (full.valid 1 sure n [] acts menu))) "a tree deeper than claimed"
  expect (!(← get ((Inquiry.act ["grant"]).valid 0 sure n [] acts menu))) "an act offered with nothing read"
  expect (!(← get ((both "grant" "refuse").valid 1 sure n [] acts menu))) "an act offered too early"
  expect (!(← get ((Inquiry.ask "district" [([true],.act ["grant"])]).valid 1 sure n [] acts menu)))
    "a reply with no branch"
  -- The standard decides how much has to be asked.
  let district ← get (t.event (cell "district"))
  let east ← get (t.event (cell "east"))
  let west ← get (t.event (cell "west"))
  let residents ← get (Judgment.regardless "nine applicants in ten live in the East" "Census"
    n district [east,west] 9 10)
  let entries ← get (Judgment.share "eight Eastern entries in ten are clear" "Register office"
    n east everywhere .ge 8 10)
  let strong : Threshold := ⟨.ge,9,10⟩
  let asked := fun (h : Threshold) (js : List Judgment) => do
    let some (depth,tree) ← get (inquire h n js acts menu) | throw (IO.userError "no inquiry")
    expect (← get (tree.valid depth h n js acts menu)) "an inquiry failed its replay"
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
  let rule : Event := fun r => if east r then grants r else refuses r
  let whole ← get (range n residents rule everywhere)
  let western ← get (range n residents rule fun r => !district r)
  let eastern ← get (range n residents rule district)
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
  let u ← get (Table.read r [finding "released",finding "knew"])
  let released ← get (u.event (finding "released"))
  let knew ← get (u.event (finding "knew"))
  let findings : List Act := [("find a release",released),("find none",fun x => !released x)]
  let question : List Report := [("what he knew",[knew])]
  let ledger ← get (Judgment.share "release three in five" "Ledger entry" u.n released everywhere .eq 3 5)
  let clerk ← get (Judgment.share "knowledge three in five" "Clerk's assessment" u.n knew everywhere .eq 3 5)
  let before ← get (plan half u.n [ledger,clerk] findings [])
  let after ← get (plan half u.n [ledger,clerk] findings question)
  expect (before.map (·.met) == [["find a release"]]) "settled without asking"
  expect (after.length == 2 && after.all fun row => row.met.isEmpty && row.undecided.length == 2)
    "open after either reply"
  let some (depth,tree) ← get (inquire half u.n [ledger,clerk] findings question)
    | throw (IO.userError "no inquiry")
  expect (depth == 0 && tree.first == "find a release") "the shortest inquiry asks nothing"
  -- Once the release is stated to be unrelated to what he knew, the reply changes nothing.
  let same ← get (Judgment.regardless "release three in five whether or not he knew" "Ledger entry"
    u.n released [knew] 3 5)
  let steady ← get (plan half u.n (clerk :: same) findings question)
  expect (steady.length == 2 && steady.all fun row => row.met == ["find a release"] && row.undecided.isEmpty)
    "settled after either reply"
  IO.println ("Asking · a release is found without asking · after asking what he knew, neither finding" ++
    " meets the standard whatever the reply · stated as unrelated to what he knew, the finding survives the question")

private def elements (k : Nat) : String :=
  let names := (List.range k).map fun j => s!"e{j + 1}"
  String.intercalate "\n" (names.flatMap (fun e => [s!"input {e}()",s!"vary {e}() = {e}"]) ++
    ["define claim()","  under \"Every element\" if " ++ String.intercalate " and " (names.map (· ++ "()"))])

/-- How far separate shares for each element carry a claim that needs all
    of them, whatever the elements have to do with each other. -/
private def conjunctions : IO Unit := do
  let whole := fun (k num den : Nat) => do
    let m ← get (parse (elements k))
    let names := (List.range k).map fun j => s!"e{j + 1}"
    let t ← get (Table.read m (cell "claim" :: names.map finding))
    let n := t.n
    expect (n == 2 ^ k) "one pattern for each combination of elements"
    let claim ← get (t.event (cell "claim"))
    let js ← names.mapM fun e => do
      get (Judgment.share e "Supposed" n (← get (t.event (finding e))) everywhere .ge num den)
    let (low,_) ← get (range n js claim everywhere)
    -- Each element can fail in its own part of the weight, and no more.
    expect (low.num * den == (den - k * (den - num)) * low.den) "the least share of a conjunction"
    return (low.text,← kind n js ⟨.ge,1,2⟩ claim everywhere)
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
  | n + 1, k + 1 => choose n k + choose n (k + 1)

/-- The search has one unknown for each pattern of answers to the events
    a question names, however many records lie behind them. -/
private def crowd : IO Unit := do
  let m ← load (folder ++ "crowd.law")
  let t ← get (Table.read m [cell "passable",cell "most"])
  let n := t.n
  expect (t.parameters.length == 11 && t.rows.length == 2048 && n == 4) "records and patterns"
  let deep ← get (t.event (cell "passable"))
  let most ← get (t.event (cell "most"))
  let odds : Separate := ⟨Odds.mk "clear" 1 2 "Tide table" ::
    (List.range 10).map fun i => Odds.mk s!"slip{i}" 1 4 "The scout's record","Separate watches"⟩
  let w ← get (t.weigh odds)
  let exact ← get (portion n w deep most)
  -- Six or more of ten notes are right, or six or more are wrong.
  let right := ((List.range 5).map fun j => choose 10 (j + 6) * 4 ^ (j + 6)).sum
  let wrong := 2 * ((List.range 5).map fun j => choose 10 (j + 6) * 4 ^ (4 - j)).sum
  expect (exact.1 * (right + wrong) == right * exact.2) "the share by counting"
  -- Judgments about the two events alone, with nothing said of any scout.
  let share := fun label source event within op num den =>
    get (Judgment.share label source n event within op num den)
  let tide ← share "deep one day in three" "Tide table" deep everywhere .eq 1 3
  let sound ← share "most are right about a clear gate nine times in ten" "Convoy log" most deep .ge 9 10
  let fooled ← share "most are wrong about a blocked gate once in ten at most" "Convoy log"
    most (fun r => !deep r) .le 1 10
  let band ← get (range n [tide,sound,fooled] deep most)
  expect (span band == "9/11 to 1" && band.1.num * exact.2 ≤ exact.1 * band.1.den) "the band holds the exact share"
  expect ((← kind n [tide,sound,fooled] ⟨.ge,3,4⟩ deep most) == .always) "the convoy leaves"
  IO.println (s!"Size · {t.parameters.length} findings and {t.rows.length} records make {n} patterns for two events" ++
    s!" · most of ten notes give {span band} from three judgments, and {exact.1}/{exact.2} from separate weights")

private def refusals : IO Unit := do
  let m ← load (folder ++ "release.law")
  let t ← get (Table.read m [finding "released",cell "liable"])
  rejects (t.event (finding "knew")) "?knew was not read with the other events"
  rejects (Table.read m [cell "typo"]) "missing typo()"
  rejects (Judgment.share "x" "Clerk" 4 everywhere everywhere .gt 1 2) "at least, at most or exactly"
  rejects (Judgment.share "x" "Clerk" 4 everywhere everywhere .ge 1 0) "positive denominator"
  let unsourced : Judgment := ⟨"hunch","",[[1,0,0,0]],[1,1,1,1]⟩
  rejects (half.problem 4 [unsourced] everywhere everywhere) "needs a source"
  rejects ((Threshold.mk .eq 1 2).problem 4 [] everywhere everywhere) "at least or at most"
  rejects (half.ask 4 [] everywhere fun _ => false) "no record satisfies"
  -- A certificate that does not add up is refused whoever proposes it.
  let p ← get (half.problem 4 [] (· == 0) everywhere)
  expect ((p.question.always? ⟨1,1,[]⟩).isNone && (p.question.open? [1,0,0,0] [1,0,0,0]).isNone)
    "a false certificate was accepted"
  -- Weights that would be multiplied without anyone having said they may be.
  let full ← get (Table.read m [finding "released",finding "knew",cell "liable"])
  let ledger := Odds.mk "released" 3 2 "Ledger entry"
  let clerk := Odds.mk "knew" 3 2 "Clerk's assessment"
  rejects (full.weigh ⟨[ledger],""⟩) "knew — no weight was stated"
  rejects (full.weigh ⟨[ledger,{clerk with source := ""}],"Separate"⟩) "knew — a weight needs a source"
  rejects (full.weigh ⟨[ledger,clerk],""⟩) "needs a source for treating the findings as unrelated"
  rejects (full.weigh ⟨[ledger,ledger,clerk],"Separate"⟩) "weighed twice"
  rejects (full.weigh ⟨[ledger,{clerk with yes := 0, no := 0}],"Separate"⟩) "positive total"
  -- Exactly one depot called. Separate weights for the three calls cannot all keep their shares.
  let dispatch ← load "books/dispatch.law"
  let d ← get (Table.read dispatch [cell "deliver" ["North"],cell "deliver" ["West"]])
  let calls : Separate := ⟨["north","east","west"].map fun x => Odds.mk x 1 1 "Call log","Separate depots"⟩
  rejects (d.weigh calls) "the assumptions exclude some combinations"
  let north ← get (Judgment.share "north called half the time" "Call log" d.n
    (← get (d.event (cell "deliver" ["North"]))) everywhere .eq 1 2)
  expect (d.rows.length == 3 &&
    span (← get (range d.n [north] (← get (d.event (cell "deliver" ["West"]))) everywhere)) == "0 to 1/2")
    "judgments on admitted records"
  -- The kernel's own limit passes through.
  let wide ← get (parse (elements 17))
  rejects (Table.read wide [cell "claim"]) "enumeration limit is 16"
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
    -- The same statements as judgments, each about some of the records.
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
  statute
  passage
  unsettled
  quantifiers
  decisions
  conjunctions
  crowd
  refusals
  sweep
