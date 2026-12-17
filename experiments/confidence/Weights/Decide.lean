import Weights.Judgments

/-! Which act meets a standard of proof, and after which reports. The
    kernel asks for an act that is right in every record with the same
    reports. Here the act must be right in a stated share of the weight
    of those records, under every weighting the judgments allow. With no
    judgment and a share of 1 the two questions agree. -/
namespace Weights

/-- Something that can be done, and the records in which it is right. -/
abbrev Act := String × Event

/-- Something that can be requested. One reply answers each of its events. -/
abbrev Report := String × List Event

private def reply (bits : List Event) (r : Nat) : List Bool := bits.map (· r)

/-- The acts that meet the standard among the listed records, and the
    acts for which the judgments leave it open. -/
def verdicts (h : Threshold) (n : Nat) (js : List Judgment) (acts : List Act) (cases : List Nat) :
    Except String (List String × List String) := do
  let mut met := []
  let mut undecided := []
  for (name,right) in acts do
    let found ← h.ask n js right cases.contains
    match found.kind with
    | .always => met := met ++ [name]
    | .open => undecided := undecided ++ [name]
    | .never => pure ()
    | .incoherent =>
      throw s!"these judgments cannot all stand — {String.intercalate ", " found.reasons}"
  return (met,undecided)

/-- One observation: the reply to each report, the acts that meet the
    standard after it, and the acts left open. -/
structure Row where
  seen : List (String × List Bool)
  met : List String
  undecided : List String
  deriving Repr, DecidableEq

/-- Every report is read before acting. -/
def plan (h : Threshold) (n : Nat) (js : List Judgment) (acts : List Act) (reports : List Report) :
    Except String (List Row) := do
  let key := fun r => reports.map fun (_,bits) => reply bits r
  (((List.range n).map key).eraseDups).mapM fun seen => do
    let (met,undecided) ← verdicts h n js acts ((List.range n).filter fun r => key r == seen)
    return ⟨(reports.map Prod.fst).zip seen,met,undecided⟩

/-- A leaf offers every act that meets the standard on its path. -/
inductive Inquiry where
  | act (names : List String)
  | ask (report : String) (branches : List (List Bool × Inquiry))

/-- Stop as soon as some act meets the standard. A further report can
    unsettle what was settled, so more is not always better. -/
private def search (h : Threshold) (n : Nat) (js : List Judgment) (acts : List Act)
    (reports : List Report) : Nat → List Nat → Except String (Option Inquiry)
  | budget, cases => do
    let (met,_) ← verdicts h n js acts cases
    unless met.isEmpty do return some (.act met)
    match budget with
    | 0 => return none
    | budget + 1 =>
      for (name,bits) in reports do
        let replies := (cases.map (reply bits)).eraseDups
        if replies.length < 2 then continue
        let mut branches := []
        for seen in replies do
          let some next ← search h n js acts reports budget (cases.filter fun r => reply bits r == seen)
            | break
          branches := branches ++ [(seen,next)]
        if branches.length == replies.length then return some (.ask name branches)
      return none

/-- The fewest requests in the worst case after which some act meets the
    standard on every path. Each request costs one and leaves the record
    unchanged. The order of the reports breaks ties. -/
def inquire (h : Threshold) (n : Nat) (js : List Judgment) (acts : List Act) (reports : List Report) :
    Except String (Option (Nat × Inquiry)) := do
  for depth in [0:reports.length + 1] do
    if let some tree ← search h n js acts reports depth (List.range n) then return some (depth,tree)
  return none

/-- The leaf a record reaches, as the replies on its path and the acts offered. -/
def Inquiry.run (reports : List Report) (r : Nat) : Nat → Inquiry → Option (List (String × List Bool) × List String)
  | _, .act names => some ([],names)
  | 0, .ask .. => none
  | budget + 1, .ask name branches => do
    let bits ← reports.lookup name
    let next ← branches.lookup (reply bits r)
    let (path,names) ← run reports r budget next
    return ((name,reply bits r) :: path,names)

/-- Replay the tree on every record. Each record must reach a leaf within
    the claimed number of requests, and every act offered there must meet
    the standard among the records that reach the same leaf. -/
def Inquiry.valid (tree : Inquiry) (budget : Nat) (h : Threshold) (n : Nat) (js : List Judgment)
    (acts : List Act) (reports : List Report) : Except String Bool := do
  let ends := (List.range n).map fun r => tree.run reports r budget
  if ends.any (·.isNone) then return false
  for leaf in ends.eraseDups do
    let some (_,names) := leaf | return false
    let (met,_) ← verdicts h n js acts ((List.range n).filter fun r => ends.getD r none == leaf)
    if names.isEmpty || !names.all met.contains then return false
  return true

def Inquiry.first : Inquiry → String
  | .act names => String.intercalate " or " names
  | .ask name _ => name

partial def Inquiry.text : Inquiry → String
  | .act names => String.intercalate " or " names
  | .ask name branches => s!"ask {name} (" ++ String.intercalate ", "
      (branches.map fun (seen,next) =>
        (String.intercalate "" (seen.map fun b => if b then "yes" else "no")) ++ ": " ++ next.text) ++ ")"

end Weights
