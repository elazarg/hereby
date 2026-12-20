import Law

/-! Search a finite menu of roster extensions for the first disagreement
between two output tuples. Every subset is a fresh evaluation of one book.
Project admission back onto the parameters of the original comparison. -/
open Law

namespace Populations

structure Addition where
  sort : String
  name : String
  evidence : List (Atom × Expr Parameter)

def applyTo (b : Book) (x : Addition) : Except String Book := do
  let larger ← b.extendDomain x.sort [x.name]
  return {larger with evidence := x.evidence ++ larger.evidence}

/-- Each fragment must work on its own. It can supply only new input
cells, including through a role whose carrier is the expanded type. -/
def addition (b part : Book) : Except String Addition := do
  unless part.inputs.isEmpty && part.relations.isEmpty && part.assumptions.isEmpty &&
      part.categories.isEmpty && part.sorts.isEmpty do
    throw "an addition may contain only a type and evidence"
  let [(sort,[name])] := part.domains | throw "expected exactly one new member of one type"
  for (a,_) in part.evidence do
    let roles ← b.signature a.name
    unless (roles.zip a.args).any (fun (s,v) => b.carrier s == sort && v == name) do
      throw s!"{a} does not concern the new {sort} {name}"
  let x : Addition := ⟨sort,name,part.evidence⟩
  discard <| (← applyTo b x).record
  return x

private def findings (rows : List (Atom × Expr Parameter)) : List String :=
  (rows.flatMap (fun (_,v) => v.vars.filterMap fun
    | .finding name => some name
    | _ => none)).eraseDups

/-- Law identifies findings by name. A reused name within the original
book or a fragment is intentional. Require a declaration at the boundary. -/
def checkSharing (b : Book) (menu : List Addition) (shared : List String) : Except String Unit := do
  let mut seen := Std.HashSet.ofList (findings b.evidence)
  let mut aliases : Std.HashSet String := ∅
  for x in menu do
    for n in findings x.evidence do
      if seen.contains n then
        unless shared.contains n do throw s!"{x.name} reuses finding {n}, rename it or specify --share {n}"
        aliases := aliases.insert n
      seen := seen.insert n
  unless shared.Nodup && shared.all aliases.contains do throw "--share needs distinct reused names"

structure Pair where
  left : Atom
  right : Atom

structure Evaluation where
  model : Model
  query : Model.Query
  record : List (Atom × Expr Parameter)

def prepare (b : Book) (p : Pair) : Except String Evaluation := do
  let targets := [p.left,p.right].eraseDups
  let m ← b.buildFor targets
  for t in targets do
    unless m.outputs.contains t do throw s!"need a declared output {t}"
  let ports := targets.map Wire.cell
  m.checkPorts ports
  return ⟨m,m.prepare ports,← b.record⟩

abbrev Answers := Bool × Bool

def Pair.read (p : Pair) (run : State Wire Bool) : Answers :=
  (run (.cell p.left), run (.cell p.right))

structure Witness where
  settings : List (String × Bool)
  positiveInputs : List String
  before : Option Answers
  after : Answers
  deriving Lean.ToJson

structure Counts where
  settings : Nat := 0
  differences : Nat := 0
  witness : Option Witness := none
  deriving Lean.ToJson

structure Trial where
  additions : List (String × String)
  parameters : List String
  retained : Counts
  gained : Counts
  lost : Nat
  lostExample : Option (List (String × Bool))
  deriving Lean.ToJson

/-- The same parameter identity is shared in both evaluations. Always
enumerate a base bit even if the larger book no longer reads it. -/
def compare (p : Pair) (base larger : Evaluation) (additions : List Addition) :
    Except String Trial := do
  let old := base.query.parameters
  let ps := (old ++ larger.query.parameters).eraseDups
  if ps.length > Decision.maxParameters then
    throw s!"joint comparison needs {ps.length} Boolean parameters, limit {Decision.maxParameters}"
  let env := fun (on : List Parameter) => Decision.overlay ps on.contains (Options.base {})
  let mut retained : Counts := {}
  let mut gained : Counts := {}
  let mut seen : Std.HashSet (List Parameter) := ∅
  for on in Decision.settings ps do
    let w := env on
    unless larger.model.admissible.eval w do continue
    let known := base.model.admissible.eval w
    if known then seen := seen.insert (old.filter on.contains)
    let answers := p.read (larger.query.run w)
    let mut group := if known then retained else gained
    group := {group with settings := group.settings + 1}
    if answers.1 != answers.2 then
      group := {group with differences := group.differences + 1}
      if group.witness.isNone then
        -- Replay on the unspecialized linked models. Never fix the facts
        -- during rebuilding, which could change an internal alternative.
        let after := p.read (larger.model.run w)
        unless after == answers do throw "disagreement failed replay"
        let before := if known then some (p.read (base.model.run w)) else none
        let inputs := larger.record.filterMap fun (a,e) =>
          if e.eval w then some a.text else none
        group := {group with witness := some ⟨ps.map (fun k => (toString k,w k)),inputs,before,after⟩}
    if known then retained := group else gained := group
  let lost := (Decision.settings old).filter fun on =>
    base.model.admissible.eval (env on) && !seen.contains on
  let lostExample := lost.head?.map fun on => old.map fun k => (toString k,on.contains k)
  return ⟨additions.map (fun x => (x.sort,x.name)),ps.map toString,
    retained,gained,lost.length,lostExample⟩

