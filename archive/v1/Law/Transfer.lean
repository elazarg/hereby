import Law.Office

namespace Law.Transfer
open Law.Rel Law.Draft Law.Continuations

def render (m : Machine) : String :=
  let hdr := if m.menu.isEmpty then "No actions" else "Actions " ++ namesText m.menu
  String.intercalate "\n" <| hdr :: m.nodes.zipIdx.flatMap fun (n,i) =>
    [s!"State {i}"] ++ (n.report.map fun v => "  Report " ++ v) ++
    ((m.menu.zip n.edges).map fun (a,e) =>
      "  On " ++ quote a ++ (match e.reply with
        | none => " refuse"
        | some reply => " reply " ++ quote reply) ++ s!" and enter {e.next}")

private def decodeEdge (line action : String) : Except String Edge := do
  let fields := line.splitOn "\""
  let (r,tail) ← match fields with
  | ["  On ",a,x] => do
    if a != action then throw "unexpected action"
    pure (none,(x.dropPrefix " refuse and enter ").toString)
  | ["  On ",a," reply ",v,x] => do
    unless a == action && validName v do throw "unexpected action or reply"
    pure (some v,(x.dropPrefix " and enter ").toString)
  | _ => throw "bad action"
  return ⟨r,← needSome "missing successor" tail.toNat?⟩

def decode (s : String) : Except String Machine := do
  let hd :: rest := s.splitOn "\n" | throw "missing menu"
  let menu ← if hd == "No actions" then pure [] else
    needSome "invalid menu" (names? (hd.dropPrefix "Actions ").toString)
  if !unique menu then throw "duplicate action"
  let mut ns := #[]
  let mut reports := #[]
  let mut edges := #[]
  let mut started := false
  for l in rest do
    if l.startsWith "State " then
      if started then ns := ns.push (Node.mk reports.toList edges.toList)
      started := true
      reports := #[]
      edges := #[]
    else if l.startsWith "  Report " then
      let v := (l.dropPrefix "  Report ").toString
      unless !v.isEmpty && Law.English.printable v do throw "invalid report"
      reports := reports.push v
    else
      let a ← needSome "unexpected action" menu[edges.size]?
      edges := edges.push (← decodeEdge l a)
  if !started then throw "missing states"
  let m := Machine.mk menu ((ns.push ⟨reports.toList,edges.toList⟩).toList)
  for (node,i) in m.nodes.zipIdx do
    unless node.edges.length == menu.length do throw "incomplete row"
    for e in node.edges do
      if e.next >= m.nodes.length || (e.reply.isNone && e.next != i) then throw "invalid transition"
  if render m != s then throw "noncanonical table"
  return m

structure Published where
  table : Machine
  round : decode (render table) = .ok table

theorem injective {a b : Published} (h : render a.table = render b.table) :
    a.table = b.table := by
  have e := a.round
  rw [h,b.round] at e
  exact (Except.ok.inj e).symm

def publish (m : Machine) : Except String Published := do
  match h : decode (render m) with
  | .ok n =>
    if e : n = m then return ⟨m,by rw [e] at h; exact h⟩
    else throw "public interface changed"
  | .error msg => throw msg

def explain (m : Machine) (s : Nat) (q : Script) : Except String (List String) := do
  unless m.states.contains s do throw "unknown state"
  let mut lines := []
  let mut pos := s
  for a in q do
    unless m.menu.contains a do throw ("unknown action " ++ a)
    let e := m.act pos a
    lines := lines ++ [s!"State {pos}"] ++ (m.see pos).map ("  Report " ++ ·) ++
      [quote a ++ " → " ++ ((e.reply.map quote).getD "refused")]
    pos := e.next
  return lines ++ [s!"State {pos}"] ++ (m.see pos).map ("  Report " ++ ·)

end Law.Transfer
