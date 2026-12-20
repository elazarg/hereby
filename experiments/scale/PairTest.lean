import LawSearch.Pair

namespace Law.Diagram
open Law

/-- All nonempty domains and all Boolean reports and promises over two
    bits. Test against truth tables independent of the diagram operations.
    Reserve three levels to simulate already-bound report placeholders. -/
private def tables : Except String Unit := do
  let x := Parameter.finding "x"
  let y := Parameter.finding "y"
  let bits := #[x,y]
  let row := fun (on : List Parameter) =>
    2 * (on.contains x).toNat + (on.contains y).toNat
  let work : Build (Array Nat) := do
    let mut roots := #[]
    for i in [:16] do
      let bit := fun j => (i.testBit j).toNat
      let low ← branch 4 (bit 0) (bit 1)
      let high ← branch 4 (bit 2) (bit 3)
      roots := roots.push (← branch 3 low high)
    return roots
  let (roots,store) ← work.run {}
  for domain in [1:16] do
    let d : Result := ⟨store,bits,3,roots[domain]!,roots.toList⟩
    for report in [:16] do
      for question in [:16] do
        let distinguishes := fun a b => domain.testBit a && domain.testBit b &&
          (report.testBit a == report.testBit b) && (question.testBit a != question.testBit b)
        let expected := (List.range 4).any fun a => (List.range 4).any (distinguishes a)
        let found ← d.separate [roots[report]!] [roots[question]!]
        unless found.isSome == expected do
          throw s!"paired search differs at {domain}, {report}, {question}"
        if let some (a,b) := found then
          unless (a ++ b).all bits.contains && a.Nodup && b.Nodup && distinguishes (row a) (row b) do
            throw "invalid paired assignment"

/-- Equality on 100 individual bits entails equality of their parity.
    Omitting one bit admits a separating pair. The construction must
    fit in linear space on this family. -/
private def parity : Except String Unit := do
  let n := 100
  let ps := ((List.range n).map fun i => Parameter.finding s!"p{i}").toArray
  let work : Build (List Nat × Nat × List Nat) := do
    let xs ← (List.range n).mapM (fun i => branch i 0 1)
    let grouped ← (xs.zip (xs.drop (n/2))).mapM (fun (x,y) => ops.diff x y)
    return (xs, ← xs.reverse.foldlM ops.diff 0,grouped)
  let ((xs,q,grouped),store) ← work.run {budget := 20*n}
  let d : Result := ⟨store,ps,0,1,q :: xs ++ grouped⟩
  if (← d.separate xs (q :: xs)).isSome then throw "visible parity changed"
  let some (a,b) ← d.separate xs.dropLast [1,q] | throw "missing parity witness"
  unless a == [.finding s!"p{n-1}"] && b == [] do throw "wrong differing bit"
  -- A report pairs bit i with bit i+50. Keep each pair together even
  -- when the input order places all the first bits before the others.
  let some (left,right) ← d.separate grouped [xs.head!] | throw "missing grouped witness"
  for k in grouped do
    unless (← d.eval left.contains k) == (← d.eval right.contains k) do
      throw "grouped report changed"
  if (← d.eval left.contains xs.head!) == (← d.eval right.contains xs.head!) then
    throw "grouped witness preserved the question"
  let tight := {d with store := {store with budget := store.nodes.size}}
  let .error "diagram node budget exhausted" := tight.separate xs [q]
    | throw "paired search failed to enforce its budget"
  let .error _ := d.separate [] [2*(store.nodes.size+1)] | throw "invalid root accepted"
  let .error _ := {d with offset := 1}.separate xs [q] | throw "unbound report accepted"
  let .error _ := {d with domain := 0}.separate xs [q] | throw "empty domain accepted"

def testPair : IO Unit := do
  IO.ofExcept tables
  IO.ofExcept parity
  IO.println "Paired diagrams agree on 3,840 truth tables and a 100-bit parity test."

end Law.Diagram
