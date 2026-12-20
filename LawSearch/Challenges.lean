import LawSearch.Pair
import LawSearch.Reduce
import LawSearch.Search

/-! A property asks for one failed tuple. Information loss asks for two
    records. Both use the book's own assumptions and the selected search
    method. Replay never settles evidence and rebuilds the book. -/
namespace Law.Scale
open Law

abbrev Settings := List (Parameter × Bool)
abbrev Refute := Atom → IO (Option Settings)
abbrev RefuteChecked := Atom → Execution (Option Settings)

/-- Separate admission and scope handling from the two searches. A method
    can share work across all the property tuples in a contract. -/
structure Engine where
  name : String
  linkChecked : Book.Request → Execution Model
  refuteChecked : Model → Execution RefuteChecked
  separate : Observations.Task → IO (Option Observations.Difference)
  refutation : Nat → String

def Engine.link (e : Engine) (r : Book.Request) : IO Model :=
  Execution.text (e.linkChecked r)

def Engine.refute (e : Engine) (m : Model) : IO Refute := do
  let seek ← Execution.text (e.refuteChecked m)
  return fun a => Execution.text (seek a)

def linkSATChecked (solver : Search.Solver) (compact : Bool) (r : Book.Request)
    (o : Law.Options := {}) : Execution Model := do
  let s ← Search.admitChecked solver r
  ofExcept (if compact then Diagram.reduceChecked s o else s.expandChecked)

def linkSAT (solver : Search.Solver) (compact : Bool) (r : Book.Request)
    (o : Law.Options := {}) : IO Model :=
  Execution.text (linkSATChecked solver compact r o)

def sat (solver : Search.Solver) (compact : Bool := false) : Engine where
  name := if compact then "SAT with diagram scopes" else "SAT"
  linkChecked := fun r => linkSATChecked solver compact r
  refuteChecked := fun m => pure fun a => Search.seekChecked solver m (.cell a) false
  separate := Search.separate solver
  refutation := fun n => if n == 1 then "1 refutation checked" else s!"{n} refutations checked"

private def diagramTests (budget : Nat) (m : Model) : Execution RefuteChecked := do
  let d ← ofExcept (Diagram.evaluateChecked m (m.outputs.map Wire.cell) budget)
  let roots := Std.HashMap.ofList (m.outputs.zip d.outputs)
  return fun a => do
    let some q := roots[a]? | throw (Failure.incomplete .diagram s!"missing property {a}")
    let (bad,store) ← ofExcept ((Diagram.ops.conj d.domain (Diagram.inv q)).runChecked d.store)
    if bad == 0 then return none
    let on ← ofExcept (({d with store}.witness bad).mapError (Failure.rejected .diagram))
    let ps := m.parameters [.cell a]
    return some (ps.map fun p => (p,on.contains p))

def diagramWithBudget (budget : Nat) : Engine where
  name := "diagram"
  linkChecked := fun r => ofExcept do
    Diagram.reduceChecked (← Diagram.admitChecked r budget) (budget := budget)
  refuteChecked := diagramTests budget
  separate := fun t => IO.ofExcept do
    let d ← Diagram.text (Diagram.evaluateChecked t.model (t.summary ++ t.questions) budget)
    let (summary,questions) := d.outputs.splitAt t.summary.length
    let some (x,y) ← d.separate summary questions | return none
    return some (← t.replay x y)
  refutation := fun n => if n == 1 then "1 empty counterexample diagram" else s!"{n} empty counterexample diagrams"

def diagram : Engine := diagramWithBudget 100000

/-- Search each tuple in the same order as the reference interpreter.
    The engine also checks the witness or the absence of a counterexample. -/
def Engine.verifyChecked (e : Engine) (c : PreparedContract) : Execution Verification := do
  let m ← e.linkChecked (← ofExcept c.requestChecked)
  let refute ← e.refuteChecked m
  let result ← c.checkChecked m fun a => do
    try refute a catch err => throw (err.under a.text)
  ofExcept result

def Engine.verify (e : Engine) (c : PreparedContract) : IO Verification :=
  Execution.text (e.verifyChecked c)

def Engine.counterexample (e : Engine) (book : CheckedBook) (contract : Book) :
    IO Verification := do
  e.verify (← IO.ofExcept (book.prepareContract contract))

/-- Compile relational projection to a collection of disjunctions. A
    shortened input key cannot be a source cell because each input has
    fixed arity. The original model stays intact for independent replay. -/
private def observation (p : Projection.Problem) : Observations.Task := Id.run do
  let mut groups : Std.HashMap Atom (List (Expr Wire)) := ∅
  for (a,_) in p.evidence do
    if p.affected a then
      let k := p.project a
      groups := groups.insert k (.var (.cell a) :: groups.getD k [])
  let rows := groups.toList.map fun (a,xs) => Assignment.mk (Wire.cell a) (Expr.any xs)
  let model := {p.model with circuit := p.model.circuit ++ rows}
  let providers := (p.model.parameters p.ports).filter (· matches .provider ..)
  return ⟨model, p.keys.map Wire.cell ++ providers.map Wire.param, p.model.outputs.map Wire.cell, []⟩

def Engine.forget (e : Engine) (b : Book) (result : String) (remove : List String) :
    IO (Option Projection.Difference) := do
  let (r,problem) ← IO.ofExcept (Projection.request b result remove)
  let p ← IO.ofExcept (problem (← e.link r))
  let some d ← e.separate (observation p) | return none
  return some (← IO.ofExcept (p.replay d.first.on d.second.on))

def Engine.preserve (e : Engine) (b : Book) (r : Observations.Request) :
    IO (Option Observations.Difference) := do
  let req ← IO.ofExcept (b.requestRelations (r.summary ++ r.questions).eraseDups)
  let t ← IO.ofExcept (Observations.prepareOn (← e.link req) r.summary r.questions r.grounds
    (b.evidence.map Prod.fst))
  e.separate t

end Law.Scale
