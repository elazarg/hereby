import Law.AuditReport
import Law.Steps
import Lean.Data.Json

/-! Experimental interpretation of a checked book as a finite transition system.
    The book defines legal plays, all successor facts and the terminal winner.
    No board, movement rules, persistence or turn switching here. -/
open Law.Book Law.Rel Law.Draft
open Lean (Json toJson)

private def moves := (Action.mk .may "player" "play" none "move" none).atom

/-- The adapter names every binding. The execution engine uses no reserved
    names and has no board, move generator or turn-switching convention. -/
private def contract : Steps.Contract where
  admission := .choose ⟨"turn",["player"]⟩ moves ⟨"winner",["player"]⟩
  writes := [
    ⟨⟨"lantern",["square"]⟩,⟨"next lantern",["move","square"]⟩⟩,
    ⟨⟨"dark",["square"]⟩,⟨"next dark",["move","square"]⟩⟩,
    ⟨⟨"turn",["player"]⟩,⟨"next turn",["move","player"]⟩⟩]

private def explore (d : Checked) : Except String Json := do
  let machine ← Steps.compile d contract
  unless d.plan.rows.length == 1 do throw "expected one opening position"
  let players ← d.plan.program.domain "player"
  unless ((d.plan.base.frame.domains.lookup players).getD []).length == 2 do throw "expected two players"
  let opening ← machine.start 1
  let mut states := #[opening.state]
  let mut nodes := #[]
  for i in [:4096] do
    let some s := states[i]? | break
    let node ← machine.inspect s
    let [[turn]] := (s.filter (·.name == "turn")).map Atom.args | throw "missing turn"
    let winner := node.terminal.bind (·.args.head?)
    let mut edges := #[]
    for choice in node.choices do
      let [_,move] := choice.args | throw "expected one destination"
      let next := (← Steps.step node choice).after.state
      let id := states.idxOf next
      if id == states.size then states := states.push next
      edges := edges.push (move,id)
    let state := s.map fun a => (a.name,a.args)
    nodes := nodes.push <| Json.mkObj [("state",toJson state),("turn",toJson turn),
      ("winner",toJson winner),("edges",toJson edges)]
  unless states.size == nodes.size do throw "exploration limit exceeded"
  return Json.arr nodes

private def get (v : Except String α) : IO α := do
  match v with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

def main (args : List String) : IO Unit := do
  let [file,out] := args | throw (IO.userError "pass book and output")
  let src ← IO.FS.readFile file
  let d ← get (Surface.read src)
  for lang in [Surface.Language.en, .he] do
    let copy ← get (Surface.read (← get (Surface.print d lang)).text)
    unless d.source == copy.source do throw (IO.userError "position rules changed in print")
  let result ← get (explore d)
  IO.FS.writeFile out result.compress
