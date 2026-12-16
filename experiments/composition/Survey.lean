import Law.AuditReport
import Lean.Data.Json

/-! Refactor each local clause body into a separate named relation. Preserve
    all witnesses at that boundary. Compare every original ground and the
    coverage policy of every original result, including imported results. -/
open Law.Book Law.Rel

private def extract (s : Source) : Source × List String := Id.run do
  let mut per : Block := []
  let mut names := []
  for d in s.per do
    let mut clauses := []
    for c in d.clauses do
      if c.tests.any (fun | .test _ a => a.relation == d.head.name | _ => false) then
        clauses := clauses ++ [c]
        continue
      let name := "Extracted body " ++ toString (names.length + 1)
      names := name :: names
      let helper : Definition :=
        { head := ⟨name, d.head.args ++ c.witnesses⟩, gate := d.gate
          clauses := [{c with label := name, witnesses := []}] }
      per := per ++ [helper]
      clauses := clauses ++ [{c with tests := [.test true {relation := name}]}]
    per := per ++ [{d with clauses}]
  return ({s with per}, names)

private def normalize (h : Hit) : Hit :=
  {h with binding := h.binding.mergeSort (fun a b => decide (a.1 ≤ b.1))}

private def equalBag (xs ys : List Hit) : Bool :=
  xs.length == ys.length && xs.all fun h => xs.count h == ys.count h

private def inspectBook (d : Checked) : Except String Lean.Json := do
  let s := d.source
  unless s.register.isNone && s.final.isNone do throw "use unstaged books for the survey"
  let (new,names) := extract s
  let other ← Surface.read new.text
  let a ← d.run
  let b ← other.run
  unless d.plan.rows == other.plan.rows && a.reports.length == b.reports.length do
    throw "changed readings"
  let oldPolicy := other.plan.coverage.filter fun r => !names.contains r.subject.name
  unless d.plan.coverage == oldPolicy do throw "changed coverage"
  let mut grounds := 0
  for (before,after) in a.reports.zip b.reports do
    let some xs := before.results | throw "unsettled original reading"
    let some ys := after.results | throw "unsettled transformed reading"
    let kept := ys.filter fun h => !names.contains h.conclusion.name
    unless equalBag (xs.map normalize) (kept.map normalize) do throw "changed grounds"
    grounds := grounds + xs.length
  let rules := d.plan.program.rules
  let comparisons := rules.flatMap fun r =>
    r.tests.filterMap fun
    | .numeric c =>
      if c.op != .below then none else
        some (c.terms.any (fun | .amount .. => true | _ => false) ||
          r.tests.any (fun | .literal k _ => c.roles.contains k | _ => false))
    | _ => none
  let tests := rules.flatMap Rule.tests
  let rows : List (String × Nat) := [
    ("readings", a.reports.length), ("extracted", names.length), ("grounds", grounds),
    ("compiled", rules.length), ("imports", s.dependencies.length),
    ("gates", s.definitions.countP (·.gate.isSome)),
    ("counts", tests.countP fun | .aggregate (.count ..) _ => true | _ => false),
    ("totals", tests.countP fun | .aggregate (.total ..) _ => true | _ => false),
    ("literalBounds", comparisons.count true), ("less", comparisons.length),
    ("durations", tests.countP fun | .within .. => true | _ => false),
    ("dates", tests.countP fun | .before .. => true | _ => false),
    ("actions", rules.countP fun r => (Action.ofAtom? r.result).isSome),
    ("negative", tests.countP fun | .ask false _ => true | _ => false),
    ("witnesses", rules.countP fun r => !r.projected.isEmpty),
    ("single", s.facts.countP (·.single.isSome))]
  return Lean.Json.mkObj (rows.map fun (k,n) => (k,Lean.toJson n))

def main (files : List String) : IO Unit := do
  for path in files do
    let text ← IO.FS.readFile path
    match Surface.read text >>= inspectBook with
    | .ok j => IO.println j.compress
    | .error e => throw (IO.userError s!"{path} — {e}")
