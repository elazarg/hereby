import Law.Book

namespace Law.Book
open Law.Rel Law.Draft

structure Cutoff where
  now : Nat
  through : Nat

structure Trace where
  reports : List Law.Register.Report
  shared : List Atom
  outcomes : Option (List Hit)
  statement : Option Balance.Statement
  deriving Repr, DecidableEq

def Plan.read (p : Plan) (cut : Option Cutoff) (row : Fields.Reading) :
    Except String Law.Register.Report := do
  let r := {p.base with fixed := p.base.fixed ++ row.facts}
  let hits ← p.first.run r.frame (r.lookup [])
  let some w := p.middle | return ⟨row,[],some hits⟩
  let some t := cut | throw "give an observation time and register coverage"
  let (checks,absence) ← Handoff.scan w.spec w.key p.program.roles r (Layers.tuples hits) t.now t.through
  let some facts := absence | return ⟨row,checks,none⟩
  if !Law.Register.settled checks then return ⟨row,checks,none⟩
  let lookup : Lookup := fun a =>
    if a.name == w.spec.effect.name then pure (facts.contains a) else r.lookup [] a
  let more ← w.plan.run r.frame lookup
  return ⟨row,checks,some more⟩

/-- Fixed inputs are queried from the shared record. No account's varying
    facts are read by the final rules, even in a single-account file. -/
def Checked.run (d : Checked) (cut : Option Cutoff := none) : Except String Trace := do
  let p := d.plan
  if p.middle.isNone && cut.isSome then throw "this document has no register"
  let rows ← p.rows.zipIdx.mapM fun (row,i) => do
    match p.read cut row with
    | .error msg => throw s!"Reading {i+1} — {msg}"
    | .ok v => return v
  let some last := p.last | return ⟨rows,[],none,none⟩
  if Law.Register.blocked rows then return ⟨rows,[],none,none⟩
  let summary ← Across.carry last.links rows
  let lookup : Lookup := fun a =>
    if last.links.any (·.name == a.name) then pure (summary.contains a) else p.base.lookup [] a
  let hits ← last.plan.run p.base.frame lookup
  let statement ← d.source.fund.mapM (Balance.settle · (Layers.tuples hits))
  return ⟨rows,summary,some hits,statement⟩

private def hitLines (hits : List Hit) (sigs : List Atom) : List String := Id.run do
  let mut lines := []
  for h in hits do
    let slots := (sigs.find? (·.name == h.conclusion.name)).map Atom.args |>.getD []
    let hidden := h.binding.filter fun (k,_) => !slots.contains k
    let reason := if hidden.isEmpty then "" else " with " ++ String.intercalate ", "
      (hidden.map fun (k,v) => k ++ " = " ++ quote v)
    lines := lines ++ ["  " ++ h.conclusion.text ++ " under " ++ quote h.label ++ reason]
  return lines

def Trace.text (t : Trace) (d : Checked) : String := Id.run do
  let p := d.plan
  let sigs := p.program.outputs ++ p.middle.toList.flatMap (·.program.outputs)
  let mut lines := []
  for (r,i) in t.reports.zipIdx do
    let title := match d.source.readings[i]? with
      | some row => quote row.name
      | none => if r.evidence.selected.isEmpty then toString (i+1) else Fields.selectedText r.evidence
    lines := lines ++ ["Reading " ++ title]
    for x in r.checks do
      let effect := if x.status == .applies then " → " ++ x.subject.text else ""
      lines := lines ++ ["  " ++ x.trigger.text ++ " — " ++ x.status.text ++ effect]
    match r.results with
    | none => lines := lines ++ ["  Awaiting a settled register"]
    | some [] => lines := lines ++ ["  No results"]
    | some hs => lines := lines ++ hitLines hs sigs
  if let some step := p.last then
    lines := lines ++ ["Across readings"]
    match t.outcomes with
    | none => lines := lines ++ ["  Unresolved"]
    | some [] => lines := lines ++ ["  No results"]
    | some hs => lines := lines ++ hitLines hs step.program.outputs
  if let (some fund,some stmt) := (d.source.fund,t.statement) then
    lines := lines ++ ["Under " ++ quote fund.label ++ s!" from {fund.amount} {fund.unit}"] ++
      stmt.entries.map (fun e => s!"  {e.onResult.text} — {e.amount}") ++
      [s!"  Return {stmt.returned}"]
  return String.intercalate "\n" lines

end Law.Book
