import Weights.Records
import Weights.Search

/-! Sourced judgments about one enumeration. Observations condition on
    positive mass. A supposition may instead set aside earlier findings. -/
namespace Weights
open Law (Comparison)

/-- A share of the weight, compared without division. -/
structure Threshold where
  op : Comparison
  num : Nat
  den : Nat
  deriving DecidableEq, Repr

/-- `den` times the weight of `event` inside `within`, less `num` times
    the weight of `within`. Its sign compares the share with `num / den`. -/
def excess (n : Nat) (event within : Nat → Bool) (num den : Nat) : List Int :=
  (List.range n).map fun r =>
    if within r then (if event r then (den : Int) else 0) - num else 0

/-- `within` marks the records the judgment speaks of. Where they carry
    no weight the forms hold whatever the judgment says. -/
structure Judgment (t : Table) where
  label : String
  source : String
  forms : List (List Int)
  within : List Int
  deriving Repr, DecidableEq

def mark (n : Nat) (event : Nat → Bool) : List Int :=
  (List.range n).map fun r => if event r then 1 else 0

/-- The share of `event` among the records in `within` is at least, at
    most or exactly `num / den`. Open bounds are not statements. -/
def Judgment.share (label source : String) (t : Table) (event within : Event t)
    (op : Comparison) (num den : Nat) : Except String (Judgment t) := do
  if den == 0 then throw s!"{label} — a share needs a positive denominator"
  let low := excess t.n (column event) (column within) num den
  let high := low.map (0 - ·)
  let support := mark t.n (column within)
  match op with
  | .ge => return ⟨label,source,[low],support⟩
  | .le => return ⟨label,source,[high],support⟩
  | .eq => return ⟨label,source,[low,high],support⟩
  | _ => throw s!"{label} — state a share as at least, at most or exactly"

/-- State the same share for every combination of the other answers that
    occurs. Enumerate observed patterns, even if many answers are redundant. -/
def Judgment.regardless (label source : String) (t : Table) (event : Event t) (others : List (Event t))
    (num den : Nat) : Except String (List (Judgment t)) := do
  let replies := fun r => others.map (· r)
  (t.indices.map replies).eraseDups.mapM fun seen =>
    Judgment.share label source t event (fun r => replies r == seen) .eq num den

/-- The records in `a` together are at least as plausible as those in `b`. -/
def Judgment.noLess (label source : String) (t : Table) (a b : Event t) : Judgment t :=
  ⟨label,source,[t.indices.map fun r =>
    (if a r then (1 : Int) else 0) - (if b r then 1 else 0)],mark t.n fun _ => true⟩

private def validate (t : Table) (js : List (Judgment t)) : Except String Unit := do
  for j in js do
    if j.source.isEmpty then throw s!"{j.label} — a judgment needs a source"
    if j.within.length != t.n || j.forms.any (·.length != t.n) then
      throw s!"{j.label} — need one coefficient per pattern"

/-- The plain linear question includes every judgment, even those whose
    conditions cannot carry weight. Use `ask` to check for clashes first. -/
def Threshold.problem (h : Threshold) (t : Table) (js : List (Judgment t)) (event within : Event t) :
    Except String Problem := do
  if h.den == 0 then throw "a share needs a positive denominator"
  validate t js
  let low := excess t.n (column event) (column within) h.num h.den
  let (target,strict) ← match h.op with
    | .ge => pure (low,false)
    | .gt => pure (low,true)
    | .le => pure (low.map (0 - ·),false)
    | .lt => pure (low.map (0 - ·),true)
    | .eq => throw "ask for at least or at most"
  return ⟨t.n,js.flatMap (·.forms),mark t.n (column within),target,strict⟩

private def names {t : Table} (js : List (Judgment t)) := (js.map (·.label)).eraseDups

/-- Remove whole judgments by label. Equality and "regardless" can each
    contribute several forms to a single stated judgment. -/
private def minimize {t : Table} (js : List (Judgment t))
    (same : List (Judgment t) → Except String Bool) : Except String (List String) := do
  let mut kept := js
  for label in names js do
    let trial := kept.filter (·.label != label)
    if ← same trial then kept := trial
  return names kept

def Problem.reasons {t : Table} (p : Problem) (js : List (Judgment t)) : Except String (List String) := do
  let kind ← p.kind
  if kind == .open then return []
  minimize js fun trial => do
    return (← ({ p with statements := trial.flatMap (·.forms) } : Problem).kind) == kind

/-- Can this support carry positive weight? Both answers are checked. -/
private def carries (t : Table) (js : List (Judgment t)) (support : List Int) : Except String Bool := do
  let p : Problem := ⟨t.n,js.flatMap (·.forms),support,support,false⟩
  match p.weighting none with
  | some w =>
    unless p.question.admits (weighting w) do throw "a weighting failed its check"
    return true
  | none =>
    let .incoherent .. ← p.decide | throw "a dead condition has no certificate"
    return false

