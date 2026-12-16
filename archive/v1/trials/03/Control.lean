import Law.Inquiry
import Law.Delegation

open Law Law.Draft Law.Inquiry
namespace Controls

def expect (b : Bool) (failure : String) : IO Unit :=
  unless b do throw (IO.userError failure)

def unpack (v : Except String α) : IO α :=
  match v with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def bad (v : Except String α) : Bool := match v with
  | .ok _ => false
  | .error _ => true

def documents : IO Unit := do
  let input ← IO.FS.readFile "examples/review.law"
  let d ← unpack (load input)
  expect (printLines d.lines ++ "\n" == input) "published whitespace"
  expect (readLines (printLines d.lines) == some (d.lines.map Subtype.val)) "round trip"
  for broken in [
    input.replace "  \"the claim is timely\"" "  clause \"missing\"",
    input.replace "  \"the claim is timely\"" "  clause \"Filed directly\"",
    input.replace "  \"the claim is timely\"" "  clause \"Do not publish\"",
    input.replace "Filed through an agent" "Filed directly",
    input.replace "Office A" "Office B",
    input.replace "  \"the record is confidential\"\n" "",
    input.replace " holds when all apply" " holds in any case",
    input.replace "  not " "  maybe ",
    "  \"orphan\"\n" ++ input, input ++ "\n", ""] do
      expect (bad (load broken)) "accepted a malformed document"
  let terms := [Term.finding "התראה", .use "A", .minimum "balance" 12, .earlier "x" "y"]
  for t in terms do
    for sign in [true,false] do
      let x := Line.test sign t
      expect (parseLine (say x) == some x) "lost term"
  for s in ["dispute \"x\"\nyes \"x\"", "day \"x\" 01", "default no \"x\" under \"Z\"",
      "yes \"x\"\nno \"x\"", "balance \"b\" -1", "no \"\""] do
    expect (bad (parse s)) "accepted bad evidence"
  expect (bad (rows d.book {})) "missing data defaulted"
  let file ← unpack (parse (← IO.FS.readFile "examples/review.case"))
  let rs ← unpack (rows d.book file)
  let effects := (d.book.map Rule.effect).eraseDups
  let [a,b,c,e] := effects | throw (IO.userError "wrong effects")
  expect (rs.length == 4 && verdict rs a == some .always && (common rs a).isEmpty) "no shared rule"
  expect (verdict rs b == some .varies && (pivot rs file.disputed b 0).isSome &&
    (pivot rs file.disputed b 1).isNone) "wrong pivotal finding"
  expect (verdict (rs.filter (follows file.defaults)) b == some .never &&
    verdict rs b == some .varies) "default changed evidence"
  expect ((rs.filter (conflict · c)).length == 2 && common rs e == ["Access"]) "conflicts lost"
  expect (bad (rows [] {disputed := (List.range 13).map toString})) "missing demonstration limit"

def pivots : IO Unit := do
  let keys := ["x","y","z"]
  let e : Effect := ⟨"X", .must, "file"⟩
  for mask in [0:256] do
    let rs := (completions keys).zipIdx.map fun (xs,i) =>
      Row.mk xs (if mask.testBit i then [⟨"one",.fact "dummy",e⟩] else [])
    for (key,i) in keys.zipIdx do
      let differs := fun (a b : Row) =>
        states a e != states b e && keys.all fun k =>
          (a.values.lookup k != b.values.lookup k) == (k == key)
      let slow := rs.any fun r => rs.any (differs r)
      let got := pivot rs keys e i
      expect (slow == got.isSome) "incorrect pivot search"
      if let some (a,b) := got then expect (differs a b) "incorrect pair"
  IO.println "All 256 Boolean functions on three disputes matched pairwise search."

open Law.Delegation

def attempts : IO Unit := do
  let actors := [0,1,2]
  let choices := actors.flatMap fun x =>
    [Event.revoke x, .exercise x] ++ actors.flatMap fun y => [.grant x y, .delegate x y]
  let mut n := 0
  for a in choices do
    for b in choices do
      for c in choices do
        let log := [a,b,c]
        let rs := replies .vacant log
        let paid := rs.filter fun r => match r with
          | .exercisedFor _ => true
          | _ => false
        expect (paid.length ≤ 1) "exercise repeated"
        expect ((position log == .used) == !paid.isEmpty) "wrong status"
        if rs[2]? == some .refused then
          expect (position log == position [a,b]) "state changed on refusal"
        n := n+1
  IO.println s!"Checked {n} three-event histories."

end Controls

def main : IO Unit := do
  Controls.documents
  Controls.pivots
  Controls.attempts
  IO.println "Development controls passed."

#print axioms Law.Draft.injective
#print axioms Law.Draft.same_book
#print axioms Law.Delegation.exact
#print axioms Law.Delegation.audit_gap
