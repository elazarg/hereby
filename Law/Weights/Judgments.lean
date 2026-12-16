import Law.Weights.Search
import Law.Weights.Conditions

/-! Judgments a person can state without supplying a table of weights.
    Each becomes one or two linear forms over the readings. A question is
    then asked of every weighting the judgments allow. -/
namespace Law.Weights
open Law.Rel

abbrev Event := Nat → Bool

/-- `den` times the weight of `event` inside `within`, less `num` times
    the weight of `within`. Its sign compares the share with `num / den`. -/
def excess (n : Nat) (event within : Event) (num den : Nat) : List Int :=
  (List.range n).map fun r =>
    if within r then (if event r then (den : Int) else 0) - num else 0

/-- `within` marks the readings the judgment speaks of. Where they carry
    no weight the forms hold whatever the judgment says. -/
structure Judgment where
  label : String
  source : String
  forms : List (List Int)
  within : List Int
  deriving Repr, DecidableEq

private def mark (n : Nat) (event : Event) : List Int :=
  (List.range n).map fun r => if event r then 1 else 0

/-- The share of `event` among the readings in `within` is at least, at
    most or exactly `num / den`. Open bounds are not statements. -/
def Judgment.share (label source : String) (n : Nat) (event within : Event)
    (op : Bound) (num den : Nat) : Except String Judgment := do
  if den == 0 then throw s!"{label} — a share needs a positive denominator"
  let low := excess n event within num den
  let high := low.map (0 - ·)
  match op with
  | .atLeast => return ⟨label,source,[low],mark n within⟩
  | .atMost => return ⟨label,source,[high],mark n within⟩
  | .equal => return ⟨label,source,[low,high],mark n within⟩
  | _ => throw s!"{label} — state a share as at least, at most or exactly"

/-- The accounts in `a` together are at least as plausible as those in `b`.
    No number is involved. -/
def Judgment.noLess (label source : String) (n : Nat) (a b : Event) : Judgment :=
  ⟨label,source,[(List.range n).map fun r =>
    (if a r then (1 : Int) else 0) - (if b r then 1 else 0)],mark n fun _ => true⟩

private def labelled (js : List Judgment) : List (String × List Int) :=
  js.flatMap fun j => j.forms.map fun f => (j.label,f)

/-- Does `event` have the stated share of `within` under every weighting
    the judgments allow? -/
def Threshold.problem (h : Threshold) (n : Nat) (js : List Judgment) (event within : Event) :
    Except String Problem := do
  if h.den == 0 then throw "a share needs a positive denominator"
  if let some j := js.find? (·.source.isEmpty) then throw s!"{j.label} — a judgment needs a source"
  let low := excess n event within h.num h.den
  let (target,strict) ← match h.op with
    | .atLeast => pure (low,false)
    | .above => pure (low,true)
    | .atMost => pure (low.map (0 - ·),false)
    | .below => pure (low.map (0 - ·),true)
    | .equal => throw "ask for at least or at most"
  return ⟨n,(labelled js).map Prod.snd,mark n within,target,strict⟩

/-- The judgments a settled answer cannot spare, by label. -/
def Problem.reasons (p : Problem) (js : List Judgment) : Except String (List String) := do
  let labels := (labelled js).map Prod.fst
  return ((← p.core).map fun i => labels.getD i "").eraseDups

/-- The least and the greatest share of `event` within `within`. -/
def range (n : Nat) (js : List Judgment) (event within : Event) : Except String (Limit × Limit) := do
  let p ← (Threshold.mk .atLeast 0 1).problem n js event within
  let inside := (List.range n).map fun r => if within r && event r then (1 : Int) else 0
  return (← p.limit inside false,← p.limit inside true)

/-- Can the readings in `support` carry weight under the judgments? A yes
    comes with a weighting and a no with a certificate, both checked. -/
private def carries (n : Nat) (js : List Judgment) (support : List Int) : Except String Bool := do
  let p : Problem := ⟨n,js.flatMap (·.forms),support,support,false⟩
  match p.weighting none with
  | some w =>
    unless p.question.admits (weighting w) do throw "a weighting failed its check"
    return true
  | none =>
    let .incoherent .. ← p.decide | throw "a dead condition has no certificate"
    return false

/-- Judgments in the order in which their conditions can carry weight.
    The first layer is what holds outright. A later layer speaks only of
    readings the earlier layers rule out, as a finding in the alternative
    does. `clash` lists judgments that contradict each other on their own
    conditions, which no weighting with a dead condition can excuse. -/
structure Standing where
  layers : List (List String)
  clash : List String
  deriving Repr, DecidableEq

def standing (n : Nat) (js : List Judgment) : Except String Standing := do
  if let some j := js.find? (·.source.isEmpty) then throw s!"{j.label} — a judgment needs a source"
  let mut rest := js
  let mut layers := []
  for _ in [0:js.length] do
    if rest.isEmpty then break
    let mut alive := []
    let mut dead := []
    for j in rest do
      if ← carries n rest j.within then alive := alive ++ [j] else dead := dead ++ [j]
    if alive.isEmpty then return ⟨layers,rest.map (·.label)⟩
    layers := layers ++ [alive.map (·.label)]
    rest := dead
  return ⟨layers,[]⟩

/-- The judgments that bear on a question asked within `within`. Layers are
    set aside until those readings can carry weight. Nothing is left when
    no judgment speaks of them. -/
def bearing (n : Nat) (js : List Judgment) (within : Event) : Except String (List Judgment) := do
  let mut rest := js
  for _ in [0:js.length] do
    if ← carries n rest (mark n within) then return rest
    let mut dead := []
    for j in rest do
      unless ← carries n rest j.within do dead := dead ++ [j]
    if dead.length == rest.length then return []
    rest := dead
  return rest

end Law.Weights
