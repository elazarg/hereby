import Choice
import Law.Hebrew
import Law.Strategy
import Law.Quantification
import Law.Focus

/-!
Independent, hand-grounded models of small examples. Only the comparison
side reads a book. Tests fail on a change of outcome or a missing row.
-/
open Conditional Law.Book

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error message => throw (IO.userError message)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

private def compare (d : Checked) (name : String) (args : List String)
    (want : List Verdict) : IO Unit := do
  let rows ← get (d.query ⟨name,args⟩)
  let actual := rows.map (·.2.verdict)
  expect (actual == want) s!"{name} {args} gave {repr actual}, expected {repr want}"

private def verdict (b : Bool) : Verdict := if b then .yes else .no

/-- Classify a condition over an explicitly nonempty family of completions. -/
private def across (q : Expr X) (first : X → Bool) (rest : List (X → Bool)) : Verdict :=
  let fix := fun (w : X → Bool) x => Expr.lit (X := Empty) (w x)
  if (q.every (fix first) (rest.map fix)).run Empty.elim then .yes
  else if (q.someWorld (fix first) (rest.map fix)).run Empty.elim then .unresolved
  else .no

private def classify (q : Expr Unit) : Verdict :=
  across q (fun _ => false) [fun _ => true]

private def bits := [false,true]

namespace Market

inductive Cell where
  | pass | delay | shortfall

open Cell

-- The fee, payment, time and identity of the stall are fixed as in trial 12.
def ground : Bool → Expr Cell
  | false => .clause "8.2 Delay" (.all [.input delay, .neg (.input pass)])
  | true => .clause "8.2 Shortfall" (.all [.input shortfall, .input pass])

def covered := Expr.any (bits.map ground)

def fixPass (p : Bool) : Cell → Expr Bool
  | pass => .lit p
  | delay => .input false
  | shortfall => .input true

def effective := covered.every (fixPass false) [fixPass true]

theorem notice (d s : Bool) :
    effective.run (fun g => if g then s else d) = (d && s) := by
  cases d <;> cases s <;> decide

def check : IO Unit := do
  let src ← IO.FS.readFile "trials/12/market.ruleset"
  let data ← IO.FS.readFile "trials/12/market.evidence"
  for d in bits do
    for s in bits do
      let named := fun g => if g then s else d
      let mut record := data
      for (g,key) in [(false,"D"),(true,"S")] do
        unless named g do
          record := record.replace ("Yes \"notice names\" for \"stall\", \"" ++ key ++ "\"\n") ""
      let book ← get (Surface.read (src ++ "\n" ++ record))
      compare book "covered" ["stall"] (bits.map fun p =>
        verdict ((covered.subst (fixPass p)).run named))
      compare book "effective" ["stall"] [verdict (effective.run named)]
      for (g,key) in [(false,"D"),(true,"S")] do
        let common := (ground g).every (fixPass false) [fixPass true]
        let retain := Expr.all [effective,common]
        compare book "retain" ["stall",key] [verdict (retain.run named)]
  for label in ["8.2 Delay","8.2 Shortfall"] do
    expect (!(effective.eval (fun _ => true) (· != label))) "missing clause switch"
  IO.println "Market · 4 notices, both readings, transfer, retention and clause switches"

end Market

namespace Mandate

private def review := r#"  "routine review" for "mandate", "decision"
    under "Route A" if "effective"
    under "Route B" if "inactive""#

-- On Wednesday the reinstatement decides the issue. On Thursday the
-- supplier promises no relationship between its two uncovered answers.
private def route (covered reinstated active : Bool) : Expr Bool :=
  .clause (if active then "Route A" else "Route B")
    (if covered then .lit (reinstated == active) else .input active)

def check : IO Unit := do
  let src ← IO.FS.readFile "examples/mandate.book"
  let book ← get (Surface.read (src.replace "\n\nEvidence" ("\n" ++ review ++ "\n\nEvidence")))
  for (day,covered) in [("Wed",true),("Thu",false)] do
    let mut results := []
    for reinstated in [true,false] do
      let q := Expr.any (bits.map (route covered reinstated))
      results := results ++ [across q (fun _ => false) [id, Bool.not, fun _ => true]]
    expect (results == if covered then [.yes,.yes] else [.unresolved,.unresolved]) "review verdicts"
    compare book "routine review" ["order 31",day] results
    compare book "may sign" ["order 31",day]
      (if covered then [.yes,.no] else [.unresolved,.unresolved])
  for (_,a) in ← get (book.query ⟨"routine review",["order 31","Thu"]⟩) do
    let .uncovered keys := a | throw (IO.userError "Thursday must be uncovered")
    expect (keys.contains (some ⟨"covered",["order 31","Thu"]⟩)) "wrong coverage key"
  -- Stronger contract. Exactly one route applies. Can an official select
  -- a route with a constant signal? What changes with a revealing signal?
  let q := (Expr.any (bits.map (route false false))).subst (fun active =>
    if active then Expr.input () else .neg (.input ()))
  expect (classify q == .yes) "complementary routes must cover every completion"
  let choose := policy bits bits (fun t w => Expr.any [.lit (t == w),.neg (.input ())])
    (fun t a => .lit (t == a))
  for reveal in bits do
    expect (choose.run (fun _ => reveal) == reveal) "route choice depends on disclosure"
  IO.println "Mandate · Wednesday supported, Thursday uncovered, complement and disclosure controls"

