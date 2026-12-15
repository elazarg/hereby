/-! Trial A. A clause supports one named consequence in a supplied interpretation.
    Independent clauses accumulate. No priority or closed-world denial is implicit. -/
namespace Law

inductive Test where
  | fact (question : String)
  | every (group predicate : String)
  | someMember (group predicate : String)
  | majority (group predicate : String)
  | stock (key : String) (minimum : Nat)
  | within (start finish : String) (days : Nat)
  | before (first second : String)
  | neg (t : Test)
  | both (l r : Test)
  | either (l r : Test)
  deriving Repr, DecidableEq

inductive Mode where
  | may | must | mustNot | countsAs
  deriving Repr, DecidableEq

structure Effect where
  subject : String
  mode : Mode
  object : String
  deriving Repr, DecidableEq

structure Rule where
  source : String
  condition : Test
  effect : Effect
  deriving Repr, DecidableEq

abbrev Book := List Rule

/-- A world is a single consistent assignment as supplied by the caller.
    No result means the caller did not supply the required input. -/
structure World where
  judge : String → Option Bool := fun _ => none
  roster : String → Option (List String) := fun _ => none
  holds : String → String → Option Bool := fun _ _ => none
  balance : String → Option Nat := fun _ => none
  day : String → Option Nat := fun _ => none

private def need (key : String) (v : Option α) : Except String α :=
  match v with
  | some a => .ok a
  | none => .error s!"missing input {key}"

def marked (w : World) (group predicate : String) : Except String (Nat × Nat) := do
  let xs ← need group (w.roster group)
  if xs.eraseDups.length != xs.length then throw s!"duplicate in {group}"
  let bs ← xs.mapM (fun x => need s!"{x} / {predicate}" (w.holds x predicate))
  return (bs.count true, xs.length)

def Test.eval (w : World) : Test → Except String Bool
  | .fact x => need x (w.judge x)
  | .every g p => do
    let (n, total) ← marked w g p
    return n == total
  | .someMember g p => do
    let (n, _) ← marked w g p
    return n > 0
  | .majority g p => do
    let (n, total) ← marked w g p
    return 2 * n > total
  | .stock x n => do return (← need x (w.balance x)) ≥ n
  | .within a b n => do
    let start ← need a (w.day a)
    let finish ← need b (w.day b)
    return start ≤ finish && finish ≤ start + n
  | .before a b => do return (← need a (w.day a)) < (← need b (w.day b))
  | .neg t => do return !(← eval w t)
  | .both l r => do
    let a ← eval w l
    let b ← eval w r
    return a && b
  | .either l r => do
    let a ← eval w l
    let b ← eval w r
    return a || b

/-- Retain the rule as provenance, including overlapping or incompatible results. -/
def support (rules : Book) (w : World) : Except String Book :=
  rules.filterM (fun r => r.condition.eval w)

inductive Finding where
  | always | never | varies
  deriving Repr, DecidableEq

/-- Ask whether this consequence has support in the supplied alternatives.
    'never' makes no assertion that the opposite conclusion is supported. -/
def inquire (rules : Book) (worlds : List World) (effect : Effect) : Except String Finding := do
  if worlds.isEmpty then throw "no admissible worlds"
  let answers ← worlds.mapM fun w => do
    let matchesForEffect ← support (rules.filter (·.effect == effect)) w
    return !matchesForEffect.isEmpty
  if answers.all id then return .always
  if answers.any id then return .varies
  return .never

end Law
