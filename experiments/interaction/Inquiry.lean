import Policy

/-! Replay the two requests in books/inquiry.law. The protocol sees
    district, extract and correct. Only the checks read the book's own
    answers to the questions about knowledge and choice. -/
open Law Interaction

namespace Permit

def registers := ["East", "West"]
def decisions := ["grant", "refuse"]

structure Record where
  district : Bool
  extract : String → Bool
  correct : String → Bool
  safe : String → String → Bool
  request : String → Bool
  adaptive : Bool
  fixed : Bool

def records (m : Model) : Except String (List Record) := do
  let (_,rows) ← m.enumerate (m.outputs.map Wire.cell) fun _ state =>
    let answers := m.outputs.filter fun a => state (.cell a)
    let read := fun name args => answers.contains ⟨name,args⟩
    Record.mk (read "district" []) (fun d => read "extract" [d])
      (fun a => read "correct" [a]) (fun d a => read "safe" [d,a])
      (fun d => read "request" [d]) (read "adaptive" []) (read "fixed" [])
  return rows

inductive Report where
  | address (east : Bool)
  | answer (entry : Bool) (privateTip : Option Bool)
  | withheld
  deriving DecidableEq

inductive Service where
  | ordinary
  | tip          -- A private source also reveals whether a grant is correct.
  | unreliable   -- The office may withhold the extract.
  | restricted   -- Only positive entries can be requested.
  deriving DecidableEq

abbrev Office := Layer Record Unit (Option String) Report
abbrev Event := Move Record Unit (Option String) Report

def consult (mode : Service) (s : Record) (d : String) : List Event :=
  let move := fun response => Move.mk s (fun _ : Unit => some d) (fun _ => response)
  let entry := s.extract d
  let tip := if mode == .tip then some (s.correct "grant") else none
  let normal := move (Report.answer entry tip)
  match mode with
  | .ordinary | .tip => [normal]
  | .unreliable => [normal,move .withheld]
  | .restricted => if entry then [normal] else []

/-- Look ahead from the address report. The decision can depend on the
    reply, but the request must be safe before any reply is received. -/
def check (start : Office) (mode : Service) : IO Unit := do
  let addressed := start.step fun h => [⟨h.state,fun _ => none,fun _ => .address h.state.district⟩]
  let ask := fun h : addressed.Point => registers.flatMap (consult mode h.state)
  let after := addressed.step ask
  let safe := fun a => after.knows () fun k => k.state.correct a
  let request := fun d => addressed.secures () ask (fun k => decisions.any fun a => safe a k) (some d)
  let adaptive := addressed.histories.all fun h => registers.any fun d => request d h
  let fixed := registers.any fun d => addressed.histories.all (request d)
  let mut extra := 0
  for h in addressed.histories do
    if mode == .ordinary then
      unless adaptive == h.state.adaptive && fixed == h.state.fixed do
        throw (IO.userError "disagreement with adaptive() or fixed()")
    for d in registers do
      if mode == .ordinary && request d h != h.state.request d then
        throw (IO.userError s!"disagreement with request({d})")
      for k in addressed.replies () ask h (some d) do
        for a in decisions do
          let known := safe a k
          let justified := h.state.safe d a
          if mode == .ordinary && known != justified then
            throw (IO.userError s!"disagreement with safe({d},{a})")
          if known && !justified then extra := extra + 1
  let expected := match mode with
    | .ordinary => (16,true,false,0)
    | .tip => (16,true,true,8)
    | .unreliable => (32,false,false,0)
    | .restricted => (8,false,false,0)
  let result := (after.histories.length,adaptive,fixed,extra)
  unless result == expected do
    throw (IO.userError s!"expected {repr expected}, got {repr result}")
  let name := match mode with
    | .ordinary => "ordinary"
    | .tip => "private tip"
    | .unreliable => "reply may be withheld"
    | .restricted => "request may be unavailable"
  IO.println s!"{name} — {after.histories.length} histories, adaptive {adaptive}, fixed {fixed}, known beyond the official reports {extra}"

end Permit

def main : IO Unit := do
  let source ← IO.FS.readFile "books/inquiry.law"
  let rows ← IO.ofExcept <| (Text.read source).bind Book.build >>= Permit.records
  unless rows.length == 8 do throw (IO.userError "expected eight permit records")
  for mode in [Permit.Service.ordinary,.tip,.unreliable,.restricted] do
    Permit.check (Layer.start rows) mode
