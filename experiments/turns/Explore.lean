import Law.AuditReport
import Lean.Data.Json

/-! Experimental interpretation of a checked book as a finite transition system.
    The book defines legal plays, all successor facts and the terminal winner.
    No board, movement rules, persistence or turn switching here. -/
open Law.Book Law.Rel Law.Draft
open Lean (Json toJson)

private abbrev Position := List (String × Names)

private def normalize (facts : List Atom) : Position :=
  ((facts.eraseDups.mergeSort (fun a b => a.text ≤ b.text)).map fun a => (a.name,a.args))

private def need (ok : Bool) (why : String) : Except String Unit :=
  unless ok do throw why

private def moves := (Action.mk .may "player" "play" none "move" none).atom

private def prepare (d : Checked) : Except String Position := do
  let p := d.plan
  let [row] := p.rows | throw "expected one opening position"
  need (p.middle.isNone && p.last.isNone && p.step.isNone && p.coverage.isEmpty &&
    d.source.fund.isNone && d.source.evidence.fields.isEmpty) "expected one total rule stage"
  let state := (d.source.facts.filter Fact.varies).map Fact.sig
  need (state.contains ⟨"turn",["player"]⟩) "missing turn"
  let players ← p.program.domain "player"
  need (((p.base.frame.domains.lookup players).getD []).length == 2) "expected two players"
  need (p.program.outputs.contains moves && p.program.outputs.contains ⟨"winner",["player"]⟩)
    "missing play or winner"
  need (p.base.fixed.all fun (a,_) => !state.any (·.name == a.name)) "state in fixed evidence"
  for a in state do
    need (p.base.closed.contains a.name) ("open state relation " ++ a.name)
    need (p.program.outputs.contains ⟨"next " ++ a.name,"move" :: a.args⟩) ("missing next " ++ a.name)
  for a in p.program.outputs.filter (·.name.startsWith "next ") do
    need (state.any fun s => a.name == "next " ++ s.name) ("unknown update " ++ a.name)
  return normalize ((row.facts.filter Prod.snd).map Prod.fst)

private structure Node where
  turn : String
  winner : Option String
  edges : List (String × Position)

private def evaluate (d : Checked) (state : Position) : Except String Node := do
  let p := d.plan
  let [[turn]] := state.filterMap (fun (k,v) => if k == "turn" then some v else none)
    | throw "expected exactly one player to move"
  let r : Record := {p.base with fixed := p.base.fixed ++ state.map fun (k,v) => (⟨k,v⟩,true)}
  r.check p.program
  for f in d.source.facts do
    if let some role := f.single then
      Law.Columns.Single.check ⟨role,f.sig.name,f.sig.args.erase role⟩ p.program r
  let (hits,_) ← p.initial r
  let facts := Law.Layers.tuples hits
  let plays := facts.filter (·.name == moves.name)
  let winners := (facts.filter (·.name == "winner")).flatMap Atom.args
  need (if plays.isEmpty then winners.length == 1 else winners.isEmpty) "dead end or premature winner"
  need (plays.all fun a => a.args.head? == some turn) "out of turn"
  let legal := plays.filterMap (·.args[1]?)
  let updates := facts.filter (·.name.startsWith "next ")
  need (updates.all fun a => legal.contains (a.args.headD "")) "update for illegal play"
  let edges := legal.map fun move =>
    let next := updates.filterMap fun a =>
      if a.args.head? == some move then some (Atom.mk (a.name.dropPrefix "next ").toString (a.args.drop 1))
      else none
    (move, normalize next)
  return ⟨turn,winners.head?,edges⟩

private def explore (d : Checked) : Except String Json := do
  let mut states := #[← prepare d]
  let mut nodes := #[]
  for i in [:4096] do
    let some s := states[i]? | break
    let n ← evaluate d s
    let mut edges := #[]
    for (move,next) in n.edges do
      let id := states.idxOf next
      if id == states.size then states := states.push next
      edges := edges.push (move,id)
    nodes := nodes.push <| Json.mkObj [("state",toJson s),("turn",toJson n.turn),
      ("winner",toJson n.winner),("edges",toJson edges)]
  need (states.size == nodes.size) "exploration limit exceeded"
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
