import Law.Anchors

/-! Check the static witness analysis against finite derivations. There
    are two base clauses and one inductive clause. Each base and the
    inductive clause can supply any subset of three slots directly.
    The recursive call can rename or identify any of the three slots. -/
open Law.Rel Law.Layers

private def slots := ["x","y","z"]

private def select (mask : Nat) : Names :=
  slots.zipIdx.filterMap fun (x,i) => if mask.testBit i then some x else none

private def tests (direct : Names) : List Guard :=
  slots.map fun x => if direct.contains x then .ask true ⟨"given",[x]⟩ else .same true x x

/-- Track one concrete derivation at a time. Stop when a set of slots
    recurs. With three slots there can be at most eight distinct sets. -/
private def allDepths (base step actual : Names) : List Names := Id.run do
  let mut seen := []
  let mut supported := base
  for _ in [:8] do
    if seen.contains supported then break
    seen := supported :: seen
    let fromCall := (slots.zip actual).filterMap fun (x,y) =>
      if supported.contains x then some y else none
    supported := slots.filter fun x => step.contains x || fromCall.contains x
  return seen

def main : IO Unit := do
  let frame : Frame := ⟨[("items",["a","b"])],[]⟩
  let head : Atom := ⟨"chain",slots⟩
  let given : Atom := ⟨"given",["x"]⟩
  let initial := inputs [given]
  let choices := (List.range 8).map select
  let maps := slots.flatMap fun a => slots.flatMap fun b => slots.map fun c => [a,b,c]
  let mut count := 0
  for actual in maps do
    for step in choices do
      for base in choices do
        for alt in choices do
          let p : Program := {
            roles := slots.map (·,"items"), inputs := [given], outputs := [head], policy := some .sorts
            rules := [⟨"Base",tests base,head⟩, ⟨"Alternative",tests alt,head⟩,
              ⟨"Step",.ask true ⟨"chain",actual⟩ :: tests step,head⟩] }
          let .ok known := anchors frame p initial | throw (IO.userError "anchor analysis")
          let alternatives := (known.lookup head.name).getD [[]]
          let guaranteed := slots.filter fun x => alternatives.all (·.contains x)
          let paths := allDepths base step actual ++ allDepths alt step actual
          let common := slots.filter fun x => paths.all (·.contains x)
          unless guaranteed == common do throw (IO.userError "wrong witness guarantees")
          count := count + 1
          -- Project just one argument out of an ordinary downstream call.
          for x in slots do
            let result := Atom.mk "probe" (slots.erase x)
            let q : Program := {p with
              inputs := [head], outputs := [result],
              rules := [⟨"Hide",[.ask true head],result⟩]}
            unless (anchors frame q known).isOk == guaranteed.contains x do
              throw (IO.userError "projection disagrees with guarantee")
  IO.println s!"{count} witness analyses · {3*count} projections · all guarantees match finite derivations"
