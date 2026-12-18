import Law
import Size

/-! Compare one-step decisions. All tables come from Choice.prepare.
A situation may have several replies. All rows of the same situation
must agree on the acceptable actions within each edition. -/
namespace Preservation
open Law

abbrev Signal := List Atom
abbrev Facts := List Parameter

structure View where
  replies : List Signal
  good : List Atom
  deriving DecidableEq

structure Situation where
  facts : Facts
  old : View
  new : View

structure Task where
  parameters : List Parameter
  menu : List Atom
  cases : List Situation

def Task.reverse (t : Task) : Task :=
  {t with cases := t.cases.map fun s ↦ ⟨s.facts, s.new, s.old⟩}

def settings (ps on : Facts) : String :=
  "[" ++ String.intercalate ", " (ps.map fun p ↦ s!"{p}={on.contains p}") ++ "]"

private def index (p : Choice.Problem) :=
  Std.HashMap.ofList (p.cases.map fun c ↦ (c.facts, c))

private def view (rows : List Choice.Case) : Except String View := do
  let c :: _ := rows | throw "empty situation"
  unless rows.all (·.good == c.good) do
    throw "the proposed reporting noise also changes acceptable actions"
  return ⟨(rows.map (·.reports)).eraseDups, c.good⟩

/-- Align settings before grouping them. Unused dimensions of an edition
vary freely. A missing assignment is a domain change, never a refusal. -/
def align (p q : Choice.Problem) (noise : Facts := []) : Except String Task := do
  unless p.menu == q.menu do throw "different action rosters"
  let ps := (p.parameters ++ q.parameters).eraseDups
  if ps.length > 16 then throw "more than 16 joint parameters"
  for x in noise do
    unless ps.contains x do throw s!"unknown reporting dimension {x}"
  let left := index p
  let right := index q
  let mut groups : Std.HashMap Facts (List Choice.Case × List Choice.Case) := ∅
  let mut keys := #[]
  for on in Decision.settings ps do
    match left[p.parameters.filter on.contains]?, right[q.parameters.filter on.contains]? with
    | none, none => continue
    | some a, some b =>
      let k := on.filter (!noise.contains ·)
      if !groups.contains k then keys := keys.push k
      let (xs,ys) := groups.getD k ([],[])
      groups := groups.insert k (a :: xs, b :: ys)
    | some _, none => throw s!"domain changed, lost {settings ps on}"
    | none, some _ => throw s!"domain changed, gained {settings ps on}"
  let cases ← keys.toList.mapM fun k => do
    let (xs,ys) := groups.getD k ([],[])
    return Situation.mk k (← view xs) (← view ys)
  if cases.isEmpty then throw "empty comparison domain"
  return ⟨ps.filter (!noise.contains ·), p.menu, cases⟩

private def ordered (xs : List Atom) :=
  xs.mergeSort fun a b ↦ if a.name == b.name then compare a.args b.args != .gt
    else decide (a.name < b.name)

def prepare (a : Compose.Assembly) (action : String) (reports : List String) :
    Except String Choice.Problem := do
  let m ← a.book.buildRelations (action :: reports)
  let p ← Choice.prepare m action reports
  return {p with menu := ordered p.menu, cases := p.cases.map fun c ↦
    {c with good := ordered c.good, reports := ordered c.reports}}

/-- Require the existing amendment check's typed signatures and equal
rosters before reusing actions or interpreting identical replies. -/
def review (a b : Compose.Assembly) (action : String) (reports : List String)
    (noise : Facts := []) :
    Except String Task := do
  for name in (action :: reports).eraseDups do
    let r ← Review.ofBooks a b name
    unless r.removed.isEmpty && r.added.isEmpty do throw s!"different rosters for {name}"
  align (← prepare a action reports) (← prepare b action reports) noise

def replace (a : Compose.Assembly) (action : String) (old new : List String) (noise : Facts) :
    Except String Task := do
  let p ← prepare a action (old ++ new).eraseDups
  let use := fun (names : List String) => {p with cases := p.cases.map fun c ↦
    {c with reports := c.reports.filter fun x ↦ names.contains x.name}}
  align (use old) (use new) noise

def problem (file : List Situation) (side : Situation → View) (menu : List Atom) :
    Choice.Problem :=
  ⟨[], menu, file.flatMap fun s ↦ (side s).replies.map fun signal ↦
    ⟨s.facts, signal, (side s).good⟩, []⟩

def works (p : Choice.Problem) := p.plan.all fun row ↦ !row.actions.isEmpty

structure Witness where
  file : List Situation
  menu : List Atom
  blocked : Signal

def Witness.valid (w : Witness) : Bool :=
  works (problem w.file Situation.old w.menu) &&
  (problem w.file Situation.new w.menu).plan.any fun r ↦
    r.signal == w.blocked && r.actions.isEmpty

/-- Only build one size layer. Check its size before allocating it. -/
private def count (n k : Nat) : Nat :=
  (List.range k).foldl (fun acc i ↦ acc * (n - i) / (i+1)) 1

private def subsets {α : Type} (xs : Array α) (start : Nat) : Nat → List (List α)
  | 0 => [[]]
  | k+1 => Id.run do
    let mut out := #[]
    for i in [start:xs.size-k] do
      let some x := xs[i]? | continue
      for rest in subsets xs (i+1) k do
        out := out.push (x :: rest)
    return out.toList