/-- Peel off precisely the judgments whose conditions can carry weight. -/
private def deadConditions (t : Table) (js : List (Judgment t)) : Except String (List (Judgment t)) :=
  js.filterM fun j => do return !(← carries t js j.within)

/-- The first layer holds outright. Later layers concern records ruled out
    earlier. A clash is the remaining block in which no condition is live. -/
structure Standing where
  layers : List (List String)
  clash : List String
  deriving Repr, DecidableEq

def standing (t : Table) (js : List (Judgment t)) : Except String Standing := do
  validate t js
  let mut rest := js
  let mut layers := []
  for _ in [0:js.length] do
    if rest.isEmpty then break
    let dead ← deadConditions t rest
    if dead.length == rest.length then return ⟨layers,names rest⟩
    layers := layers ++ [names (rest.filter (!dead.contains ·))]
    rest := dead
  return ⟨layers,[]⟩

/-- A dead block may contain a redundant judgment on the same condition. -/
private def clashing (t : Table) (js : List (Judgment t)) : Except String (Option (List String)) := do
  if (← standing t js).clash.isEmpty then return none
  let core ← minimize js fun trial => do return !(← standing t trial).clash.isEmpty
  return some core

/-- Patterns possible under at least one allowed weighting. Decisions need
    cover exactly these. A report with zero upper probability is unreachable. -/
def supported (t : Table) (js : List (Judgment t)) : Except String (List (Index t)) := do
  if js.isEmpty then return t.indices
  if let some clash ← clashing t js then
    throw s!"these judgments cannot all stand — {String.intercalate ", " clash}"
  t.indices.filterM fun i => carries t js (mark t.n (· == i.val))

inductive Conditioning where
  | observe
  | suppose
  deriving DecidableEq

/-- Only an explicit supposition may drop earlier judgments. Even a
    supposition needs at least one record admitted by the book. -/
private def bearing (t : Table) (js : List (Judgment t)) (within : Event t) (mode : Conditioning) :
    Except String (List (Judgment t) × List String) := do
  let support := mark t.n (column within)
  let mut rest := js
  for _ in [0:js.length] do
    if ← carries t rest support then break
    if mode == .observe then throw "no allowed weighting gives the observation positive weight"
    rest ← deadConditions t rest
    if rest.isEmpty then break
  return (rest,names (js.filter (!rest.contains ·)))

structure Reply where
  kind : Kind
  reasons : List String
  aside : List String
  deriving Repr, DecidableEq

/-- Ordinary conditioning keeps all judgments. With `.suppose`, the reply
    names any earlier judgments set aside to make the observation possible. -/
def Threshold.ask (h : Threshold) (t : Table) (js : List (Judgment t)) (event within : Event t)
    (mode := Conditioning.observe) : Except String Reply := do
  unless t.indices.any within do throw "no record satisfies the observation"
  if let some clash ← clashing t js then return ⟨.incoherent,clash,[]⟩
  let (used,aside) ← bearing t js within mode
  let p ← h.problem t used event within
  return ⟨← p.kind,← p.reasons used,aside⟩

structure Bounds where
  lower : Limit
  upper : Limit
  aside : List String
  deriving Repr, DecidableEq

/-- Both endpoints are attained under the retained judgments. -/
def range (t : Table) (js : List (Judgment t)) (event within : Event t)
    (mode := Conditioning.observe) : Except String Bounds := do
  unless t.indices.any within do throw "no record satisfies the observation"
  if let some clash ← clashing t js then
    throw s!"these judgments cannot all stand — {String.intercalate ", " clash}"
  let (used,aside) ← bearing t js within mode
  let p ← (Threshold.mk .ge 0 1).problem t used event within
  let inside := mark t.n (column fun r => within r && event r)
  return ⟨← p.limit inside false,← p.limit inside true,aside⟩

/-- The share under one stated weighting, in lowest terms. -/
def portion (t : Table) (w : Mass t) (event within : Event t) : Except String (Nat × Nat) := do
  let weight := fun (e : Event t) => ((t.indices.filter e).map fun r => w.values.getD r.val 0).sum
  let whole := weight within
  let part := weight fun r => within r && event r
  if whole == 0 then throw "no record with weight satisfies the observation"
  let shared := Nat.gcd part whole
  return (part / shared,whole / shared)

def Threshold.holds (h : Threshold) (t : Table) (w : Mass t) (event within : Event t) :
    Except String Bool := do
  let p ← h.problem t [] event within
  unless p.question.admits (weighting w.values) do throw "no record with weight satisfies the observation"
  return decide (p.question.passes (weighting w.values))

end Weights
