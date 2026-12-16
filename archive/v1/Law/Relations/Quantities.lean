import Law.Draft

/-! A comparison of finite sums. Scales are dimensionless, every role and
    constant has the same unit. The operands preserve order and multiplicity
    for explanations and renaming. Only roles participate in binding. -/
namespace Law.Rel
open Draft

inductive Bound where
  | below | atMost | above | atLeast | equal
  deriving DecidableEq, Repr

def Bound.phrase : Bound → String
  | .below => "is below"
  | .atMost => "is at most"
  | .above => "exceeds"
  | .atLeast => "is at least"
  | .equal => "="

def Bound.test (op : Bound) (v n : Nat) : Bool :=
  match op with
  | .below => v < n
  | .atMost => v ≤ n
  | .above => v > n
  | .atLeast => v ≥ n
  | .equal => v == n

/-- Count guards and roster questions share comparisons and spellings. -/
def Bound.countText (op : Bound) (n : Nat) : String :=
  let word := match op with
    | .below => "fewer than"
    | .atMost => "at most"
    | .equal => "exactly"
    | .atLeast => "at least"
    | .above => "more than"
  word ++ " " ++ toString n

def Bound.parseCount? (s : String) : Option (Bound × Nat) := do
  let n ← (← (s.splitOn " ").getLast?).toNat?
  let ops : List Bound := [.below,.atMost,.equal,.atLeast,.above]
  return (← ops.find? (fun op => op.countText n == s),n)

inductive Summand where
  | role (scale : Nat) (name : String)
  | amount (value : Nat) (unit : String)
  deriving DecidableEq, Repr

def Summand.text : Summand → String
  | .role 1 x => quote x
  | .role n x => s!"{n} × {quote x}"
  | .amount n d => s!"{n} {quote d}"

def Summand.rename (role unit : String → String) : Summand → Summand
  | .role n x => .role n (role x)
  | .amount n d => .amount n (unit d)

structure Comparison where
  left : List Summand
  op : Bound
  right : List Summand
  deriving DecidableEq, Repr

def Comparison.terms (c : Comparison) := c.left ++ c.right

def termRoles (terms : List Summand) :=
  terms.filterMap fun | .role _ k => some k | .amount .. => none

def Comparison.roles (c : Comparison) := termRoles c.terms

def Comparison.map (c : Comparison) (f : Summand → Summand) : Comparison :=
  {c with left := c.left.map f, right := c.right.map f}

def Summand.sumText (xs : List Summand) := String.intercalate " + " (xs.map Summand.text)

def Comparison.text (c : Comparison) : String :=
  let op := match c.op, c.right with
    | .below, [.amount ..] => c.op.phrase
    | .below, _ => "is less than"
    | _, _ => c.op.phrase
  Summand.sumText c.left ++ " " ++ op ++ " " ++ Summand.sumText c.right

private def summand? (head name : String) : Option Summand := do
  guard (validName name)
  match head.splitOn " " with
  | [""] => return .role 1 name
  | [n,"×",""] => return .role (← n.toNat?) name
  | [n,""] => return .amount (← n.toNat?) name
  | _ => none

/-- A term ends in a quoted name. Only the gaps can contain operators. -/
private def side? (s : String) : Option (List Summand × String) := do
  let parts := (s.splitOn "\"").toArray
  let mut terms := #[]
  let mut head ← parts[0]?
  for i in [:parts.size / 2] do
    terms := terms.push (← summand? head (← parts[2*i+1]?))
    let gap ← parts[2*i+2]?
    if !gap.startsWith " + " then
      let text := Summand.sumText terms.toList
      guard (s.startsWith text)
      return (terms.toList,(s.dropPrefix text).toString)
    head := (gap.drop 3).toString
  none

def Comparison.split? (s : String) : Option (List Summand × Bound × String) := do
  let (lhs,rest) ← side? s
  let ops := [Bound.below,.atMost,.above,.atLeast,.equal]
  let labels := (" is less than ", Bound.below) :: ops.map fun b => (" " ++ b.phrase ++ " ", b)
  let (marker,b) ← labels.find? (fun pair => rest.startsWith pair.1)
  return (lhs,b,(rest.dropPrefix marker).toString)

def Comparison.parse? (s : String) : Option Comparison := do
  let (lhs,op,rest) ← Comparison.split? s
  let (rhs,"") ← side? rest | none
  let c : Comparison := ⟨lhs,op,rhs⟩
  guard (c.text == s)
  return c

/-- A reduction produces a number, independently of its consumer. -/
inductive Reduction where
  | count (index : String)
  | total (weight index : String)
  deriving DecidableEq, Repr

def Reduction.columns : Reduction → List String
  | .count k => [k]
  | .total w k => [w,k]

def Reduction.text : Reduction → String
  | .count k => "count " ++ quote k
  | .total w k => "total " ++ quote w ++ " over " ++ quote k

/-- A whole-column read. The index and optional weight are bound only in
    the input relation. The other columns retain their enclosing bindings. -/
inductive Measure where
  | count (op : Bound) (target : Nat) (index : String)
  | total (lhs : List Summand) (op : Bound) (weight index : String)
  deriving DecidableEq, Repr

def Measure.reduction : Measure → Reduction
  | .count _ _ k => .count k
  | .total _ _ w k => .total w k

def Measure.columns (m : Measure) := m.reduction.columns

def Measure.rename (role unit : String → String) : Measure → Measure
  | .count op n k => .count op n (role k)
  | .total xs op w k => .total (xs.map (Summand.rename role unit)) op (role w) (role k)

def Measure.text : Measure → String
  | .count op n k => op.countText n ++ " distinct " ++ quote k ++ " in "
  | .total lhs op w k =>
    let cmp := if op == .below then "is less than" else op.phrase
    Summand.sumText lhs ++ " " ++ cmp ++ " total " ++ quote w ++ " over " ++ quote k ++ " in "

def Measure.parse? (s : String) : Option (Measure × String) := do
  let m ← if ((s.splitOn "\"").headD "").endsWith " distinct " then do
    let head :: k :: " in " :: _ := s.splitOn "\"" | none
    let (op,n) ← Bound.parseCount? (head.dropSuffix " distinct ").toString
    guard (validName k)
    pure (Measure.count op n k)
  else do
    guard (s.contains " total ")
    let (lhs,op,rest) ← Comparison.split? s
    let "total " :: w :: " over " :: k :: " in " :: _ := rest.splitOn "\"" | none
    guard (validName w && validName k)
    pure (Measure.total lhs op w k)
  guard (s.startsWith m.text)
  return (m,(s.dropPrefix m.text).toString)

end Law.Rel
