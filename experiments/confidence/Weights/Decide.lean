import Weights.Judgments

/-! Which act meets a standard of proof, and after which reports. The
    kernel asks for an act that is right in every record with the same
    reports. Here the act must be right in a stated share of the weight
    of those records, under every weighting the judgments allow. With no
    judgment and a share of 1 the two questions agree. -/
namespace Weights

/-- Something that can be done, and the records in which it is right. -/
abbrev Act (t : Table) := String × Event t

/-- Something that can be requested. One reply answers each of its events. -/
abbrev Report (t : Table) := String × List (Event t)

private def checkNames {t : Table} (acts : List (Act t)) (reports : List (Report t)) : Except String Unit := do
  unless (acts.map Prod.fst).Nodup do throw "duplicate act name"
  unless (reports.map Prod.fst).Nodup do throw "duplicate report name"

private def reply {t : Table} (bits : List (Event t)) (r : Index t) : List Bool := bits.map (· r)

/-- The acts that meet the standard among the listed records, and the
    acts for which the judgments leave it open. -/
private def verdicts (h : Threshold) (t : Table) (js : List (Judgment t)) (acts : List (Act t)) (cases : List (Index t)) :
    Except String (List String × List String) := do
  let mut met := []
  let mut undecided := []
  for (name,right) in acts do
    -- `supported` checked consistency once for the whole menu. Every
    -- nonempty subset of these patterns has positive mass in some model.
    let p ← h.problem t js right cases.contains
    match ← p.kind with
    | .always => met := met ++ [name]
    | .open => undecided := undecided ++ [name]
    | .never => pure ()
    | .incoherent => throw "an inquiry reached an impossible observation"
  return (met,undecided)

/-- One observation: the reply to each report, the acts that meet the
    standard after it, and the acts left open. -/
structure Row where
  seen : List (String × List Bool)
  met : List String
  undecided : List String
  deriving Repr, DecidableEq

/-- Every report is read before acting. -/
def plan (h : Threshold) (t : Table) (js : List (Judgment t)) (acts : List (Act t)) (reports : List (Report t)) :
    Except String (List Row) := do
  checkNames acts reports
  let possible ← supported t js
  let key := fun r => reports.map fun (_,bits) => reply bits r
  ((possible.map key).eraseDups).mapM fun seen => do
    let (met,undecided) ← verdicts h t js acts (possible.filter fun r => key r == seen)
    return ⟨(reports.map Prod.fst).zip seen,met,undecided⟩

/-- A leaf offers every act that meets the standard on its path. -/
inductive Inquiry where
  | act (names : List String)
  | ask (report : String) (branches : List (List Bool × Inquiry))

/-- Stop as soon as some act meets the standard. A further report can
    unsettle what was settled, so more is not always better. -/
private def search (h : Threshold) (t : Table) (js : List (Judgment t)) (acts : List (Act t))
    (reports : List (Report t)) : Nat → List (Index t) → Except String (Option Inquiry)
  | budget, cases => do
    let (met,_) ← verdicts h t js acts cases
    unless met.isEmpty do return some (.act met)
    match budget with
    | 0 => return none
    | budget + 1 =>
      for (name,bits) in reports do
        let replies := (cases.map (reply bits)).eraseDups
        if replies.length < 2 then continue
        let mut branches := []
        for seen in replies do
          let some next ← search h t js acts reports budget (cases.filter fun r => reply bits r == seen)
            | break
          branches := branches ++ [(seen,next)]
        if branches.length == replies.length then return some (.ask name branches)
      return none

/-- The leaf a record reaches, as the replies on its path and the acts offered. -/
private def Inquiry.follow {t : Table} (reports : List (Report t)) (r : Index t) :
    Nat → Inquiry → Option (List (String × List Bool) × List String)
  | _, .act names => some ([],names)
  | 0, .ask .. => none
  | budget + 1, .ask name branches => do
    let bits ← reports.lookup name
    let next ← branches.lookup (reply bits r)
    let (path,names) ← follow reports r budget next
    return ((name,reply bits r) :: path,names)

def Inquiry.run {t : Table} (reports : List (Report t)) (r : Index t) (budget : Nat) (tree : Inquiry) :
    Option (List (String × List Bool) × List String) := do
  guard (r.val < t.n)
  guard (reports.map Prod.fst).Nodup
  tree.follow reports r budget

/-- Group by path among possible patterns. Filtering may leave gaps in the
    original indices, so keep the index with its replay result. -/
private def Inquiry.replay (tree : Inquiry) (budget : Nat) (h : Threshold) (t : Table)
    (js : List (Judgment t)) (acts : List (Act t)) (reports : List (Report t))
    (possible : List (Index t)) : Except String Bool := do
  let ends := possible.map fun r => (r, tree.follow reports r budget)
  for leaf in (ends.map Prod.snd).eraseDups do
    let some (_,names) := leaf | return false
    let cases := (ends.filter (·.2 == leaf)).map Prod.fst
    let (met,_) ← verdicts h t js acts cases
    if names.isEmpty || !names.all met.contains then return false
  return !ends.isEmpty

/-- Check every record with positive weight under some allowed weighting. -/
def Inquiry.valid (tree : Inquiry) (budget : Nat) (h : Threshold) (t : Table) (js : List (Judgment t))
    (acts : List (Act t)) (reports : List (Report t)) : Except String Bool := do
  checkNames acts reports
  tree.replay budget h t js acts reports (← supported t js)

/-- The fewest requests in the worst case after which some act meets the
    standard on every path. Each request costs one and leaves the record
    unchanged. The order of the reports breaks ties. -/
def inquire (h : Threshold) (t : Table) (js : List (Judgment t)) (acts : List (Act t)) (reports : List (Report t)) :
    Except String (Option (Nat × Inquiry)) := do
  checkNames acts reports
  let possible ← supported t js
  for depth in [0:reports.length + 1] do
    if let some tree ← search h t js acts reports depth possible then
      unless ← tree.replay depth h t js acts reports possible do throw "an inquiry failed its replay"
      return some (depth,tree)
  return none

def Inquiry.first : Inquiry → String
  | .act names => String.intercalate " or " names
  | .ask name _ => name

partial def Inquiry.text : Inquiry → String
  | .act names => String.intercalate " or " names
  | .ask name branches => s!"ask {name} (" ++ String.intercalate ", "
      (branches.map fun (seen,next) =>
        (String.intercalate "" (seen.map fun b => if b then "yes" else "no")) ++ ": " ++ next.text) ++ ")"

end Weights
