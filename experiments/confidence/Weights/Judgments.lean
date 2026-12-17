import Law.Logic
import Weights.Search
import Weights.Conditions

/-! Judgments a person can state without supplying a table of weights.
    Each becomes one or two linear forms over the records. A question is
    then asked of every weighting the judgments allow. -/
namespace Weights
open Law (Comparison)

abbrev Event := Nat → Bool

/-- A share of the weight, compared without division. -/
structure Threshold where
  op : Comparison
  num : Nat
  den : Nat
  deriving DecidableEq, Repr

/-- `den` times the weight of `event` inside `within`, less `num` times
    the weight of `within`. Its sign compares the share with `num / den`. -/
def excess (n : Nat) (event within : Event) (num den : Nat) : List Int :=
  (List.range n).map fun r =>
    if within r then (if event r then (den : Int) else 0) - num else 0

/-- `within` marks the records the judgment speaks of. Where they carry
    no weight the forms hold whatever the judgment says. -/
structure Judgment where
  label : String
  source : String
  forms : List (List Int)
  within : List Int
  deriving Repr, DecidableEq

def mark (n : Nat) (event : Event) : List Int :=
  (List.range n).map fun r => if event r then 1 else 0

/-- The share of `event` among the records in `within` is at least, at
    most or exactly `num / den`. Open bounds are not statements. -/
def Judgment.share (label source : String) (n : Nat) (event within : Event)
    (op : Comparison) (num den : Nat) : Except String Judgment := do
  if den == 0 then throw s!"{label} — a share needs a positive denominator"
  let low := excess n event within num den
  let high := low.map (0 - ·)
  match op with
  | .ge => return ⟨label,source,[low],mark n within⟩
  | .le => return ⟨label,source,[high],mark n within⟩
  | .eq => return ⟨label,source,[low,high],mark n within⟩
  | _ => throw s!"{label} — state a share as at least, at most or exactly"

/-- The share of `event` is `num / den` whatever the listed events turn
    out to be. This is one judgment for each combination of their answers
    that some record has. Being unrelated is linear once the share is
    stated, and only then. -/
def Judgment.regardless (label source : String) (n : Nat) (event : Event) (others : List Event)
    (num den : Nat) : Except String (List Judgment) := do
  let cases := (List.range (2 ^ others.length)).filterMap fun c =>
    let within : Event := fun r => others.zipIdx.all fun (e,j) => e r == c.testBit j
    if (List.range n).any within then some within else none
  cases.mapM fun within => Judgment.share label source n event within .eq num den

/-- The records in `a` together are at least as plausible as those in `b`.
    No number is involved. -/
def Judgment.noLess (label source : String) (n : Nat) (a b : Event) : Judgment :=
  ⟨label,source,[(List.range n).map fun r =>
    (if a r then (1 : Int) else 0) - (if b r then 1 else 0)],mark n fun _ => true⟩

private def labelled (js : List Judgment) : List (String × List Int) :=
  js.flatMap fun j => j.forms.map fun f => (j.label,f)

/-- Does `event` have the stated share of `within` under every weighting
    the judgments allow? This is the plain question. It uses every judgment
    and accepts a weighting that gives a judgment's condition no weight.
    `Threshold.ask` applies the layers first. -/
def Threshold.problem (h : Threshold) (n : Nat) (js : List Judgment) (event within : Event) :
    Except String Problem := do
  if h.den == 0 then throw "a share needs a positive denominator"
  if let some j := js.find? (·.source.isEmpty) then throw s!"{j.label} — a judgment needs a source"
  let low := excess n event within h.num h.den
  let (target,strict) ← match h.op with
    | .ge => pure (low,false)
    | .gt => pure (low,true)
    | .le => pure (low.map (0 - ·),false)
    | .lt => pure (low.map (0 - ·),true)
    | .eq => throw "ask for at least or at most"
  return ⟨n,(labelled js).map Prod.snd,mark n within,target,strict⟩

