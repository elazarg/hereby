import Protocol
import Policy
import StateReport

/-! Can an amendment change the courier's guarantee while preserving
    all moves, positions, transitions and possible results? -/
open Law Interaction Interaction.Protocol

namespace Receipt

private def checkPlay (m : Machine) (stamped : Bool) : Except String Unit := do
  let start := m.start
  let assigned := start.step (m.moves start)
  let ready := assigned.step (m.moves assigned)
  let final := ready.step (m.moves ready)
  unless [start,assigned,ready,final].map (·.entries.length) == [1,4,4,8] do
    throw "expected four simultaneous choices, a wait and two delivery options"
  let courier := "Courier"
  let desks := ["east","west"]
  let requests := ["request","skip"]

  -- An independent description of every play, including the percept
  -- sets. A missing or duplicated branch must not establish a guarantee.
  let mut traces := #[]
  for h in final.histories do
    let [("wait",[]),("wait",[]),(desk,[])] := h.view "Office"
      | throw "the office remembers only its own choices"
    let [(sent,[]),("wait",[]),(ask,slip)] := h.view courier
      | throw "the courier receives only the initial slip"
    let expected := if ask == "skip" then [] else
      if stamped then ["receipt",desk ++ "Stamp"] else ["receipt"]
    let results := ["filed", if sent == desk then "compliant" else "breach"]
    unless desks.contains desk && requests.contains ask && desks.contains sent &&
        decide (slip.Perm expected) && h.state.terminal && decide (h.state.outcomes.Perm results) do
      throw s!"incorrect receipt or delivery for {desk}, {ask}, {sent}"
    traces := traces.push (desk,ask,sent)
  unless traces.toList.Nodup do throw "duplicate play"

  -- A full view retains the first slip after the blank sealing step.
  -- Two paths can reach the very same desk with different knowledge.
  for h in ready.histories do
    let requested := (h.view courier).any fun (a,_) => a == "request"
    let knows := ready.knows courier (fun t => t.state.name == h.state.name) h
    unless knows == (requested && stamped) do throw "lost recall or disclosed a hidden assignment"
    for r in ["Office",courier] do
      unless ready.knows r (fun t => t.state.menus.lookup r == h.state.menus.lookup r) h do
        throw "the available moves should be known in both editions"

  -- Can a report computed solely from the position reproduce knowledge
  -- of every position question? The amended receipt makes this impossible.
  let position := fun h : ready.Point => h.state.name
  let extended := fun h : ready.Point => (position h, (h.view courier).any (·.1 == "request"))
  unless ready.hasReport courier position == !stamped &&
      ready.hasReport courier extended && ready.hasReport "Office" position do
    throw "wrong test of which records capture knowledge after sealing"

  -- Work backwards over the full layers. Only the courier is controlled.
  let openings := fun result =>
    let goal := fun h : final.Point => h.state.outcomes.contains result
    let deliver := fun h : ready.Point =>
      desks.any fun a => ready.secures courier (m.moves ready) goal a h
    let sealed := assigned.secures courier (m.moves assigned) deliver "wait"
    requests.filter fun a => start.histories.all (start.secures courier (m.moves start) sealed a)
  unless openings "filed" == requests do throw "the courier can always file"
  unless openings "compliant" == (if stamped then ["request"] else []) do
    throw "the courier can guarantee compliance exactly by requesting the named desk"

private def rejects (result : Except String Machine) (expected : String) : Except String Unit :=
  match result with
  | .ok _ => throw s!"expected rejection for {expected}"
  | .error e => unless e.contains expected do throw s!"expected {expected}, got {e}"

def check (source : String) : Except String Unit := do
  let b ← Text.read source
  let named ← Protocol.compile b 10
  let plain ← Protocol.compile b 10 ["Name the desk"]
  let transitions := fun (m : Machine) => m.edges.map fun e => (e.source,e.joint,e.target)
  unless named.initial == plain.initial && named.positions == plain.positions &&
      named.edges.length == 10 && transitions named == transitions plain do
    throw "the amendment changed a position, menu, outcome or physical transition"
  checkPlay named true
  checkPlay plain false
  let reordered := {b with domains := b.domains.map fun (n,vs) => (n,vs.reverse)}
  checkPlay (← Protocol.compile reordered 10) true
  rejects (Protocol.compile b 9) "edge budget"
  rejects (Protocol.compile b 10 ["Open the registry"]) "one initial position"
  rejects (Protocol.compile b 10 ["Assign a desk"]) "no move for Office"
  rejects (Protocol.compile b 10 ["Remember east"]) "one successor"
  let changed := fun (old new : String) => do
    let amended ← Text.read (source.replace old new)
    Protocol.compile amended 10
  rejects (changed "p = @readyEast" "(p = @readyEast or p = @readyWest)") "one successor"
  rejects (changed "if sealed() and a = @wait" "if correct_desk() and a = @wait")
    "cannot depend on"
  rejects (changed "input does(Role,Action) open" "input does(Role,Action) closed") "open input"
  rejects (changed "input current(Position) open"
    "input current(Position) open\nyes current(opening)") "protocol supplies"
  let wrong := source.replace "s:Signal" "s:Noise" ++ "\ntype Noise = receipt, eastStamp, westStamp"
  rejects (Protocol.compile (← Text.read wrong) 10) "expected definition sees"
  rejects (Protocol.compile (← Text.read (source ++ "\ninput external()")) 10) "missing required"
  rejects (Protocol.compile (← Text.read (source ++ "\ninput external() open")) 10) "unsettled external"

end Receipt

def main : IO Unit := do
  IO.ofExcept <| Receipt.check (← IO.FS.readFile "experiments/interaction/receipt.law")
  IO.println "Receipt passed. Same 8 plays. Compliance needs a requested stamp. The position alone then loses knowledge."
