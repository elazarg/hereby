import Diagram
import Law.Output

/-! A self-contained conditional answer. The construction store also
    contains temporary nodes for reports and hidden assignments. Export
    only reachable nodes, renumbering after projection. -/
namespace Diagram
open Law
open Lean (Json toJson)

private def renumber (ids : Std.HashMap Nat Nat) (edge : Nat) : Except String Nat := do
  if edge < 2 then return edge
  let some base := ids[edge / 2]? | throw "invalid diagram edge"
  return 2 * base + edge % 2

def Result.encode (d : Result) (target : Atom) (grounds : List Ground)
    (o : Law.Options := {}) : Except String Json := do
  let mut live := Std.HashSet.ofList ((d.domain :: d.outputs).map (· / 2))
  for j in [:d.store.nodes.size] do
    let k := d.store.nodes.size - j
    if live.contains k then
      let n := d.store.nodes[k-1]!
      live := (live.insert (n.low / 2)).insert (n.high / 2)
  let hidden := o.hide ++ o.someOf
  let mut levels : Std.HashMap Nat Nat := ∅
  let mut ps := #[]
  for (p,i) in d.levels.zipIdx do
    if let .finding name := p then
      if hidden.contains name then continue
    levels := levels.insert (d.offset+i) ps.size
    ps := ps.push (Json.mkObj [Law.Output.parameter p])
  let mut ids : Std.HashMap Nat Nat := ∅
  let mut nodes := #[]
  for (n,i) in d.store.nodes.zipIdx do
    if live.contains (i+1) then
      let some level := levels[n.level]? | throw "hidden bit escaped projection"
      let low ← renumber ids n.low
      let high ← renumber ids n.high
      nodes := nodes.push #[level,low,high]
      ids := ids.insert (i+1) nodes.size
  let answer :: rest ← d.outputs.mapM (renumber ids) | throw "no diagram output"
  unless rest.length == grounds.length do throw "mismatched ground outputs"
  let reasons := (grounds.zip rest).map fun (g,k) =>
    Json.mkObj [("label",toJson g.label),("witnesses",toJson g.witnesses),("answer",toJson k)]
  return Json.mkObj [("format",toJson "law.diagram/0"),("target",toJson target.text),
    ("parameters",toJson ps),("all",toJson o.hide),("some",toJson o.someOf),
    ("vary",toJson o.vary),("without",toJson o.repeal),
    ("nodes",toJson nodes),("domain",toJson (← renumber ids d.domain)),
    ("answer",toJson answer),("grounds",toJson reasons)]

end Diagram
