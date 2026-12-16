import Law.Query

/-! Inspect a ground premise independently of its polarity in a rule.
    Input inspection reads the certified record even when a different
    lookup would prevent execution. Results still use the stage query. -/
namespace Law.Book
open Law.Rel

/-- Location in the book. A generated choice is a hypothetical assignment. -/
inductive Location where
  | shared
  | reading
  | field (name : String)
  deriving DecidableEq, Repr

inductive Entry where
  | recorded (location : Location) (value : Bool)
  | omitted
  | missing
  | filtered (location : Location)
  | unresolved (location : Location) (reason : String)
  deriving DecidableEq, Repr

def Entry.value? : Entry → Option Bool
  | .recorded _ b => some b
  | .omitted | .filtered _ => some false
  | .missing | .unresolved .. => none

def Entry.raw (r : Record) (a : Atom) (loc : Location) : Entry :=
  match r.fixed.lookup a with
  | some b => .recorded loc b
  | none => if r.closed.contains a.name then .omitted else .missing

theorem Entry.raw_agrees (r : Record) (a : Atom) (loc : Location) (h : r.disputed = []) :
    (raw r a loc).value? = (r.lookup [] a).toOption := by
  cases e : r.fixed.lookup a <;> by_cases t : a.name ∈ r.closed <;>
    simp [raw, Record.lookup, e, h, t] <;> rfl

/-- Only a raw positive can be excluded by an earliest view. -/
def Entry.effective (p : Program) (r : Record) (a : Atom) (loc : Location) : Entry :=
  match raw r a loc with
  | .recorded _ true =>
    match viewed p r.frame (r.lookup []) a with
    | .ok true => .recorded loc true
    | .ok false => .filtered loc
    | .error reason => .unresolved loc reason
  | entry => entry

theorem Entry.effective_agrees (p : Program) (r : Record) (a : Atom) (loc : Location)
    (h : r.disputed = []) :
    (effective p r a loc).value? = (viewed p r.frame (r.lookup []) a).toOption := by
  have eq := raw_agrees r a loc h
  unfold effective
  split
  · cases viewed p r.frame (r.lookup []) a with
    | error => rfl
    | ok b => cases b <;> rfl
  · rename_i _ he
    rw [eq]
    have neg : r.lookup [] a ≠ .ok true := by
      intro pos
      rw [pos] at eq
      generalize raw r a loc = entry at eq he
      cases entry <;> simp [value?, Except.toOption] at eq he
      grind
    cases e : r.lookup [] a with
    | error => simp [viewed, e, Bind.bind, Except.bind]
    | ok b => cases b <;> simp [viewed, e, Bind.bind, Except.bind] <;> first | rfl | contradiction

inductive Origin where
  | input (entry : Entry)
  | calculated (contract : String) (answer : Answer)
  | derived (answer : Answer)
  deriving DecidableEq, Repr

/-- A field covers negative choices too. Resolve its precise ground cells,
    since fields with the same relation can describe different groups. -/
structure EvidenceIndex where
  choices : List (Atom × String)
  calculators : List (String × String)

def Certified.evidenceIndex {catalog} (d : Certified catalog) : Except String EvidenceIndex := do
  let columns ← d.source.evidence.fields.mapM fun f => do
    return (← Fields.column d.plan.program f).map fun (_,a) => (a,f.name)
  let calculators := d.source.dependencies.flatMap fun dep =>
    dep.computed.map fun sig => (sig.name,dep.request.relation)
  let localCalcs := d.source.calculations.flatMap fun c =>
    c.outputs.map fun sig => (sig.name,c.head.name)
  return ⟨columns.flatten,calculators ++ localCalcs⟩

def EvidenceIndex.input (index : EvidenceIndex) (p : Plan) (r : Record) (a : Atom) : Entry := Id.run do
  let loc := if let some field := index.choices.lookup a then Location.field field
    else if (p.base.fixed.lookup a).isSome then .shared else .reading
  Entry.effective p.program r a loc

def EvidenceIndex.result (index : EvidenceIndex) (a : Atom) (answer : Answer) : Origin :=
  match index.calculators.lookup a.name with
  | some contract => .calculated contract answer
  | none => .derived answer

/-- Inspecting an open cell gives no authorization for a negative premise.
    Derived questions preserve the same cutoffs, missing keys and errors as query. -/
def Certified.inspect {catalog} (d : Certified catalog) (target : Atom) (cut : Option Cutoff := none) :
    Except String (List (Option Nat × Origin)) := do
  let index ← d.evidenceIndex
  let p := d.plan
  if let some sig := d.source.inputs.find? (·.name == target.name) then
    p.checkTarget sig target
    if p.middle.isNone && cut.isSome then throw "this document has no register"
    return p.rows.zipIdx.map fun (row,i) =>
      let r := {p.base with fixed := p.base.fixed ++ row.facts}
      (some (i+1),.input (index.input p r target))
  return (← d.query target cut).map fun (i,answer) => (i,index.result target answer)

end Law.Book
