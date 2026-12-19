import Law

/-! One bit per assignment, one bitset per wire. Keep a bounded batch
    in memory and stop on the first separating batch. -/
open Law

namespace Packed

/-- Bits are stored from least to most significant. Each lane carries
    independently when adding the same weight in selected lanes. -/
private def add (digits : List Nat) (selected weight : Nat) : List Nat := Id.run do
  let mut carry := 0
  let mut result := []
  for (x,i) in digits.zipIdx do
    let y := if weight.testBit i then selected else 0
    result := (x ^^^ y ^^^ carry) :: result
    carry := (x &&& y) ||| ((x ^^^ y) &&& carry)
  return result.reverse

/-- Replace -k·p by k·(1-p) - k. With the resulting unsigned sum below
    2^width, adding 2^width - target reaches bit width iff sum ≥ target. -/
def linear (full : Nat) (op : Comparison) (threshold : Int) (terms : List (Nat × Int)) : Nat :=
  let offset := terms.foldl (fun z (_,w) => z + min 0 w) (0 : Int)
  let bound : Nat := terms.foldl (fun z (_,w) => z + w.natAbs) 0
  let width := bound.log2 + 1
  let digits := terms.foldl (fun ds (p,w) =>
    add ds (if w < 0 then full ^^^ p else p) w.natAbs) (List.replicate (width+1) 0)
  let ge := fun t : Int =>
    if t ≤ offset then full
    else if (t - offset).toNat > bound then 0
    else (add digits full (2^width - (t-offset).toNat)).getLastD 0
  match op with
  | .ge => ge threshold
  | .gt => ge (threshold+1)
  | .le => full ^^^ ge (threshold+1)
  | .lt => full ^^^ ge threshold
  | .eq => ge threshold ^^^ ge (threshold+1)

def eval (full : Nat) (read : α → Nat) : Expr α → Nat
  | .lit b => if b then full else 0
  | .var x => read x
  | .neg q => full ^^^ eval full read q
  | .group test _ f =>
    let masks := List.ofFn fun i => eval full read (f i)
    match test with
    | .any => masks.foldl (· ||| ·) 0
    | .all => masks.foldl (· &&& ·) full
    | .linear op n ws => linear full op n (masks.zip ws)

structure Batch where
  full : Nat
  mask : Parameter → Nat

/-- Vary the first bits within a batch. Each column alternates runs
    of zeros and ones of length 2^i. Higher bits name the batch. -/
def batch (ps : List Parameter) (width index : Nat) : Batch :=
  let full := 2^(2^width) - 1
  let columns := ps.zipIdx.map fun (p,i) =>
    if i < width then
      let n := 2^(2^i)
      (p,full / (n+1) * n)
    else (p,if index.testBit (i-width) then full else 0)
  let masks := Std.HashMap.ofList columns
  ⟨full,fun p => masks.getD p (if Law.Options.base {} p then full else 0)⟩

def Batch.run (b : Batch) (steps : Circuit) : State Wire Nat := Id.run do
  let input := fun k => eval b.full b.mask (Model.input k)
  let mut outputs : Std.HashMap Wire Nat := ∅
  for step in steps do
    let value := eval b.full (fun k => outputs.getD k (input k)) step.value
    outputs := outputs.insert step.target value
  return ⟨fun k => outputs.getD k (input k)⟩

structure Witness where
  setting : List (Parameter × Bool)
  left : Bool
  right : Bool

/-- Existence only. A concrete difference must also pass the ordinary
    evaluator, including both admissibility tests, before being shown. -/
def separate (m n : Model) (q : Atom) : Except String (Option Witness) := do
  m.checkTarget q
  n.checkTarget q
  let k := Wire.cell q
  let ps := (m.parameters [k] ++ n.parameters [k]).eraseDups
  let left := (Program.slice m.circuit [k]).steps
  let right := (Program.slice n.circuit [k]).steps
  let width := min ps.length 14
  let mut common := false
  for i in [:2^(ps.length - width)] do
    let b := batch ps width i
    let admitted := eval b.full b.mask m.admissible &&& eval b.full b.mask n.admissible
    if admitted == 0 then continue
    common := true
    let diff := admitted &&& (b.run left k ^^^ b.run right k)
    if diff == 0 then continue
    let index := (i <<< width) + diff.log2
    let setting := ps.zipIdx.map fun (p,j) => (p,index.testBit j)
    let w := fun p => (setting.lookup p).getD (Law.Options.base {} p)
    let x := m.run w k
    let y := n.run w k
    unless m.admissible.eval w && n.admissible.eval w && x != y do
      throw "counterexample failed replay"
    return some ⟨setting,x,y⟩
  unless common do throw "no common admissible world"
  return none