/-- The judgments a settled answer cannot spare, by label. -/
def Problem.reasons (p : Problem) (js : List Judgment) : Except String (List String) := do
  let labels := (labelled js).map Prod.fst
  return ((← p.core).map fun i => labels.getD i "").eraseDups

/-- Can the records in `support` carry weight under the judgments? A yes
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
    records the earlier layers rule out, as a finding in the alternative
    does. `clash` lists judgments that contradict each other on their own
    conditions, which no weighting with a dead condition can excuse. -/
structure Standing where
  layers : List (List String)
  clash : List String
  deriving Repr, DecidableEq

def standing (n : Nat) (js : List Judgment) : Except String Standing := do
  if let some j := js.find? (·.source.isEmpty) then throw s!"{j.label} — a judgment needs a source"
  let names := fun (xs : List Judgment) => (xs.map (·.label)).eraseDups
  let mut rest := js
  let mut layers := []
  for _ in [0:js.length] do
    if rest.isEmpty then break
    let mut alive := []
    let mut dead := []
    for j in rest do
      if ← carries n rest j.within then alive := alive ++ [j] else dead := dead ++ [j]
    if alive.isEmpty then return ⟨layers,names rest⟩
    layers := layers ++ [names alive]
    rest := dead
  return ⟨layers,[]⟩

/-- The judgments that bear on a question asked within `within`. Layers are
    set aside until those records can carry weight. Nothing is left when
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

/-- An answer, the judgments it cannot spare, and the judgments set aside
    because the question supposes what they rule out. -/
structure Reply where
  kind : Kind
  reasons : List String
  aside : List String
  deriving Repr, DecidableEq

private def clashing (n : Nat) (js : List Judgment) : Except String (Option (List String)) := do
  let whole : Problem := ⟨n,js.flatMap (·.forms),mark n fun _ => true,mark n fun _ => true,false⟩
  if (← whole.kind) == .incoherent then return some (← whole.reasons js)
  let found ← standing n js
  return if found.clash.isEmpty then none else some found.clash

/-- The question with the layers applied. Judgments that clash are
    reported whatever is asked. Otherwise the answer uses the judgments
    that bear on the records in `within`. -/
def Threshold.ask (h : Threshold) (n : Nat) (js : List Judgment) (event within : Event) :
    Except String Reply := do
  if (mark n within).all (· == 0) then throw "no record satisfies the observation"
  if let some clash ← clashing n js then return ⟨.incoherent,clash,[]⟩
  let used ← bearing n js within
  let p ← h.problem n used event within
  return ⟨← p.kind,← p.reasons used,((js.filter (!used.contains ·)).map (·.label)).eraseDups⟩

/-- The least and the greatest share of `event` within `within`, with the
    layers applied. -/
def range (n : Nat) (js : List Judgment) (event within : Event) : Except String (Limit × Limit) := do
  if (mark n within).all (· == 0) then throw "no record satisfies the observation"
  if let some clash ← clashing n js then
    throw s!"these judgments cannot all stand — {String.intercalate ", " clash}"
  let p ← (Threshold.mk .ge 0 1).problem n (← bearing n js within) event within
  let inside := (List.range n).map fun r => if within r && event r then (1 : Int) else 0
  return (← p.limit inside false,← p.limit inside true)

/-- The share of `event` within `within` under one stated weighting, in
    lowest terms. -/
def portion (n : Nat) (w : List Nat) (event within : Event) : Except String (Nat × Nat) := do
  let weight := fun (e : Event) => (((List.range n).filter e).map fun r => w.getD r 0).sum
  let whole := weight within
  let part := weight fun r => within r && event r
  if whole == 0 then throw "no record with weight satisfies the observation"
  let shared := Nat.gcd part whole
  return (part / shared,whole / shared)

/-- The same question as `Threshold.problem`, answered for one weighting. -/
def Threshold.holds (h : Threshold) (n : Nat) (w : List Nat) (event within : Event) :
    Except String Bool := do
  let p ← h.problem n [] event within
  unless p.question.admits (weighting w) do throw "no record with weight satisfies the observation"
  return decide (p.question.passes (weighting w))

end Weights