private def smallestMenu (acts : List Atom) (rows : List Choice.Row) : Except String (List Atom) := do
  let xs := acts.filter fun a ↦ rows.any (·.actions.contains a)
  let mut left := 65536
  for k in [1:min xs.length rows.length + 1] do
    let n := count xs.length k
    if n > left then throw "inconclusive, separating menu search exceeds 65536 candidates"
    left := left - n
    for menu in subsets xs.toArray 0 k do
      if rows.all (fun r ↦ r.actions.any menu.contains) then return menu
  throw "failed to recover separating menu"

/-- One failed new reply suffices. For each subfile behind it try the
largest failing menu (loss_iff). A smallest separating file
needs at most one rejecting situation per offered action. Find a shortest
menu for the first smallest file and replay it using the ordinary planner. -/
def loss (t : Task) : Except String (Option Witness) := do
  let mut cells : Std.HashMap Signal (List Situation) := ∅
  for s in t.cases do
    for i in s.new.replies do cells := cells.insert i (s :: cells.getD i [])
  let groups := cells.toList.mergeSort fun x y ↦ decide (toString x.1 ≤ toString y.1)
  let mut left := 65536
  let width := groups.foldl (fun n g ↦ max n g.2.length) 0
  for k in [1:min t.menu.length width + 1] do
    for (i, cases) in groups do
      if cases.length < k then continue
      let n := count cases.length k
      if n > left then throw s!"inconclusive, more than 65536 subfiles at size {k} or below"
      left := left - n
      for file in subsets cases.reverse.toArray 0 k do
        let rejected := t.menu.filter fun a ↦ file.any fun s ↦ !s.new.good.contains a
        if rejected.isEmpty then continue
        let rows := (problem file Situation.old rejected).plan
        if rows.any (·.actions.isEmpty) then continue
        let w : Witness := ⟨file, ← smallestMenu rejected rows, i⟩
        unless w.valid do throw "separating example failed replay"
        return some w
  return none

/-- A response table is defined on the old realized signals. Check
coverage of the new ones separately from safety of old responses. -/
structure Reuse where
  unseen : List Signal
  lost : List (Signal × Atom)
  deriving DecidableEq

def reuse (old new : List Choice.Row) : Option Reuse := do
  guard (old.all fun r ↦ !r.actions.isEmpty)
  let prior := Std.HashMap.ofList (old.map fun r ↦ (r.signal, r.actions))
  let unseen := new.filterMap fun r ↦ if prior.contains r.signal then none else some r.signal
  let lost := new.flatMap fun r ↦
    ((prior.getD r.signal []).filter (!r.actions.contains ·)).map (r.signal, ·)
  return ⟨unseen, lost⟩

structure Response where
  signal : List String
  act : String
  deriving Lean.FromJson

/-- Validate an incumbent response table on its own edition first. -/
def incumbent (p : Choice.Problem) (json : String) : Except String (List Choice.Row) := do
  let entries ← (Lean.fromJson? (← Lean.Json.parse json) : Except String (List Response))
  let rows ← entries.mapM fun e => do
    let i := ordered (← e.signal.mapM Text.atom)
    unless i.Nodup do throw s!"repeated report tuple in {i}"
    return Choice.Row.mk i [← Text.atom e.act] []
  unless (rows.map Choice.Row.signal).Nodup do throw "repeated policy entry"
  let plan := p.plan
  for r in rows do
    let some prior := plan.find? (·.signal == r.signal) | throw s!"unknown old signal {r.signal}"
    unless r.actions.all prior.actions.contains do
      throw s!"incumbent already fails before amendment at {r.signal}"
  for r in plan do
    unless rows.any (·.signal == r.signal) do throw s!"missing response for {r.signal}"
  return rows

abbrev Edition := String × Choice.Problem

/-- Slice the prepared table by the declared interpretations. Keep the
scope of within-book quantifiers fixed. A selector absent from the slice
has no effect on either the chosen answers or admissibility. -/
def readings (a : Compose.Assembly) (action : String) (reports : List String) :
    Except String (Choice.Problem × List Edition) := do
  let p ← prepare a action reports
  let topics := a.readings.filter fun t ↦ t.issue.kind == "interpretation"
  if topics.isEmpty then throw "expected an attached interpretation catalogue"
  let mut profiles : List (Readings.Profile × List (String × Bool)) := [([], [])]
  for t in topics do
    if profiles.length * t.variants.length > 65536 then throw "too many reading profiles"
    profiles := profiles.flatMap fun (ids, settings) ↦ t.variants.map fun v ↦
      (ids ++ [(t.issue.id, v.id)], settings ++ v.settings)
  if profiles.length * p.cases.length > 65536 then throw "more than 65536 profile and row pairs"
  let editions := profiles.map fun (ids, pins) ↦
    let rows := p.cases.filter fun c ↦ pins.all fun (x,b) ↦
      !p.parameters.contains (.finding x) || c.facts.contains (.finding x) == b
    (Readings.profileName ids, {p with cases := rows})
  let covered := Std.HashSet.ofList (editions.flatMap fun e ↦ e.2.cases)
  unless p.cases.all covered.contains do throw "catalogue does not cover the prepared cases"
  return (p, editions)

end Preservation
