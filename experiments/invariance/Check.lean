import Law

/-! A finite measurement audit of two independently encoded books.
The value map acts on typed data and output coordinates. Each book
executes its own rules, including its own thresholds and assumptions. -/
open Law
namespace Invariance

structure Plan where
  scales : List (String × String × Rat) := []
  shifts : List (String × Rat) := []
  ranks : List String := []

private def fraction (s : String) : Except String Rat := do
  let (x,y) ← match s.splitOn "/" with
    | [x] => pure (x,"1")
    | [x,y] => pure (x,y)
    | _ => throw s!"expected a ratio, got {s}"
  let some n := x.toInt? | throw s!"expected an integer numerator, got {x}"
  let some d := y.toNat? | throw s!"expected a natural denominator, got {y}"
  unless d > 0 do throw "expected a positive denominator"
  return (n : Rat) / d

def parse : List String → Except String Plan
  | [] => pure {}
  | "--scale" :: axis :: target :: f :: tail => do
    let p ← parse tail
    let scale ← fraction f
    unless scale > 0 do throw "conversion factor must be positive"
    return {p with scales := (axis, target, scale) :: p.scales}
  | "--shift" :: axis :: k :: tail => do
    let p ← parse tail
    return {p with shifts := (axis,← fraction k) :: p.shifts}
  | "--ordinal" :: axis :: tail => do
    let p ← parse tail
    return {p with ranks := axis :: p.ranks}
  | flag :: _ => throw s!"unknown or incomplete option {flag}"

private def Plan.target (p : Plan) (axis : String) :=
  ((p.scales.lookup axis).map Prod.fst).getD axis

private def Plan.factor (p : Plan) (axis : String) :=
  ((p.scales.lookup axis).map Prod.snd).getD 1

private def Plan.dimension (p : Plan) : SortSpec → SortSpec
  | .unit u => .unit (UnitExpr.normalize ⟨u.numerator.map p.target,u.denominator.map p.target⟩)
  | .point axis => .point (p.target axis)
  | other => other

private def nat (v : String) : Except String Nat := do
  let some n := v.toNat? | throw s!"expected a natural value, got {v}"
  return n

private def convert (scale shift : Rat) (v : String) : Except String String := do
  let y : Rat := scale * (← nat v) + shift
  unless y.den == 1 && y.num >= 0 do throw s!"image of {v} is {y}, expected a natural value"
  return toString y.num

/-- Infer one strictly increasing correspondence over the union of every
    roster for this ordinal axis. A separate map per column could reverse
    the comparison between a grade and a threshold on another roster. -/
private def rankValues (b : Book) (axis : String) : Except String (List Nat) := do
  let values := b.domains.flatMap fun (name,xs) =>
    if (b.annotation name).map SortSpec.normal == some (.unit (.base axis)) then xs else []
  return (← values.eraseDups.mapM nat).mergeSort

abbrev Transport := List (String × List (String × String))

def align (p : Plan) (a b : Book) : Except String Transport := do
  let axes := (a.annotations.flatMap fun (_,spec) => match spec.normal with
    | .unit u => u.numerator ++ u.denominator
    | .point x => [x]
    | _ => []).eraseDups
  let scaled := p.scales.map Prod.fst
  let shifted := p.shifts.map Prod.fst
  unless (scaled ++ p.ranks).Nodup && shifted.Nodup do throw "repeated or conflicting transformation"
  if (scaled ++ shifted ++ p.ranks).isEmpty then throw "specify at least one transformation"
  for x in scaled ++ p.ranks do
    unless axes.contains x do throw s!"unknown axis {x}"
  for x in shifted do
    unless a.annotations.any (·.2 == .point x) do throw s!"no point on {x}"
  unless (axes.map p.target).Nodup do throw "conversion merges distinct axes"
  unless (a.domains.map Prod.fst).isPerm (b.domains.map Prod.fst) do throw "different domain names"
  let roles := fun (bk : Book) => bk.sorts.filter (·.2 matches .role _)
  unless (roles a).isPerm (roles b) do throw "different role aliases"
  let ranks ← p.ranks.mapM fun x => do
    let xs ← rankValues a x
    let ys ← rankValues b x
    unless !xs.isEmpty && xs.length == ys.length do throw s!"incompatible ordinal rosters for {x}"
    return (x, (xs.map toString).zip (ys.map toString))
  a.domains.mapM fun (name,xs) => do
    let spec := (a.annotation name).map SortSpec.normal
    unless spec.map p.dimension == (b.annotation name).map SortSpec.normal do
      throw s!"incompatible unit, point or kind for {name}"
    let ys ← match spec with
      | some (.point x) => do
        if p.ranks.contains x then throw s!"ordinal axis {x} used as a point"
        xs.mapM (convert (p.factor x) ((p.shifts.lookup x).getD 0))
      | some (.unit u) => do
        if let some x := (u.numerator ++ u.denominator).find? p.ranks.contains then
          unless u == .base x do throw s!"ordinal axis {x} in a compound unit"
          let dict := (ranks.lookup x).getD []
          xs.mapM fun v => do
            let some w := dict.lookup v | throw s!"unknown ordinal value {v}"
            return w
        else
          let product := fun (ls : List String) => ls.foldl (fun n t => n * p.factor t) (1 : Rat)
          xs.mapM (convert (product u.numerator / product u.denominator) 0)
      | _ => pure xs
    let actual ← b.domain name
    unless ys.isPerm actual do
      throw s!"incompatible roster for {name}, expected {ys}, got {actual}"
    return (name, xs.zip ys)