def search (b : Book) (p : Pair) (menu : List Addition) : Except String (List Trial) := do
  if menu.length > Decision.maxParameters then
    throw s!"too many subsets, use at most {Decision.maxParameters} additions"
  unless (menu.map fun x => (x.sort,x.name)).Nodup do throw "duplicate addition"
  let base ← prepare b p
  let selections := (Decision.settings menu).mergeSort (·.length ≤ ·.length)
  selections.mapM fun additions => do
    let label := if additions.isEmpty then "original" else
      String.intercalate ", " (additions.map (fun x => x.name))
    let next ← additions.foldlM applyTo b
    let larger ← if additions.isEmpty then pure base else prepare next p |>.mapError (s!"{label} — " ++ ·)
    (compare p base larger additions).mapError (s!"{label} — " ++ ·)

private def roster (t : Trial) :=
  if t.additions.isEmpty then "original"
  else String.intercalate ", " (t.additions.map fun (s,x) => s ++ " " ++ x)

def render (p : Pair) (trials : List Trial) : String := Id.run do
  let mut lines := #[s!"{p.left} versus {p.right}",
    "Disagreements / settings on retained and newly admitted cases · original settings lost"]
  for t in trials do
    let counts := fun (c : Counts) => if c.settings == 0 then "none" else s!"{c.differences}/{c.settings}"
    lines := lines.push s!"  {roster t} · retained {counts t.retained} · new {counts t.gained} · lost {t.lost}"
  for (what,get) in [("retained",Trial.retained),("new",Trial.gained)] do
    let some first := trials.find? (fun t => (get t).witness.isSome) | continue
    let some w := (get first).witness | continue
    lines := lines.push s!"Minimum for disagreement on a {what} case · {first.additions.length} · {roster first}"
    if let some old := w.before then lines := lines.push s!"  original answers {old}"
    lines := lines.push s!"  answers {w.after}"
    lines := lines.push s!"  true inputs in one completion (unread findings default to false) {w.positiveInputs}"
    lines := lines.push ("  " ++ String.intercalate ", " (w.settings.map fun (k,v) => s!"{k}={v}"))
  if trials.all (fun t => t.retained.differences + t.gained.differences == 0) then
    lines := lines.push "No disagreement within this menu"
  return String.intercalate "\n" lines.toList

end Populations

open Populations in
private def run (args : List String) : IO Unit := do
  let json := args.getLast? == some "--json"
  let file :: left :: right :: tail := (if json then args.dropLast else args)
    | throw (IO.userError "expected BOOK 'left(...)' 'right(...)' ADDITION... [--share NAME]... [--json]")
  let (files,flags) := tail.span (· != "--share")
  let rec shares : List String → IO (List String)
    | [] => pure []
    | "--share" :: name :: rest => return name :: (← shares rest)
    | _ => throw (IO.userError "expected --share NAME")
  let read := fun (path : String) => do IO.ofExcept (Text.read (← IO.FS.readFile path))
  let b ← if file.endsWith ".parts" then do pure (← Compose.load file).book else read file
  let p : Pair := ⟨← IO.ofExcept (Text.atom left),← IO.ofExcept (Text.atom right)⟩
  let menu ← files.mapM fun path => do
    IO.ofExcept ((addition b (← read path)).mapError (s!"{path} — " ++ ·))
  IO.ofExcept (checkSharing b menu (← shares flags))
  let trials ← IO.ofExcept (search b p menu)
  IO.println (if json then (Lean.Json.mkObj [("left", .str p.left.text),("right", .str p.right.text),
      ("trials",Lean.toJson trials)]).compress else render p trials)

def main (args : List String) : IO UInt32 := do
  try
    run args
    return 0
  catch e =>
    IO.eprintln (toString e)
    return 1
