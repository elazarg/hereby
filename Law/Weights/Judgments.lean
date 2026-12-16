import Law.Weights.Search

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

structure Judgment where
  label : String
  source : String
  forms : List (List Int)
  deriving Repr, DecidableEq

/-- The share of `event` among the readings in `within` is at least, at
    most or exactly `num / den`. Open bounds are not statements. -/
def Judgment.share (label source : String) (n : Nat) (event within : Event)
    (op : Bound) (num den : Nat) : Except String Judgment := do
  if den == 0 then throw s!"{label} — a share needs a positive denominator"
  let low := excess n event within num den
  let high := low.map (0 - ·)
  match op with
  | .atLeast => return ⟨label,source,[low]⟩
  | .atMost => return ⟨label,source,[high]⟩
  | .equal => return ⟨label,source,[low,high]⟩
  | _ => throw s!"{label} — state a share as at least, at most or exactly"

/-- The accounts in `a` together are at least as plausible as those in `b`.
    No number is involved. -/
def Judgment.noLess (label source : String) (n : Nat) (a b : Event) : Judgment :=
  ⟨label,source,[(List.range n).map fun r =>
    (if a r then (1 : Int) else 0) - (if b r then 1 else 0)]⟩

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
  return ⟨n,(labelled js).map Prod.snd,(List.range n).map fun r => if within r then 1 else 0,target,strict⟩

/-- The judgments a settled answer cannot spare, by label. -/
def Problem.reasons (p : Problem) (js : List Judgment) : Except String (List String) := do
  let labels := (labelled js).map Prod.fst
  return ((← p.core).map fun i => labels.getD i "").eraseDups

/-- The least and the greatest share of `event` within `within`. -/
def range (n : Nat) (js : List Judgment) (event within : Event) : Except String (Limit × Limit) := do
  let p ← (Threshold.mk .atLeast 0 1).problem n js event within
  let inside := (List.range n).map fun r => if within r && event r then (1 : Int) else 0
  return (← p.limit inside false,← p.limit inside true)

end Law.Weights
