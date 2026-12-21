import Std
import Weights.Certificate

/-! Exact simplex over the rationals, used only to propose certificates and
    weightings. No result is relied on. `Problem.decide` returns a finding
    only after the checker has accepted what the search proposed. -/
namespace Weights
namespace Simplex

abbrev Row := Array Rat

structure Tableau where
  rows : Array Row
  basis : Array Nat
  cols : Nat

def Tableau.rhs (t : Tableau) (i : Nat) : Rat := (t.rows.getD i #[]).getD t.cols 0

def Tableau.at (t : Tableau) (i j : Nat) : Rat := (t.rows.getD i #[]).getD j 0

def pivot (t : Tableau) (r c : Nat) : Tableau :=
  let p := t.at r c
  let lead := (t.rows.getD r #[]).map (· / p)
  let rows := (Array.range t.rows.size).map fun i =>
    if i == r then lead else
      let f := t.at i c
      let row := t.rows.getD i #[]
      if f == 0 then row else (Array.range row.size).map fun j => row.getD j 0 - f * lead.getD j 0
  { t with rows, basis := t.basis.set! r c }

/-- Bland's rule. `none` means unbounded or out of steps. -/
def improve (cost : Array Rat) (allowed : Nat → Bool) (steps : Nat) (start : Tableau) : Option Tableau := do
  let mut t := start
  for _ in [0:steps] do
    let price := fun j => cost.getD j 0 - (List.range t.rows.size).foldl
      (fun sum i => sum + cost.getD (t.basis.getD i 0) 0 * t.at i j) 0
    let some j := (List.range t.cols).find? fun j => allowed j && decide (0 < price j) | return t
    let mut best : Option (Nat × Rat) := none
    for i in [0:t.rows.size] do
      let a := t.at i j
      if 0 < a then
        let ratio := t.rhs i / a
        best := match best with
          | none => some (i,ratio)
          | some (k,r) =>
            if ratio < r || (ratio == r && t.basis.getD i 0 < t.basis.getD k 0) then some (i,ratio)
            else some (k,r)
    let some (i,_) := best | none
    t := pivot t i j
  none

inductive Outcome where
  | infeasible
  | unbounded
  | optimal (x : Array Rat)

/-- Maximize `c · x` subject to `A x ≤ b` and `x ≥ 0`, in two phases. -/
def maximize (n : Nat) (A : Array Row) (b c : Array Rat) (steps := 20000) : Outcome := Id.run do
  let m := A.size
  let negative := (List.range m).filter fun i => b.getD i 0 < 0
  let cols := n + m + negative.length
  let mut rows := #[]
  let mut basis := #[]
  for i in [0:m] do
    let sign : Rat := if b.getD i 0 < 0 then -1 else 1
    let extra := negative.idxOf? i
    rows := rows.push <| (Array.range (cols + 1)).map fun j =>
      if j < n then sign * (A.getD i #[]).getD j 0
      else if j < n + m then (if j - n == i then sign else 0)
      else if j < cols then (if extra == some (j - n - m) then 1 else 0)
      else sign * b.getD i 0
    basis := basis.push (match extra with | some k => n + m + k | none => n + i)
  let first := (Array.range cols).map fun j => if j < n + m then (0 : Rat) else -1
  let some found := improve first (fun _ => true) steps ⟨rows,basis,cols⟩ | return .infeasible
  if (List.range m).any fun i => found.basis.getD i 0 ≥ n + m && found.rhs i != 0 then
    return .infeasible
  let mut t := found
  for i in [0:m] do
    if t.basis.getD i 0 ≥ n + m then
      if let some j := (List.range (n + m)).find? fun j => t.at i j != 0 then
        t := pivot t i j
  let second := (Array.range cols).map fun j => if j < n then c.getD j 0 else 0
  let some best := improve second (fun j => j < n + m) steps t | return .unbounded
  return .optimal <| (Array.range n).map fun j =>
    match (List.range m).find? fun i => best.basis.getD i 0 == j with
    | some i => best.rhs i
    | none => 0

/-- The smallest whole-number vector in the same proportions. -/
def clear (xs : Array Rat) : List Nat :=
  let common := xs.foldl (fun l x => Nat.lcm l x.den) 1
  let whole := xs.toList.map fun x => (x.num * ((common / x.den : Nat) : Int)).toNat
  let shared := whole.foldl Nat.gcd 0
  if shared == 0 then whole else whole.map (· / shared)

end Simplex

/-- Statements, support and target as one whole number per record. -/
structure Problem where
  n : Nat
  statements : List (List Int)
  support : List Int
  target : List Int
  strict : Bool := false
  deriving Repr, DecidableEq

def Problem.question (p : Problem) : Question :=
  ⟨p.n,p.statements.map form,form p.support,form p.target,p.strict⟩

private def rat (i : Int) : Rat := i

private def negate (xs : List Int) : List Int := xs.map (0 - ·)

/-- Propose multiples of the statements that bound `target` from below. -/
def Problem.certificate (p : Problem) (target : List Int) (margin : Bool) : Option Certificate := do
  let k := p.statements.length
  let rows := (List.range p.n).map fun r =>
    (p.statements.map fun c => rat (c.getD r 0)) ++ [rat (p.support.getD r 0),rat (0 - target.getD r 0)]
  let unit := fun (i : Nat) => (List.range (k + 2)).map fun j => if j == i then (-1 : Rat) else 0
  let extra := [unit (k + 1)] ++ (if margin then [unit k] else [])
  let A := (rows ++ extra).map List.toArray
  let b := rows.map (fun _ => (0 : Rat)) ++ extra.map fun _ => (-1 : Rat)
  let .optimal x := Simplex.maximize (k + 2) A.toArray b.toArray #[] | none
  let whole := Simplex.clear x
  return ⟨whole.getD (k + 1) 0,whole.getD k 0,whole.take k⟩

/-- Propose a weighting the statements allow. `side` asks for one that
    passes or one that fails the question. -/
def Problem.weighting (p : Problem) (side : Option Bool) : Option (List Nat) := do
  let row := fun (sign : Int) (f : List Int) => (List.range p.n).map fun r => rat (sign * f.getD r 0)
  let base := p.statements.map (fun c => (row (-1) c,(0 : Rat))) ++ [(row (-1) p.support,-1)]
  let goal := match side with
    | none => []
    | some true => [(row (-1) p.target,if p.strict then (-1 : Rat) else 0)]
    | some false => [(row 1 p.target,if p.strict then (0 : Rat) else -1)]
  let all := base ++ goal
  let .optimal x := Simplex.maximize p.n (all.map (·.1.toArray)).toArray (all.map (·.2)).toArray #[] | none
  return Simplex.clear x

/-- Every branch returns only what the checker accepted. -/
def Problem.decide (p : Problem) : Except String (Finding p.question) := do
  let q := p.question
  let some witness := p.weighting none | do
    let some z := p.certificate (negate p.support) false | throw "no weighting and no certificate"
    let some f := q.incoherent? z | throw "an incoherence certificate failed its check"
    return f
  if let some z := p.certificate p.target p.strict then
    if let some f := q.always? z witness then return f
  if let some z := p.certificate (negate p.target) (!p.strict) then
    if let some f := q.never? z witness then return f
  let some yes := p.weighting (some true) | throw "no weighting on the passing side"
  let some no := p.weighting (some false) | throw "no weighting on the failing side"
  let some f := q.open? yes no | throw "the two weightings failed their check"
  return f

inductive Kind where
  | always | never | «open» | incoherent
  deriving DecidableEq, Repr

def Finding.kind {q : Question} : Finding q → Kind
  | .always .. => .always
  | .never .. => .never
  | .open .. => .open
  | .incoherent .. => .incoherent

def Problem.kind (p : Problem) : Except String Kind := return (← p.decide).kind

/-- Drop statements one at a time while the answer stays the same. What is
    left is a set no member of which can be spared. -/
def Problem.core (p : Problem) : Except String (List Nat) := do
  let kind ← p.kind
  let mut kept := List.range p.statements.length
  for i in List.range p.statements.length do
    let trial := kept.filter (· != i)
    let smaller := { p with statements := trial.map fun j => p.statements.getD j [] }
    if (← smaller.kind) == kind then kept := trial
  return kept

/-- A share `num / den` of the support, with a weighting that attains it. -/
structure Limit where
  num : Nat
  den : Nat
  attained : List Nat
  deriving Repr, DecidableEq

/-- The least or greatest share of `event` within the support. The search
    proposes the value. The bound and the weighting are then both checked. -/
def Problem.limit (p : Problem) (event : List Int) (greatest : Bool) : Except String Limit := do
  let row := fun (sign : Int) (f : List Int) => (List.range p.n).map fun r => rat (sign * f.getD r 0)
  let all := p.statements.map (fun c => (row (-1) c,(0 : Rat))) ++
    [(row 1 p.support,1),(row (-1) p.support,-1)]
  let aim := row (if greatest then 1 else -1) event
  let .optimal x := Simplex.maximize p.n (all.map (·.1.toArray)).toArray (all.map (·.2)).toArray aim.toArray
    | throw "no optimum"
  let value := (List.range p.n).foldl (fun sum r => sum + rat (event.getD r 0) * x.getD r 0) (0 : Rat)
  let (num,den) := (value.num.toNat,value.den)
  let gap := (List.range p.n).map fun r =>
    let d := (den : Int) * event.getD r 0 - (num : Int) * p.support.getD r 0
    if greatest then 0 - d else d
  let bound := { p with target := gap, strict := false }
  let .always .. ← bound.decide | throw "a bound failed its check"
  let w := Simplex.clear x
  let attained := Weights.weighting w
  unless bound.question.admits attained ∧ dot (form gap) attained p.n = 0 do
    throw "the bound is not attained"
  return ⟨num,den,w⟩

end Weights
