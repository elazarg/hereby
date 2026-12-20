import Law

/-! A common interpretation of the existing signed and Boolean gates.
    Only the representation of an intermediate value varies. -/
namespace Search
open Law

structure Gates (M : Type → Type) (E : Type) where
  lit : Bool → E
  inv : E → E
  conj : E → E → M E
  disj : E → E → M E
  diff : E → E → M E

namespace Gates
variable {M : Type → Type} [Monad M] {E : Type} (g : Gates M E)

/-- Add one selected unsigned constant, low bit first. -/
def add (bits : Array E) (x : E) (weight : Nat) : M (Array E) := do
  let mut carry := g.lit false
  let mut out := #[]
  for a in bits do
    let b := if weight.testBit out.size then x else g.lit false
    let ab ← g.diff a b
    out := out.push (← g.diff ab carry)
    carry ← g.disj (← g.conj a b) (← g.conj ab carry)
  return out

/-- Replace -k·x by k·¬x - k. The sum of absolute weights bounds every
    unsigned partial sum. A higher unequal bit overrides the lower bits. -/
def linear (op : Comparison) (t : Int) (terms : List (E × Int)) : M E := do
  let bound : Nat := terms.foldl (fun n (_,w) => n + w.natAbs) 0
  let offset := terms.foldl (fun n (_,w) => n + min 0 w) 0
  -- Near a boundary, track "at least i" only up to the last threshold
  -- the comparison can observe. The unary vector is never wider than
  -- the ordinary binary adder. This also works for repeated operands.
  let width := bound.log2 + 1
  let cap := (t + 1 - offset).toNat
  let unary := cap ≤ width
  let mut bits := Array.replicate (if unary then cap else width) (g.lit false)
  for (x,w) in terms do
    let p := if w < 0 then g.inv x else x
    if unary then
      let mut next := #[]
      for h : i in [:bits.size] do
        have : i - w.natAbs < bits.size := Nat.lt_of_le_of_lt (Nat.sub_le ..) (by get_elem_tactic)
        let reaches ← if w.natAbs ≤ i then
          g.conj p bits[i - w.natAbs] else pure p
        next := next.push (← g.disj bits[i] reaches)
      bits := next
    else bits ← g.add bits p w.natAbs
  let ge := fun (k : Int) => do
    if k ≤ offset then return g.lit true
    if k - offset > bound then return g.lit false
    if unary then return bits[(k-offset).toNat - 1]?.getD (g.lit false)
    let mut ok := g.lit true
    for h : i in [:bits.size] do
      ok ← if (k-offset).toNat.testBit i then g.conj bits[i] ok else g.disj bits[i] ok
    return ok
  match op with
  | .lt => return g.inv (← ge t)
  | .le => return g.inv (← ge (t+1))
  | .eq => g.conj (← ge t) (g.inv (← ge (t+1)))
  | .ge => ge t
  | .gt => ge (t+1)

def lower (read : α → E) : Expr α → M E
  | .lit b => pure (g.lit b)
  | .var x => pure (read x)
  | .neg e => g.inv <$> lower read e
  | .group op _ f => do
    let xs ← (List.ofFn fun i => lower read (f i)).mapM id
    match op with
    | .all => xs.foldlM g.conj (g.lit true)
    | .any => xs.foldlM g.disj (g.lit false)
    | .linear c t ws => g.linear c t (xs.zip ws)

/-- Later writes replace earlier ones, even within the same component. -/
def execute (read : Wire → E) (steps : Circuit) (initial : Std.HashMap Wire E := ∅) :
    M (Std.HashMap Wire E) := do
  let mut state := initial
  for step in steps do
    let v ← g.lower (fun k => state.getD k (read k)) step.value
    state := state.insert step.target v
  return state

end Gates
end Search
