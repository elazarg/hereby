import LawSearch.Reduce

/-! Read every output and every distinct ground under all settings of
    each small schedule. The reference runs the expanded program and
    projects the resulting truth table directly. -/

namespace Law.Diagram
open Law

private def compare (s : Schedule) (o : Law.Options) : Except String Nat := do
  let m ← s.expand
  m.checkOptions o
  let ports := m.outputs.map Wire.cell ++ m.grounds.map Wire.ground
  let d ← interpret s ports o
  let compact ← reduce s {o with hide := [], someOf := []}
  -- The cofactor argument in ScopeLaw.eliminate_node needs the child
  -- functions to be independent of their parent's bit. Check the order
  -- even on paths that the admissibility test will later rule out.
  for (node,i) in d.store.nodes.zipIdx do
    for child in [node.low,node.high] do
      if child < 2 then continue
      unless child / 2 ≤ i && (d.store.read child).level > node.level do
        throw "diagram edge violates construction or variable order"
  let ps := m.parameters (m.circuit.map Assignment.target) o
  unless d.levels.size == ps.length && ps.all d.levels.contains do
    throw s!"roster differs from replay, expected {ps} got {d.levels}"
  unless d.outputs.length == ports.length do throw "wrong number of ports"
  if ps.length > 8 then throw "fixture too large for differential check"
  let (hidden,_) := Law.Options.partition (o.hide ++ o.someOf) ps
  let mut checked := 0
  for on in Decision.settings ps do
    let w := Decision.overlay ps on.contains o.base
    if m.admissible.eval w then
      let x := compact.run w
      let y := m.run w
      unless ports.all (fun k => x k == y k) do throw s!"compiled scope changed a port on {on}"
    -- Test every setting of the hidden bits, too. The projected diagram
    -- must give the same answer for every such completion.
    let rows := (Decision.settings hidden).filterMap fun vs => do
      let v := Decision.overlay hidden vs.contains w
      guard (m.admissible.eval v)
      return m.run v
    unless (← d.eval w d.domain) == !rows.isEmpty do throw s!"wrong domain on {on}"
    if rows.isEmpty then continue
    for (k,root) in ports.zip d.outputs do
      let expected := if o.someOf.isEmpty then rows.all (· k) else rows.any (· k)
      unless (← d.eval w root) == expected do
        throw s!"expected {expected} on {on} at {repr k}"
      checked := checked + 1
  return checked

private def check (name source : String) (options : List Law.Options := [{}]) : IO Nat := do
  let b ← IO.ofExcept (Text.read source)
  let s ← IO.ofExcept ((b.requestRelations (b.relations.map Relation.name)) >>= Book.Request.reference)
  let mut checked := 0
  for o in options do
    let n ← IO.ofExcept ((compare s o).mapError fun msg => s!"{name} · {msg}")
    checked := checked + n
  return checked

def test : IO Unit := do
  let book := fun name => IO.FS.readFile s!"books/{name}.law"
  let watch ← IO.ofExcept (Text.read (← book "watch") >>= Book.build)
  let shift := Parameter.finding "shift"
  let direct ← IO.ofExcept (evaluate watch [.param shift,.param (.provision "Night duty")])
  let [x,1] := direct.outputs | throw (IO.userError "lost a pinned parameter")
  unless direct.levels == #[shift] && (← IO.ofExcept (direct.classify x)) == "depends" do
    throw (IO.userError "slicing dropped a requested parameter")
  if (evaluate watch [.param (.finding "missing")]).isOk then throw (IO.userError "unknown input")
  -- A choice of interpretation and a repeal stay fixed across alternatives.
  let mut n ← check "review" (← book "review")
    [{vary := ["Correction","Independent access"]},{repeal := ["Independent access"]}]
  n := n + (← check "nested inquiries" (← book "inquiry"))
  n := n + (← check "market" (← book "market") [{hide := ["pass"]},{someOf := ["pass"]}])
  n := n + (← check "dispatch" ((← book "dispatch") ++ "
define reroute()
  under Move if across some (called(@North), called(@East)) (deliver(@North))
define same()
  under Reading if across every record matching (northern() with eastern(), western()) (deliver(@East))")
    [{},{hide := ["north"]},{someOf := ["north","east"]}])
  n := n + (← check "aliases and signed comparison" ((← book "watch") ++ "
define balance()
  under Signed if count k:Keeper (assigned(k)) < 2 * count k:Keeper (assigned(k) and k = @Bo)
define evidence()
  under Record if across every (assigned(@Ada)) matching (assigned(@Bo)) (balance())"))
  n := n + (← check "providers" ((← book "mandate") ++ "
define reported()
  under Signal if across every record matching (effective(@Thu)) (effective(@Thu))
define partial_answer()
  under Wednesday if across some (begins(@Wed)) (inactive(@Thu))
define known()
  under Review if across every record (review(@Thu))"))
  n := n + (← check "empty match and asymmetric reports" "input x() open
input y() open
input low() closed
define vacuous()
  under Empty if across every record matching (x() with low()) (low())
define possible()
  under Exists if across some (x()) matching (x() with y()) (x())")
  -- z is used solely in the admission test. A whole record can change
  -- it to accompany x, but a partial replacement cannot.
  n := n + (← check "domain only" "input x() open
input y() open
input z() open
assume (x() and y() and z()) or (not x() and not y() and not z())
define whole()
  under Whole if across some record (x())
define local_change()
  under Partial if across some (x(),y()) (x())")
  n := n + (← check "repeated writes" "input seed() open
define live()
  under Base if seed()
  under Repeat if live()
define derived()
  under Provenance if applies \"Repeat\" live()
define visible()
  under Read if across some record matching (derived()) (live())" [{vary := ["Base","Repeat"]}])
  IO.println s!"Diagram agrees with explicit replay on {n} output and ground evaluations."

end Law.Diagram
