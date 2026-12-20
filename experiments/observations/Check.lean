import LawSearch.Reference

namespace Law.Observations
open Law

private def require (ok : Bool) (msg : String) : IO Unit := do
  unless ok do throw (IO.userError msg)

private def rejected {α : Type} (r : Except String α) (msg : String) : IO Unit := do
  let .error e := r | throw (IO.userError s!"accepted invalid request, expected {msg}")
  require (e.contains msg) s!"expected {msg}, got {e}"

private def cases : IO Unit := do
  let dispatch ← load "books/dispatch.law"
  let reduced ← IO.ofExcept (prepare dispatch ["northern","eastern"] ["deliver"])
  let kept ← IO.ofExcept reduced.check
  require (kept.records == 3 && kept.summaries == 3 && kept.difference.isNone)
    "one caller makes the third depot inferable"
  let relaxed := {dispatch with assumptions := []}
  let changed ← IO.ofExcept (prepare relaxed ["northern","eastern"] ["deliver"] >>= Task.check)
  let some west := changed.difference | throw (IO.userError "expected a lost depot")
  require (changed.records == 8 && changed.summaries == 4 &&
    west.question == .cell ⟨"deliver",["West"]⟩) "without the assumption West can vary"
  let coarse ← IO.ofExcept (prepare dispatch ["needed"] ["deliver"])
  let report ← IO.ofExcept coarse.check
  require (report.records == 3 && report.summaries == 1 && report.difference.isSome)
    "need alone cannot identify a depot"
  let n := Parameter.finding "north"
  let e := Parameter.finding "east"
  discard <| IO.ofExcept (coarse.replay [n] [e])
  for bad in [[], [n,e], [n], [e,e], [e,.finding "other"]] do
    rejected (coarse.replay [n] bad) "do not witness"
  rejected (reduced.replay [n] [e]) "do not witness"
  let quiet ← IO.ofExcept (prepare dispatch [] ["needed"] >>= Task.check)
  require (quiet.summaries == 1 && quiet.difference.isNone) "constant question under silence"
  let grounds ← IO.ofExcept (prepare dispatch [] ["needed"] true >>= Task.check)
  let some reason := grounds.difference | throw (IO.userError "missing change of grounds")
  require (reason.question matches .ground _) "the witness changed, not the outcome"
  IO.println "Dispatch · scope, silence, witness changes and replay validation"

  let b ← load "experiments/observations/receipts.parts"
  let receipts := ["owner_received"]
  let promise := ["any_owner_received","finder_returned_to"]
  let check := fun summary questions (gs : Bool) =>
    IO.ofExcept (prepare b summary questions gs >>= Task.check)
  let safe ← check receipts ["any_owner_received"] false
  require (safe.records == 8 && safe.summaries == 2 && safe.difference.isNone)
    "receipt table must determine whether anyone received the item"
  let some loss := (← check receipts promise false).difference
    | throw (IO.userError "missed change of sender")
  require (loss.question == .cell ⟨"finder_returned_to",["מפתח","שמעון"]⟩ &&
    loss.render.contains "handover(מפתח, לוי, שמעון)" &&
    loss.render.contains "handover(מפתח, ראובן, שמעון)") "expected both senders of the key"
  require (← check (receipts ++ ["finder_returned_to"]) promise false).difference.isNone
    "restoring finder returns should preserve both questions"
  let some origin := (← check receipts receipts true).difference
    | throw (IO.userError "missed differing sender in the same ground")
  require (origin.render.contains "sender=") "expected a witness binding"
  let some other := (← check ["returned_to"] receipts false).difference
    | throw (IO.userError "missed another route to receipt")
  require (other.question == .cell ⟨"owner_received",["שעון","ראובן"]⟩ &&
    other.render.contains "other_receipt(שעון, ראובן)") "expected the other watch receipt"
  IO.println "Lost property · full tables, several promises, sender identity and other receipt"

  let mandate ← load "books/mandate.law"
  let some missing := (← IO.ofExcept (prepare mandate ["live"] ["effective"] >>= Task.check)).difference
    | throw (IO.userError "outside answers were silently shared")
  require (missing.render.contains "effective(Thu) awaiting covered(Thu)") "missing coverage key"
  let review ← load "books/review.law"
  let result ← IO.ofExcept (prepare review [] ["independent"] >>= Task.check)
  require result.difference.isNone "unexpected dependence after nested alternatives"
  IO.println "Coverage and alternatives · provider answers vary, nested scopes stay linked"

  for args in [["book","--from","s"],["book","q","--from"],["book","q","--from","-","s"],
      ["book","q","--from","s","--assume","p"],["book","q","--from","s","--from","s"]] do
    rejected (parse args) usage
  let r ← IO.ofExcept (parse ["books/dispatch.law","needed","--from","-","--grounds"])
  require (r.grounds && r.summary.isEmpty && r.questions == ["needed"]) "bad command"
  rejected (prepare dispatch [] []) "promised relation"
  rejected (prepare dispatch ["needed","needed"] ["deliver"]) "repeated relation"
  rejected (prepare dispatch ["called"] ["deliver"]) "unknown output relation"
  rejected (prepare dispatch ["needed"] ["typo"]) "unknown output relation"
  rejected (prepareOn coarse.model ["needed"] ["deliver"] false [⟨"missing",[]⟩])
    "missing evidence port"
  let impossible ← IO.ofExcept (Text.read "input p() open\nassume p() and not p()\ndefine q()\n  under Test if p()")
  rejected (prepare impossible [] ["q"]) "no admissible world"
  let wide ← load "experiments/scale/board.law"
  let outside ← IO.ofExcept (prepare wide [] ["separate"])
  rejected outside.check "query needs 20 Boolean parameters"
  IO.println "Errors · malformed requests, impossible domain and excess width"

/-- Independent finite oracle. Each 4-bit mask is a truth table over the
    same two findings. Compute all pairs directly from the three masks. -/
private def oracle : IO Unit := do
  let bit := fun (name : String) (value : Bool) =>
    let x := Expr.var (Parameter.finding name)
    if value then x else Expr.neg x
  let encode := fun (bits : Nat) => Expr.any ((List.range 4).map fun i => Expr.all [
    .lit (bits.testBit i), bit "x" (i.testBit 0), bit "y" (i.testBit 1)])
  let s := Atom.mk "summary" []
  let q := Atom.mk "question" []
  for d in [:16] do
    let rows := (List.range 4).filter d.testBit
    for signal in [:16] do
      let distinct := (rows.map signal.testBit).eraseDups.length
      for answer in [:16] do
        let m : Model := {
          outputs := [s,q]
          grounds := []
          admissible := encode d
          circuit := [⟨.cell s,(encode signal).subst (fun p => .var (.param p))⟩,
                      ⟨.cell q,(encode answer).subst (fun p => .var (.param p))⟩] }
        let task ← IO.ofExcept (prepareOn m [s.name] [q.name])
        if rows.isEmpty then
          rejected task.check "no admissible world"
          continue
        let report ← IO.ofExcept task.check
        let loss := rows.any fun i => rows.any fun j =>
          signal.testBit i == signal.testBit j && answer.testBit i != answer.testBit j
        require (report.records == rows.length && report.summaries == distinct &&
          report.difference.isSome == loss) s!"disagreement on masks {d}, {signal}, {answer}"
  IO.println "Exhaustive two-finding oracle · 4,096 domain, summary and answer combinations"

end Law.Observations

open Law in
def main : IO Unit := do
  Observations.cases
  Observations.oracle
