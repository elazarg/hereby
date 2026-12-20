import Law

/-! A common interpretation of the existing signed and Boolean gates.
    Only the representation of an intermediate value varies. -/
namespace Law.Search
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
def add (x : E) : List E → Nat → E → M (List E)
  | [], _, _ => pure []
  | a :: bits, w, carry => do
    let b := if w % 2 = 1 then x else g.lit false
    let ab ← g.diff a b
    let bit ← g.diff ab carry
    let next ← g.disj (← g.conj a b) (← g.conj ab carry)
    return bit :: (← add x bits (w / 2) next)

/-- A higher unequal bit overrides the lower bits. -/
def atLeast : List E → Nat → E → M E
  | [], _, ok => pure ok
  | b :: bits, n, ok => do
    let same ← if n % 2 = 1 then g.conj b ok else g.disj b ok
    atLeast bits (n / 2) same

/-- Near a boundary, keep one bit per threshold. At index i we need
    i+1 units, so a selected weight w leaves i+1-w to be supplied. -/
def bump (x : E) (w : Nat) (bits : List E) : M (List E) :=
  let table := bits.toArray
  (List.range bits.length).mapM fun i => do
    let reaches ← if w ≤ i then g.conj x (table[i-w]?.getD (g.lit false)) else pure x
    g.disj (table[i]?.getD (g.lit false)) reaches

def accumulate (unary : Bool) (bits : List E) (term : E × Int) : M (List E) :=
  let (x,w) := term
  let p := if w < 0 then g.inv x else x
  if unary then g.bump p w.natAbs bits else g.add p bits w.natAbs (g.lit false)

def ge (unary : Bool) (bits : List E) (offset : Int) (bound : Nat) (k : Int) : M E :=
  if k ≤ offset then pure (g.lit true)
  else if k - offset > bound then pure (g.lit false)
  else if unary then pure (bits[(k-offset).toNat - 1]?.getD (g.lit false))
  else g.atLeast bits (k-offset).toNat (g.lit true)

/-- Replace -k·x by k·¬x - k. The sum of absolute weights bounds every
    unsigned partial sum. Use unary only when the vector is no longer
    than the binary adder. -/
def linear (op : Comparison) (t : Int) (terms : List (E × Int)) : M E := do
  let bound := (terms.map fun p => p.2.natAbs).sum
  let offset := (terms.map fun p => min 0 p.2).sum
  let width := bound.log2 + 1
  let cap := (t + 1 - offset).toNat
  let unary := decide (cap ≤ width)
  let bits ← terms.foldlM (g.accumulate unary)
    (List.replicate (if unary then cap else width) (g.lit false))
  let check := g.ge unary bits offset bound
  match op with
  | .lt => return g.inv (← check t)
  | .le => return g.inv (← check (t+1))
  | .eq => g.conj (← check t) (g.inv (← check (t+1)))
  | .ge => check t
  | .gt => check (t+1)

def lower (read : α → E) : Expr α → M E
  | .lit b => pure (g.lit b)
  | .var x => pure (read x)
  | .neg e => g.inv <$> lower read e
  | .group op n f => do
    let xs ← (List.finRange n).mapM fun i => lower read (f i)
    match op with
    | .all => xs.foldlM g.conj (g.lit true)
    | .any => xs.foldlM g.disj (g.lit false)
    | .linear c t ws => g.linear c t (xs.zip ws)

/-- Later writes replace earlier ones, even within the same component. -/
def execute (read : Wire → E) (steps : Circuit) (initial : Std.HashMap Wire E := ∅) :
    M (Std.HashMap Wire E) :=
  steps.foldlM (fun state step => do
    let v ← g.lower (fun k => state.getD k (read k)) step.value
    return state.insert step.target v) initial

end Gates
end Law.Search