private def checkGates : Except String Unit := do
  let bits := (List.range 4).map (Parameter.finding ∘ toString)
  let b := batch bits 4 0
  let terms := bits ++ [.finding "0",.finding "2"]
  let huge : Int := 2^80
  for weights in [[],[3,-5,0,7,-2,1],[huge,-huge,-1,1]] do
    let inputs := terms.take weights.length
    for op in [Comparison.lt,.le,.eq,.ge,.gt] do
      for t in ((List.range 25).map (fun i => Int.ofNat i - 11)) ++ [huge,-huge] do
        let test := Test.linear op t weights
        let result := linear b.full op t ((inputs.map b.mask).zip weights)
        -- Decision.settings puts the first key in the most significant bit.
        for (on,i) in (Decision.settings bits.reverse).zipIdx do
          unless result.testBit i == test.accepts (inputs.map on.contains) do
            throw s!"bad signed comparison {repr test} in lane {i}"

/-- Compare every output, application and admissibility bit with ordinary
    evaluation, even at assignments excluded by the assumptions. -/
private def comparePorts (m : Model) : Except String Unit := do
  let ports := m.outputs.map Wire.cell ++ m.grounds.map Wire.ground
  let ps := m.parameters ports
  if ps.length > 10 then throw "small-book check expects at most ten bits"
  let b := batch ps ps.length 0
  let allowed := eval b.full b.mask m.admissible
  let packed := b.run m.circuit
  for (on,i) in (Decision.settings ps.reverse).zipIdx do
    let w := Decision.overlay ps on.contains (Law.Options.base {})
    let reference := m.run w
    unless allowed.testBit i == m.admissible.eval w do throw "admissibility mismatch"
    for port in ports do
      unless (packed port).testBit i == reference port do
        throw s!"mismatch in lane {i} at {repr port}"

private def load (path : String) : IO Compose.Assembly := do
  if path.endsWith ".parts" then return ← Compose.load path
  return {book := ← IO.ofExcept (Text.read (← IO.FS.readFile path))}

private def check : IO Unit := do
  IO.ofExcept checkGates
  for name in ["ledger","dispatch","mandate","market","title","watch","quorum","review"] do
    IO.ofExcept (comparePorts (← IO.ofExcept (← load s!"books/{name}.law").book.build))
  let model := fun s => Text.read s >>= Book.build
  let constrained := fun s => model ("input x() open\nassume " ++ s ++
    "\ndefine q()\nunder Q if x()")
  let positive ← IO.ofExcept (constrained "x()")
  let negative ← IO.ofExcept (constrained "not x()")
  let q : Atom := ⟨"q",[]⟩
  if (separate positive negative q).isOk then throw (IO.userError "disjoint domains")
  let fixed ← IO.ofExcept (model "define q()\nunder T if 1 = 1")
  unless (← IO.ofExcept (separate positive fixed q)).isNone do
    throw (IO.userError "a disagreement outside the common domain")
  IO.println "Signed comparisons and all ports of eight small books agree with ordinary evaluation."
  let seats := String.intercalate ", " ((List.range 20).map toString)
  let make := fun body => IO.ofExcept (model
    (s!"type Seat = {seats}\ninput present(Seat) open\ndefine q()\nunder Vote if " ++ body))
  let a ← make "every s:Seat (present(s))"
  let b ← make "count s:Seat (present(s)) = size Seat"
  let c ← make "count s:Seat (present(s)) > size Seat"
  unless (← IO.ofExcept (separate a b q)).isNone do throw (IO.userError "spurious difference")
  let some witness ← IO.ofExcept (separate b c q) | throw (IO.userError "missed unanimity")
  unless witness.setting.length == 20 && witness.setting.all Prod.snd && witness.left && !witness.right do
    throw (IO.userError "expected exactly the final setting")
  -- Check unequal high and low bits too. A missing first or last batch
  -- can be detected even if the search still finds unanimity.
  let mixed ← make "every s:Seat ((s < 11 and present(s)) or (s >= 11 and not present(s)))"
  let some split ← IO.ofExcept (separate mixed c q) | throw (IO.userError "missed the split")
  unless split.setting.length == 20 && (split.setting.filter Prod.snd).length == 11 do
    throw (IO.userError "mixed ballot decoded incorrectly")
  IO.println "20 findings · all 1,048,576 assignments agree for two formulations of unanimity."
  IO.println "A stricter rule differs only on the final assignment. The witness passed replay."

end Packed

def main (args : List String) : IO Unit := do
  if args.isEmpty then return ← Packed.check
  let [a,b,target] := args | throw (IO.userError "expected BOOK OTHER 'question(...)'")
  let q ← IO.ofExcept (Text.atom target)
  let (left,right) ← IO.ofExcept (Review.forTarget (← Packed.load a) (← Packed.load b) q)
  let some w ← IO.ofExcept (Packed.separate left right q)
    | IO.println s!"agree on {q}"
  IO.println s!"{q} differs · {w.left} vs {w.right}"
  for (p,v) in w.setting do IO.println s!"  {p} = {v}"
