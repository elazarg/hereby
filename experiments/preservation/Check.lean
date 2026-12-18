import Preservation

/-! Exhaust all pairs of two-situation tables. The oracle tries actual
response functions on every file and menu. It uses neither the search
criterion nor the ordinary planner. -/
open Law Preservation

private def a : Atom := ⟨"act", ["A"]⟩
private def b : Atom := ⟨"act", ["B"]⟩
private def bit : Atom := ⟨"bit", []⟩
private def menus := [[], [a], [b], [a,b]]
private def views : List View :=
  [ [[], [bit]], [[]], [[bit]] ].flatMap fun replies ↦ menus.map (View.mk replies)

/-- Actions on unobserved replies have no effect. -/
private def oracle (file : List Situation) (side : Situation → View) (menu : List Atom) :=
  [a,b].any fun x ↦ [a,b].any fun y ↦ file.all fun s ↦
    (side s).replies.all fun i ↦
      let act := if i.isEmpty then x else y
      menu.contains act && (side s).good.contains act

private def separates (file : List Situation) (menu : List Atom) :=
  oracle file Situation.old menu && !oracle file Situation.new menu

private def testSearch : Except String Nat := do
  let mut n := 0
  for i in views do
    for j in views do
      for k in views do
        for l in views do
          let x : Situation := ⟨[], i,j⟩
          let y : Situation := ⟨[.finding "y"], k,l⟩
          let fs := [[], [x], [y], [x,y]]
          let expected := fs.find? fun f ↦ menus.any (separates f)
          let found ← loss ⟨[.finding "y"], [a,b], [x,y]⟩
          unless expected.map List.length == found.map (·.file.length) do
            throw s!"wrong minimum or feasibility result at comparison {n}"
          if let some w := found then
            unless separates w.file w.menu &&
                !menus.any (fun m ↦ m.length < w.menu.length && separates w.file m) do
              throw s!"bad separating menu at comparison {n}"
          n := n + 1
  return n

private def ok {α : Type} : Except String α → IO α
  | .ok x => pure x
  | .error msg => throw (IO.userError msg)

private def check (test : Bool) (msg : String) : IO Unit := do
  unless test do throw (IO.userError msg)

private def load (name : String) := Compose.load ("experiments/preservation/" ++ name ++ ".parts")

private def subsets {α : Type} : List α → List (List α)
  | [] => [[]]
  | x :: xs => let tail := subsets xs; tail ++ tail.map (x :: ·)

private def feasible (file : List Situation) (side : Situation → View) (menu : List Atom) :=
  file.all fun s ↦ (side s).replies.all fun i ↦ menu.any fun a ↦
    file.all fun t ↦ !(side t).replies.contains i || (side t).good.contains a

private def dispatch : IO Unit := do
  let t ← ok (review (← load "dispatch/before") (← load "dispatch/after") "send" ["signal"]
    (["ab","ac","ad","bc","bd","cd"].map Parameter.finding))
  check (t.cases.length == 4 && t.menu.length == 6 && t.cases.all fun s ↦
    s.old.good.all s.new.good.contains && s.new.good.length > s.old.good.length) "expanded permissions"
  let some w ← ok (loss t) | throw (IO.userError "missing dispatch witness")
  check (w.file.length == 4 && w.menu.length == 6) "dispatch sizes"
  for f in subsets t.cases do
    for m in subsets t.menu do
      let lost := feasible f Situation.old m && !feasible f Situation.new m
      check (lost == (f.length == 4 && m.length == 6)) "unexpected dispatch separation"
  IO.println "Of 1024 dispatch tests only all four districts and all six teams expose the loss."

def main : IO Unit := do
  let release ← load "release"
  let due ← load "due"
  let t ← ok (review release due "feasible" ["mark"])
  let p := problem t.cases Situation.old t.menu
  let q := problem t.cases Situation.new t.menu
  check (t.cases.length == 2 && t.cases.all fun s ↦ s.old.good == s.new.good) "outcomes"
  check (works p && works q && !works {p with cases := p.cases ++ q.cases}) "opposite policies"
  check ((← ok (loss t)).isNone && (← ok (loss t.reverse)).isNone) "both directions"
  let json ← IO.FS.readFile "experiments/preservation/clerk.json"
  let rows ← ok (incumbent p json)
  check ((reuse rows q.plan).any fun r ↦ r.lost.length == 2 && r.unseen.isEmpty) "reuse"
  check ((incumbent q json).toOption.isNone && (incumbent p "[]").toOption.isNone) "invalid policy"
  let (joint,versions) ← ok (readings (← load "open") "feasible" ["mark"])
  check (!works joint && versions.length == 2 && versions.all fun v ↦ works v.2) "profile split"
  let (visible,_) ← ok (readings (← load "open") "feasible" ["visible"])
  check (works visible) "visible release"
  let slips := (← ok (Text.read (← IO.FS.readFile "experiments/realization/slips.law")))
  let noise := ["x","y","z"].map Parameter.finding
  let grouped ← ok (replace {book := slips} "safe" ["hint"] [] noise)
  let raw ← ok (replace {book := slips} "safe" ["hint"] [] [])
  for (task,n) in [(raw,2), (grouped,3)] do
    let some w ← ok (loss task) | throw (IO.userError "missed lost decision")
    check (w.file.length == n && w.menu.length == n && w.valid) "wrong slip minimum"
    check ((← ok (loss task.reverse)).isNone) "discard slip"
  let bad := replace {book := slips} "safe" ["hint"] [] (["a","b","c"].map Parameter.finding)
  check bad.toOption.isNone "grouped decisions depend on noise"
  let trust ← Compose.load "examples/decision/pair.parts"
  let half ← Compose.load "examples/decision/pair-half.parts"
  let amended ← ok (review trust half "disposition" ["vote.passed"])
  let old := problem amended.cases Situation.old amended.menu
  let new := problem amended.cases Situation.new amended.menu
  check ((reuse old.plan new.plan).any fun r ↦ r.unseen.length == 1) "new signal"
  let incomplete := {joint with cases := joint.cases.drop 1}
  check ((align joint incomplete).toOption.isNone) "domain mismatch"
  check ((align incomplete joint).toOption.isNone) "reverse domain mismatch"
  let single := {p with parameters := [], cases := [⟨[], [], p.menu⟩]}
  check ((← ok (align single joint)).cases.length == 4) "one-sided dimensions"
  -- Some old policies fail even when there is a common policy.
  let prior : Choice.Problem := ⟨[], [a,b], [⟨[], [], [a,b]⟩], []⟩
  let narrowed := {prior with cases := [⟨[], [], [b]⟩]}
  check ((reuse prior.plan narrowed.plan).any fun r ↦ r.lost == [([],a)] && r.unseen.isEmpty)
    "partial reuse"
  check (works {prior with cases := prior.cases ++ narrowed.cases}) "one policy survives"
  let keep ← ok (incumbent prior "[{\"signal\":[],\"act\":\"act(B)\"}]")
  check (reuse keep narrowed.plan == some ⟨[],[]⟩) "supplied policy survives"
  check ((incumbent prior "[{\"signal\":[],\"act\":\"act(A)\"},{\"signal\":[],\"act\":\"act(B)\"}]").toOption.isNone)
    "conflicting responses to one signal"
  IO.println "Filing, readings, slips, amendment, policy validation and domain checks passed."
  dispatch
  let n ← ok testSearch
  check (n == 20736) "missing tables"
  IO.println s!"{n} exhaustive comparisons agree on feasibility and minimum witness sizes."