private def transport (b : Book) (maps : Transport) (a : Atom) : Except String Atom := do
  let sorts ← b.signature a.name
  let args ← sorts.zipWithM (fun t v => do
    let some w := (maps.lookup (b.carrier t)).bind (·.lookup v) | throw s!"cannot convert {a}"
    return w) a.args
  return ⟨a.name,args⟩

/-- True row indices in the chosen coordinate order. Omitted indices are
    false, since the complete finite interfaces are checked first. -/
abbrev IndexSet := List Nat
abbrev Answers := Std.HashMap IndexSet IndexSet

structure Side where
  inputs : List Atom
  outputs : List Atom
  rows : Answers

private def select {α : Type} (xs : List α) (ks : IndexSet) :=
  xs.zipIdx.filterMap fun (x,k) => if ks.contains k then some x else none

private def evaluate (m : Model) (inputs outputs : List Atom) : Except String Side := do
  let ports := (inputs ++ outputs).map Wire.cell
  let positive := fun (st : State Wire Bool) (xs : List Atom) =>
    xs.zipIdx.filterMap fun (a,i) => if st (.cell a) then some i else none
  let (_,pairs) ← m.enumerate ports fun _ st => (positive st inputs,positive st outputs)
  let mut rows : Answers := ∅
  for (record,answer) in pairs do
    if let some old := rows[record]? then
      unless old == answer do
        throw s!"inputs {select inputs record} leave multiple answers, expose provider replies as inputs"
    rows := rows.insert record answer
  return ⟨inputs,outputs,rows⟩

structure Example where
  facts : List String
  yes : List String
  deriving Lean.ToJson

private def Side.example (s : Side) (record : IndexSet) (answers : IndexSet) : Example :=
  ⟨(select s.inputs record).map Atom.text,(select s.outputs answers).map Atom.text⟩

structure Report where
  tuples : Nat
  matched : Nat := 0
  lost : Nat := 0
  gained : Nat := 0
  changed : Nat := 0
  lostExample : Option Example := none
  gainedExample : Option Example := none
  change : Option (Example × Example) := none
  deriving Lean.ToJson

private def compareSides (left right : Side) : Report := Id.run do
  let mut r : Report := {tuples := left.outputs.length}
  for (record,outcome) in left.rows do
    if let some other := right.rows[record]? then
      r := {r with matched := r.matched + 1}
      if outcome != other then
        r := {r with
          changed := r.changed + 1
          change := r.change.orElse fun _ => some (left.example record outcome, right.example record other)}
    else
      r := {r with
        lost := r.lost + 1
        lostExample := r.lostExample.orElse fun _ => some (left.example record outcome)}
  for (record,outcome) in right.rows do
    unless left.rows.contains record do
      r := {r with
        gained := r.gained + 1
        gainedExample := r.gainedExample.orElse fun _ => some (right.example record outcome)}
  return r

def check (a b : Book) (outputs : List String) (p : Plan) : Except String Report := do
  unless !outputs.isEmpty && outputs.Nodup do throw "name distinct output relations"
  let x ← a.buildRelations outputs
  let y ← b.buildRelations outputs
  let publicPorts := fun (bk : Book) =>
    bk.signatures.filter (fun s => s.mode.isSome || outputs.contains s.name)
  unless (publicPorts a).isPerm (publicPorts b) do throw "different input or result signatures"
  let maps ← align p a b
  let rows ← a.inputs.flatMapM a.inputRows
  let right ← rows.mapM (transport a maps)
  let results ← x.outputs.mapM (transport a maps)
  unless results.isPerm y.outputs do throw "result coordinates do not align"
  return compareSides (← evaluate x rows x.outputs) (← evaluate y right results)

private def Example.render (e : Example) := s!"{e.facts} → {e.yes}"

def Report.render (r : Report) : String := Id.run do
  let mut lines := [s!"{r.tuples} output rows · {r.matched} matching records · " ++
    s!"{r.lost} lost · {r.gained} gained · {r.changed} changed"]
  if let some e := r.lostExample then lines := lines ++ ["lost " ++ e.render]
  if let some e := r.gainedExample then lines := lines ++ ["gained " ++ e.render]
  if let some (x,y) := r.change then lines := lines ++ ["source " ++ x.render, "target " ++ y.render]
  return String.intercalate "\n" lines

end Invariance

private def readBook (file : String) : IO Book := do
  if file.endsWith ".parts" then return (← Compose.load file).book
  IO.ofExcept (Text.read (← IO.FS.readFile file))

private def run (args : List String) : IO UInt32 := do
  let json := args.contains "--json"
  let left :: right :: rest := args.erase "--json" | throw (IO.userError
    "usage: Check.lean LEFT RIGHT RESULT... [--ordinal AXIS] [--scale OLD NEW N/D] [--shift AXIS OFFSET] [--json]")
  let (outputs,flags) := rest.span (!·.startsWith "--")
  let p ← IO.ofExcept (Invariance.parse flags)
  let r ← IO.ofExcept (Invariance.check (← readBook left) (← readBook right) outputs p)
  IO.println (if json then (Lean.toJson r).compress else r.render)
  return if r.lost + r.gained + r.changed == 0 then 0 else 2

def main (args : List String) : IO UInt32 := do
  try run args
  catch e =>
    IO.eprintln e
    return 1
