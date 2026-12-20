import LawSearch.Diagram

/-! Compare two independent, admitted records on a diagram's output ports.
    A fresh store interleaves the two copies of each parameter. A block of
    all left bits followed by all right bits can cost exponential space
    even when the only test is equality of the records. -/
namespace Law.Diagram
open Law

/-- Keep each report's dependencies together where possible. Otherwise
    a table of independent reports can require remembering *all* first
    arguments before reaching any second arguments. Earlier ports get
    priority. A variable must also precede every variable below it in
    any live path, even when those two levels occur in several ports. -/
private def order (d : Result) (roots : List Nat) : Except String (List Nat × List Nat) := do
  let mut priority : Std.HashMap Nat Nat := ∅
  for (k,i) in roots.zipIdx.reverse do
    if k / 2 > d.store.nodes.size then throw "invalid diagram edge"
    priority := priority.insert (k/2) i
  let mut live := []
  let mut ranks : Std.HashMap Nat Nat := ∅
  let mut below : Std.HashMap Nat (List Nat) := ∅
  -- Parents occur after both children in the store.
  for j in [:d.store.nodes.size] do
    let k := d.store.nodes.size - j
    let some p := priority[k]? | continue
    let n := d.store.nodes[k-1]!
    live := k :: live
    ranks := ranks.insert n.level (min p (ranks.getD n.level p))
    for c in [n.low / 2, n.high / 2] do
      if c == 0 then continue
      unless c < k do throw "invalid diagram edge"
      let child := d.store.nodes[c-1]!.level
      unless n.level < child do throw "unordered diagram"
      below := below.insert n.level (child :: below.getD n.level [])
      priority := priority.insert c (min p (priority.getD c p))
  -- Propagate the earliest requested priority up all paths. Ties retain
  -- source order, so every parent stays strictly before its children.
  let levels := ranks.keys.mergeSort (· ≥ ·)
  for i in levels do
    let p := (below.getD i []).foldl (fun a j => min a ranks[j]!) ranks[i]!
    ranks := ranks.insert i p
  return (live,levels.mergeSort fun i j =>
    ranks[i]! < ranks[j]! || (ranks[i]! == ranks[j]! && i ≤ j))

private def mismatch (d : Result) (summary questions : List Nat) : Build (Nat × Array Parameter) := do
  let (live,levels) ← ofExcept (Evaluation.validate .diagram (order d (d.domain :: summary ++ questions)))
  let mut ps := #[]
  let mut rank : Std.HashMap Nat Nat := ∅
  for i in levels do
    if i < d.offset then throw (Failure.invalid .diagram "unbound report")
    let some p := d.levels[i-d.offset]? | throw (Failure.invalid .diagram "invalid diagram level")
    rank := rank.insert i (2 * ps.size)
    ps := ps.push p
  -- Copy the uncomplemented node once, restoring the sign on each read.
  let copy := fun (ids : Std.HashMap Nat (Nat × Nat)) k =>
    let (x,y) := ids[k/2]!
    (x ^^^ (k % 2),y ^^^ (k % 2))
  let mut ids := Std.HashMap.ofList [(0,(0,0))]
  for k in live do
    let n := d.store.nodes[k-1]!
    let (a,b) := copy ids n.low
    let (c,e) := copy ids n.high
    let i := rank[n.level]!
    ids := ids.insert k (← branch i a c, ← branch (i+1) b e)
  let (a,b) := copy ids d.domain
  if a == 0 then throw Failure.inconsistent
  let reports := summary.map (copy ids)
  -- Start at the latest variables, so equality on a list of individual
  -- bits builds a chain of shared suffixes in linear space.
  let store ← get
  let first := fun (p : Nat × Nat) => (store.read p.1).level
  let mut same := 1
  for (x,y) in (reports.filter (·.1 ≥ 2)).mergeSort (fun p q => first p ≥ first q) do
    same ← ops.conj same (inv (← ops.diff x y))
  let compatible ← ops.conj (← ops.conj same a) b
  -- Compatibility is symmetric. Any differing answer has an orientation
  -- in which the first record says yes and the second says no.
  let visible := Std.HashSet.ofList (summary.map (· / 2))
  for k in questions do
    if k < 2 || visible.contains (k/2) then continue
    let (x,y) := copy ids k
    let differs ← ops.conj (← ops.conj compatible x) (inv y)
    if differs != 0 then return (differs,ps)
  return (0,ps)

/-- Return the true parameters of a pair with equal reports and at least
    one differing answer. Skipped bits in either copy default to false.
    The paired construction has the same node and cache limits as the
    source diagram. Exhausting either limit is an error. -/
def Result.separate (d : Result) (summary questions : List Nat) :
    Except String (Option (List Parameter × List Parameter)) := do
  let ((root,ps),store) ← (mismatch d summary questions).run {budget := d.store.budget}
  if root == 0 then return none
  let mut k := root
  let mut left := []
  let mut right := []
  for _ in [:2*ps.size+1] do
    if k == 1 then return some (left,right)
    if k == 0 then throw "empty separating path"
    let n := store.read k
    if n.low == 0 then
      let some p := ps[n.level / 2]? | throw "invalid paired level"
      if n.level % 2 == 0 then left := p :: left else right := p :: right
      k := n.high
    else k := n.low
  throw "unordered paired diagram"

end Law.Diagram
