import Law.Book.Decisions

/-! A named calculation writes ordinary typed relations. A partial decision
    also writes its domain of definition, at precisely the same key. -/
namespace Law.Book
open Law.Rel Law.Draft

inductive Formula where
  | number (reduction : Reduction) (source : String)
  | decision (q : Quantifier) (test roster settled : String)
  deriving DecidableEq, Repr

structure Computation where
  head : Atom
  formula : Formula
  deriving DecidableEq, Repr

def Computation.text (c : Computation) :=
  "  " ++ c.head.text ++ " = " ++ match c.formula with
  | .number m source => m.text ++ " in " ++ quote source
  | .decision q test roster settled =>
    q.text ++ " " ++ quote test ++ " over " ++ quote roster ++ " decided as " ++ quote settled

def Computation.parse (line : String) : Except String Computation := do
  let [head,body] := split (line.dropPrefix "  ").toString " = " | throw "expected one calculation"
  let some sig := atom? head | throw "expected a named calculation with typed arguments"
  let formula ← match body.splitOn "\"" with
    | ["count ",k," in ",a,""] => pure (Formula.number (.count k) a)
    | ["total ",w," over ",k," in ",a,""] => pure (.number (.total w k) a)
    | [word,test," over ",roster," decided as ",settled,""] =>
      pure (.decision (← Quantifier.parse (word.dropSuffix " ").toString) test roster settled)
    | _ => throw ("expected a count, a total or a roster decision for " ++ sig.name)
  let c := Computation.mk sig formula
  unless c.text == line do throw "invalid calculation layout"
  return c

def Computation.reads (c : Computation) : Names :=
  match c.formula with
  | .number _ a => [a]
  | .decision _ test roster _ => [test,roster]

/-- Negative evidence for a member depends on the actual coverage
    producers as well as the roster and the test. -/
def Computation.dependencies (c : Computation) (policy : Coverage.Policy) : Names := Id.run do
  let .decision _ test .. := c.formula | return c.reads
  return c.reads ++ policy.filterMap fun req => do
    guard (req.subject.name == test)
    return (← req.guard).name

def Computation.gate (c : Computation) : Option Atom :=
  match c.formula with
  | .number .. => none
  | .decision _ _ _ settled => some {c.head with name := settled}

def Computation.outputs (c : Computation) := c.head :: c.gate.toList

def Computation.coverage (c : Computation) : Coverage.Policy :=
  c.gate.toList.map fun a => ⟨c.head,some a⟩

def Computation.groups (c : Computation) :=
  match c.formula with
  | .number .. => c.head.args.dropLast
  | .decision .. => c.head.args

/-- A total reduction has one value per group, even for empty groups.
    Use the finite declared codomain and reject an unrepresentable value. -/
def Computation.validate (c : Computation) (p : Program) (results : List Atom)
    (policy : Coverage.Policy) : Except String Unit := do
  let find := fun (sigs : List Atom) k =>
    needSome ("unknown calculation source " ++ quote k) (sigs.find? (·.name == k))
  for out in c.outputs do
    unless validName out.name && !Action.reserved out.name do throw "invalid calculation output"
    for x in out.args do discard <| p.domain x
  match c.formula with
  | .number m relation =>
    let a ← find (p.inputs ++ p.outputs) relation
    Coverage.requireTotal policy a.name "numeric reduction"
    unless unique m.columns && m.columns.all a.args.contains &&
        a.args.filter (!m.columns.contains ·) == c.groups do
      throw ("expected every grouping role in order for " ++ c.head.name)
    let some value := c.head.args.getLast? | throw "missing result column"
    if let .total w _ := m then
      unless (← p.domain w) == (← p.domain value) do throw "total changes unit"
  | .decision _ test roster _ =>
    let a ← find results roster
    let b ← find results test
    unless a.args == b.args && c.groups.all a.args.contains do
      throw "roster and test need identical ordered roles and visible grouping keys"
    Coverage.requireTotal policy roster "opportunity roster"

def Computation.run (c : Computation) (p : Program) (policy : Coverage.Policy)
    (record : Record) (ask : Lookup) (hits : List Hit) : Except String (List Hit) := do
  let mut out := #[]
  for env in ← bindRoles p record.frame c.groups c.head.name do
    let emit := fun (a : Atom) (binding : Env) => do
      return Hit.mk c.head.name binding (← ground binding a)
    match c.formula with
    | .number m relation =>
      let some a := (p.inputs ++ p.outputs).find? (·.name == relation) | throw "missing reduction source"
      let some value := c.head.args.getLast? | throw "missing result column"
      let n ← m.observe p record.frame (viewed p record.frame ask) env a
      out := out.push (← emit c.head (env ++ [(value,toString n)]))
    | .decision q test roster settled =>
      let some a := (p.inputs ++ p.outputs).find? (·.name == roster) | throw "missing roster"
      let members := Candidate.collect policy a test env hits
      match q.evaluate (Candidate.tally (some members)) with
      | .pending => throw "unexpected pending calculation"
      | .unresolved => pure ()
      | status =>
        out := out.push (← emit {c.head with name := settled} env)
        if status == .yes then out := out.push (← emit c.head env)
  return out.toList

end Law.Book