end Mandate

namespace Filing
private def people := ["Cy","Di"]
private def days := ["today","tomorrow","later"]
private def bundles := Law.Fields.choices .any people

inductive Input where
  | disclosed
  | timely
  | canPay (cost : Nat)

/-- The two scenarios differ only in who released the claim. -/
private def same (u v : String) : Expr Input :=
  .any [.lit (u == v), .neg (.input .disclosed)]

private def compliant (fee : Nat) (released : String) (sent : List String) : Expr Input :=
  .all [.input (.canPay (sent.length + fee)),
        .clause "privacy after release" (.neg (.lit (sent.contains released))),
        .clause "outstanding claim" (.all (people.map fun h =>
          .any [.lit (h == released), .all [.lit (sent.contains h), .input .timely]]))]

private def office (src h day report due : String) : IO Checked := do
  let change := fun (key old new : String) (text : String) =>
    let row := fun v => Law.Draft.quote key ++ " for \"F\", " ++ Law.Draft.quote v
    text.replace (row old) (row new)
  get (Surface.read (src.replace "\"released\" for \"Cy\"" ("\"released\" for " ++ Law.Draft.quote h)
    |> change "decision day" "today" day
    |> change "report arrives" "tomorrow" report
    |> change "due" "tomorrow" due))

def check : IO Unit := do
  let src ← IO.FS.readFile "experiments/filing/office.book"
  let mut checked := 0
  for (day,fee) in (days.take 2).zipIdx do
    let guarantee := policy people bundles same (compliant fee)
    for (arrival,i) in days.zipIdx do
      for (due,j) in (days.take 2).zipIdx do
        let books ← people.mapM fun h => office src h day arrival due
        let rows ← get (Planning.strategy books ["visible release"])
        expect (rows.length == 2) "filing scenarios"
        for budget in [:4] do
          let p : Input → Bool
            | .disclosed => i <= fee
            | .timely => fee <= j
            | .canPay k => k <= budget
          let withinBudget := fun (m : Planning.Bundle) =>
            (m.lookup "recipients").any fun sent => fee + sent.length <= budget
          let affordable := rows.map fun r => {r with good := r.good.filter withinBudget}
          for (u,r) in people.zip affordable do
            for (v,t) in people.zip affordable do
              expect ((same u v).run p == (r.signal == t.signal)) "information mismatch"
            for sent in bundles do
              expect ((compliant fee u sent).run p == r.good.contains [("recipients",sent)])
                s!"filing for {sent} when {u} released"
          expect (guarantee.run p == Law.Strategy.wins affordable)
            s!"strategy mismatch on {day}, arrival {arrival}, due {due}, budget {budget}"
          checked := checked + 1
  expect (checked == 48) "incomplete filing comparison"
  IO.println "Filing · 48 strategy comparisons, 384 individual bundle checks"

end Filing

open Conditional.Triple Conditional.Triple.W in
private def triple : IO Unit := do
  let worlds := [a,b,c]
  let good := fun w m : W => w != m
  let same := fun t w => Expr.all [
    .any [.neg (.input false),.lit (x t == x w)],
    .any [.neg (.input true),.lit (y t == y w)]]
  let q := policy worlds worlds same (fun w m => .lit (good w m))
  for showX in bits do
    for showY in bits do
      let p := fun i => if i then showY else showX
      let rows : Law.Strategy.Table (Bool × Bool) W := worlds.map fun w =>
        ⟨(showX && x w, showY && y w), worlds.filter (good w)⟩
      expect (q.run p == (showX || showY) && q.run p == Law.Strategy.wins rows)
        "wrong report condition"
  let .blocked core _ ← get (Law.Compatibility.solve (failures worlds worlds good))
    | throw (IO.userError "found a common move")
  expect (core.length == 3 && worlds.all core.contains) "missed the triple obstruction"
  IO.println "A/B/C · X or Y suffices, only the full triple blocks a common move"

