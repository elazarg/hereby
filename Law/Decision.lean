import Law.Model

/-! Exact small-model queries. Reducing equal branches matters for evidence:
    a syntactic read can be irrelevant to the answer. -/
namespace Law

inductive Decision (X : Type) where
  | result (value : Bool)
  | split (key : X) (no yes : Decision X)
  deriving Repr, DecidableEq

namespace Decision
variable {X : Type}

def eval (env : X → Bool) : Decision X → Bool
  | .result b => b
  | .split x l r => if env x then eval env r else eval env l

def reads : Decision X → List X
  | .result _ => []
  | .split x l r => x :: (reads l ++ reads r)

variable [DecidableEq X]

def branch (x : X) (l r : Decision X) :=
  if l = r then l else split x l r

def tabulate (f : (X → Bool) → Bool) : List X → (X → Bool) → Decision X
  | [], env => .result (f env)
  | x :: xs, env =>
    branch x (tabulate f xs (fun k => if k = x then false else env k))
             (tabulate f xs (fun k => if k = x then true else env k))

theorem tabulate_correct (f : (X → Bool) → Bool) (xs : List X) (base w : X → Bool) :
    (tabulate f xs base).eval w = f (fun k => if k ∈ xs then w k else base k) := by
  induction xs generalizing base with
  | nil => simp [tabulate, eval]
  | cons x xs ih =>
    have rule (l r : Decision X) :
        (branch x l r).eval w = if w x then r.eval w else l.eval w := by
      unfold branch
      split <;> simp_all only [eval, ite_self]
    rw [tabulate, rule, ih, ih]
    split <;> congr 1 <;> funext k <;> simp <;> grind

/-- Enumerate the sets of parameters that are true. -/
def settings : List X → List (List X)
  | [] => [[]]
  | x :: xs => let rest := settings xs; rest ++ rest.map (x :: ·)

omit [DecidableEq X] in
theorem filter_mem_settings (xs : List X) (v : X → Bool) : xs.filter v ∈ settings xs := by
  induction xs with
  | nil => simp [settings]
  | cons x xs ih =>
    cases h : v x <;> simp [settings, h, ih]

def overlay (xs : List X) (v base : X → Bool) (k : X) :=
  if k ∈ xs then v k else base k

/-- Keep a condition on the free inputs. The hidden inputs can vary in
    every possible way, independently of which free values are chosen. -/
def residual (f : (X → Bool) → Bool) (kept hidden : List X) (base : X → Bool) : Decision X :=
  let choices := settings hidden
  tabulate (fun w => choices.all fun on => f (overlay hidden on.contains w)) kept base

theorem residual_correct (f : (X → Bool) → Bool) (kept hidden : List X) (base w : X → Bool) :
    (residual f kept hidden base).eval w = true ↔
      ∀ v, f (overlay hidden v (overlay kept w base)) = true := by
  rw [residual, tabulate_correct, List.all_eq_true]
  constructor
  · intro h v
    have eq : overlay hidden (hidden.filter v).contains = overlay hidden v := by
      funext b k
      unfold overlay
      by_cases hk : k ∈ hidden <;> simp [hk]
    have ok := h _ (filter_mem_settings hidden v)
    rw [eq] at ok
    exact ok
  · exact fun h on _ => h on.contains

/-- Return one complete path to a positive leaf. -/
def witness : Decision X → Option (List (X × Bool))
  | .result b => if b then some [] else none
  | .split x l r => ((witness l).map ((x,false) :: ·)) <|> ((witness r).map ((x,true) :: ·))

def render [ToString X] : Decision X → String
  | .result b => if b then "always" else "never"
  | .split x (.result false) (.result true) => toString x
  | .split x (.result true) (.result false) => "¬" ++ toString x
  | .split x (.result false) r => s!"({x} ∧ {render r})"
  | .split x l (.result true) => s!"({x} ∨ {render l})"
  | .split x l (.result false) => s!"(¬{x} ∧ {render l})"
  | .split x (.result true) r => s!"(¬{x} ∨ {render r})"
  | .split x l r => s!"(if {x} then {render r} else {render l})"

end Decision

structure Options where
  vary : List String := []
  repeal : List String := []
  hide : List String := []

def Options.base (o : Options) : Parameter → Bool
  | .provision l => !o.repeal.contains l
  | _ => false

/-- Collect reachable leaves without expanding the shared expressions.
    A write in a recursive component refers to the preceding round. -/
def Model.parameters (m : Model) (ports : List Wire) (o : Options := {}) : List Parameter := Id.run do
  let mut live := Std.HashSet.ofList ports
  for step in m.circuit.reverse do
    unless live.contains step.target do continue
    live := live.erase step.target
    for k in step.value.vars do live := live.insert k
  let xs := live.toList.filterMap fun k => do
    let .param p := k | none
    if let .provision l := p then guard (o.vary.contains l)
    return p
  return xs.mergeSort (fun x y => toString x ≤ toString y)

def Model.checkOptions (m : Model) (o : Options) : Except String Unit := do
  for name in o.vary ++ o.repeal do
    unless m.grounds.any (·.label == name) do throw s!"unknown clause {name}"
    if o.vary.contains name && o.repeal.contains name then throw s!"both varied and disabled {name}"
  for name in o.hide do
    unless m.circuit.any (fun step => step.value.vars.contains (.param (.finding name))) do
      throw s!"unknown finding {name}"

/-- The evaluator reports a resource limit separately from a verdict. -/
def decideOn (xs : List Parameter) (o : Options) (f : (Parameter → Bool) → Bool) :
    Except String (Decision Parameter) := do
  if xs.length > 16 then throw s!"query needs {xs.length} Boolean parameters, enumeration limit is 16"
  let (hidden,kept) := xs.partition fun x =>
    match x with | .finding n => o.hide.contains n | _ => false
  return Decision.residual f kept hidden o.base

/-- Apply the quantifier theorem to any ground result or application.
    The sets of free and hidden parameters are explicit in this statement. -/
theorem Model.residual_correct (m : Model) (port : Wire) (kept hidden : List Parameter)
    (base w : Parameter → Bool) :
    (Decision.residual (fun v => m.run v port) kept hidden base).eval w = true ↔
      ∀ v, (m.compile port).eval
        (Decision.overlay hidden v (Decision.overlay kept w base)) = true := by
  simp only [Decision.residual_correct, Model.correct]

def Model.checkTarget (m : Model) (a : Atom) : Except String Unit := do
  unless m.outputs.contains a do throw s!"unknown result {a}"

def Model.ask (m : Model) (a : Atom) (o : Options := {}) : Except String (Decision Parameter) := do
  m.checkTarget a
  m.checkOptions o
  let q := Wire.cell a
  decideOn (m.parameters [q] o) o (fun w => m.run w q)


def Model.why (m : Model) (a : Atom) (o : Options := {}) :
    Except String (List (Ground × Decision Parameter)) := do
  m.checkTarget a
  m.checkOptions o
  (m.grounds.filter (·.head == a)).mapM fun g => do
    let q := Wire.ground g
    return (g, ← decideOn (m.parameters [q] o) o (fun w => m.run w q))

/-- Two books share equally named parameters. A path to a true leaf
    witnesses a disagreement on the nominated result. -/
def Model.distinguish (m n : Model) (a : Atom) : Except String (Decision Parameter) := do
  m.checkTarget a
  n.checkTarget a
  let q := Wire.cell a
  let xs := (m.parameters [q] ++ n.parameters [q]).eraseDups
  decideOn xs {} fun w => m.run w q != n.run w q

end Law
