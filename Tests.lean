import Law

open Law Law.Development

namespace TrialTests

def check (name : String) (b : Bool) : IO Unit :=
  unless b do throw (IO.userError name)

def ok (r : Except String α) : IO α :=
  match r with
  | .ok x => pure x
  | .error e => throw (IO.userError e)

def failed (r : Except String α) : Bool :=
  match r with
  | .ok _ => false
  | .error _ => true

def supports (b : Book) (w : World) (e : Effect) : IO Bool := do
  return (← ok (inquire b [w] e)) == .always

def meetings : IO Unit := do
  let mut cases := 0
  for count in [1:11] do
    let names := (List.range count).map toString
    for n in [0:count+1] do
      let here := names.take n
      let w := assembly names here
      let log := ((here ++ here).map History.Attendance.arrive)
      let expected := Direct.quorum n count
      check "quorum" ((← supports house w sitting) == expected)
      check "smaller group" ((← supports house w adjourn) == (n > 0 && !expected))
      check "arrivals" (History.quorum names log == expected)
      cases := cases + 1
  check "duplicate identity" (failed (support house (assembly ["A","A"] ["A"])))
  check "leave changes quorum" (!History.quorum ["A","B"] [.arrive "A", .arrive "B", .leave "B"])
  IO.println s!"{cases} assembly sizes and attendance counts"

def filings : IO Unit := do
  let mut cases := 0
  for d in [9:34] do
    for e in [d:34] do
      let mut s : History.Amendment := {}
      let mut prior := 0
      for day in [d,e] do
        let expected := Direct.mayAmend 10 day prior
        check "filing window" ((← supports pleading (filing 10 day (1-prior)) amend) == expected)
        s := History.file 10 s day
        check "amendment log" (s.attempts.head? == some (day,expected))
        if expected then prior := prior + 1
        check "one use" (s.available == (prior == 0))
      cases := cases + 1
  IO.println s!"{cases} two-filing histories including days before service, 21 and 22"

open Law.History

def alphabet : List Event :=
  ["A","B"].flatMap fun k => [.issue k true, .issue k false, .redeem k]

def visit (s : Ledger) (initial : Nat) : Nat → IO Nat
  | 0 => pure 1
  | n + 1 => do
    let mut count := 1
    for e in alphabet do
      let t := step s e
      check "ledger stock" (total t == initial)
      check "log" (t.log.tail == s.log)
      match e with
      | .issue k consulted =>
        let fresh := !(s.live ++ s.spent).contains k
        let (takesEffect, breach) := Direct.issue s.stock fresh consulted
        let result := if takesEffect then
          (if breach then Result.issuedInBreach else .issued) else .unavailable
        check "issue log" (t.log.head? == some (e,result))
        let w := voucher s k consulted
        check "issue effect" ((← supports cooperative w issued) == takesEffect)
        check "consultation" ((← supports cooperative w prohibited) != consulted)
        check "issue balance" (t.stock == s.stock - (if takesEffect then 1 else 0))
      | .redeem k =>
        let live ← supports cooperative (voucher s k true) canRedeem
        check "redeem log" (t.log.head? == some (e, if live then .paid else .refused))
        check "redeemed cannot be reused" (!t.live.contains k)
      check "no duplicate payments" (t.spent.eraseDups == t.spent)
      check "live/spent disjoint" (t.live.all fun k => !t.spent.contains k)
      count := count + (← visit t initial n)
    return count

def readings : IO Unit := do
  let s : Ledger := {stock := 1}
  let ws := [voucher s "A" false, voucher s "A" true]
  check "effect stable" ((← ok (inquire cooperative ws issued)) == .always)
  check "breach varies" ((← ok (inquire cooperative ws prohibited)) == .varies)
  check "empty alternatives" (failed (inquire cooperative [] issued))
  check "missing findings" (failed (inquire cooperative [{}] prohibited))
  let test := Test.fact "notice"
  let rules : Book := [⟨"a",test,amend⟩, ⟨"b",.neg test,amend⟩]
  check "different support" ((← ok (inquire rules [{judge := fun _ => some true},
    {judge := fun _ => some false}] amend)) == .always)
  let conflict := [Rule.mk "permit" test amend, Rule.mk "ban" test {amend with mode := .mustNot}]
  check "retain conflict" ((← ok (support conflict {judge := fun _ => some true})) == conflict)
  check "same day is not earlier"
    (!(← ok ((Test.before "service" "filing").eval (filing 3 3 1))))

def english : IO Unit := do
  let atoms : List Test := [.fact "אישור", .fact "both hold", .every "panel" "notified",
    .someMember "panel" "voted", .majority "board" "voted", .stock "seats" 3,
    .before "A" "B", .within "A" "B" 17]
  let ts := atoms ++ atoms.map Test.neg ++ atoms.flatMap (fun a =>
    atoms.flatMap fun b => [.both a b, .either a b, .neg (.both a (.neg b))])
  let mut count := 0
  for t in ts do
    for m in [Mode.may, .must, .mustNot, .countsAs] do
      let b : Book := [⟨"test", t, "the reviewer", m, "act"⟩]
      check "round trip" (English.read? (English.render b) == some b)
      count := count+1
  for b in [[], examples, examples.reverse, examples ++ examples] do
    check "whole book" (English.publish? b).isSome
  for name in ["", "   ", "x\"y", "x\nthen \"A\" may \"B\".", "x\r"] do
    check "unsafe name" (English.publish? [⟨"source",.fact name,amend⟩]).isNone
  let good := English.render examples
  for bad in [good ++ ".", good.replace "  more" " more", good.replace " 21 " " 021 ",
      good.replace " must not " " sometimes ", good ++ "\n\nextra"] do
    check "bad grammar" (English.read? bad).isNone
  IO.println s!"{count} generated clause round trips plus whole books and malformed inputs"

end TrialTests

def main : IO Unit := do
  TrialTests.meetings
  TrialTests.filings
  let mut count := 0
  for n in [0:3] do count := count + (← TrialTests.visit {stock := n} n 4)
  IO.println s!"{count} cooperative histories of length 0 to 4"
  TrialTests.readings
  TrialTests.english
  IO.println "Development checks passed."