private def counts : IO Unit := do
  let d ← get (Surface.read (← IO.FS.readFile "experiments/quantification/crew.book"))
  let yes := Expr.lit (X := Unit) true
  let no := Expr.lit (X := Unit) false
  let u := Expr.input ()
  -- Each roster has at most one unchecked pilot. Count Ada once despite
  -- her two grounds for membership in the first reading.
  let rosters := [[yes,yes,u],[yes,no,u],[no,no,u],[],[yes,yes,yes,yes]]
  for op in [Law.Rel.Bound.below,.atMost,.equal,.atLeast,.above] do
    for k in [:6] do
      let query := Question.mk none (.roster (.count op k) ⟨"crew","ready",[]⟩)
      let response ← get (d.ask query)
      let expected := rosters.map fun xs => classify (.count op k xs)
      expect (response.answers.votes.map Prod.snd == expected) s!"crew {repr op} {k}"
  -- Two distinct keepers share one uncertain assignment. A pair of
  -- marginal unknowns alone would give 0..2 under either constraint.
  for opposite in bits do
    let second := if opposite then u.neg else u
    let exact := Expr.count .equal 1 [u,second]
    expect (classify exact == verdict opposite) "lost the common shift variable"
  let watch ← IO.FS.readFile "experiments/quantification/watch.book"
  for independent in bits do
    let book ← get (Surface.read (if independent then watch.replace "choose one" "choose any subset" else watch))
    let q ← get (Question.parse "every reading supports exactly 1 \"on watch\" over \"roster\"")
    let response ← get (book.ask q)
    let some (_,some tally) := response.across | throw (IO.userError "no watch summary")
    let shared := Expr.count .equal 1 [u,u.neg]
    let apart := Expr.count .equal 1 [Expr.input false,Expr.input true]
    let certain := if independent then
        bits.all fun x => bits.all fun y => apart.run fun i => if i then y else x
      else classify shared == .yes
    expect (tally.decide .every == verdict certain && certain == !independent) "watch assignments"
  IO.println "Counts · 150 crew comparisons, complementary, identical and independent cells"

private def required : IO Unit := do
  let book ← get (Surface.read (← IO.FS.readFile "experiments/impact/office.book"))
  let target : Law.Rel.Atom := ⟨"valid",["A"]⟩
  let .error msg := book.query target | throw (IO.userError "missing B passed ordinary evaluation")
  expect (msg.contains "no finding" && msg.contains "\"B\"") "wrong office failure"
  let [(_, .absent)] ← get (book.focus target) | throw (IO.userError "A must be absent")
  let filed := fun office => if office == "A" then Except.ok (Expr.lit (X := Unit) false)
    else Except.error "missing filing for B"
  let valid := fun office => Expr.all [.lit (office == "A"), .input office]
  let a ← get ((valid "A").resolve filed)
  expect (classify a == .no) "A changed"
  for q in [valid "B", Expr.clause "disabled" (valid "B"), Expr.any [.lit true, valid "B"], Expr.neg (valid "B"),
            Expr.count .atLeast 0 [valid "B"]] do
    let .error e := q.resolve filed | throw (IO.userError "hidden mandatory lookup")
    expect (e == "missing filing for B") "wrong missing input"
  let openCell ← get ((Expr.input "B").resolve (fun _ => .ok (Expr.input ())))
  expect (classify openCell == .unresolved) "declared unknown became negative"
  IO.println "Required inputs · office A settled, B missing even under a decisive guard"

/-- The last two cases of research/implementation.md in Normative Metatheory.
    The recorder knows the original determination. The public entry may be
    wrong. The second employee can see the original only with access. -/
private def review : IO Unit := do
  let worlds := bits.flatMap fun x => bits.map fun r => (x,r)
  let safe := fun (constitutive recorder reviewer : Bool) =>
    policy worlds bits (fun t w =>
      .all [.lit (t.2 == w.2),
            .any [.lit (t.1 == w.1), .neg (.any [.lit (recorder == reviewer),.input ()])]])
      (fun w answer => .lit (answer == if constitutive then w.2 else w.1))
  let staffed := fun constitutive =>
    Expr.any (bits.flatMap fun recorder => bits.map fun reviewer =>
      .all [.lit (recorder != reviewer),safe constitutive recorder reviewer])
  expect (classify (safe false false false) == .yes) "self review"
  for access in bits do
    expect ((staffed false).run (fun _ => access) == access) "independent correction"
    expect ((staffed true).run (fun _ => access)) "execute a constitutive entry"
  IO.println "Review · independent correction needs access, executing the entry does not"

def main : IO Unit := do
  Market.check
  Mandate.check
  Filing.check
  triple
  counts
  required
  review
