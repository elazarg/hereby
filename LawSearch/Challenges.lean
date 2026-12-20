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

/-- Separate admission and scope handling from the two searches. A method
    can share work across all the property tuples in a contract. -/
structure Engine where
  name : String
  link : Book.Request → IO Model
  refute : Model → IO Refute
  separate : Observations.Task → IO (Option Observations.Difference)
  refutation : Nat → String

def linkSAT (solver : Search.Solver) (compact : Bool) (r : Book.Request)
    (o : Law.Options := {}) : IO Model := do
  let s ← Search.admit solver r
  IO.ofExcept (if compact then Diagram.reduce s o else s.expand)

def sat (solver : Search.Solver) (compact : Bool := false) : Engine where
  name := if compact then "SAT with diagram scopes" else "SAT"
  link := fun r => linkSAT solver compact r
  refute := fun m => pure fun a => Search.seek solver m (.cell a) false
  separate := Search.separate solver
  refutation := fun n => if n == 1 then "1 refutation checked" else s!"{n} refutations checked"

private def diagramTests (m : Model) : IO Refute := do
  let d ← IO.ofExcept (Diagram.evaluate m (m.outputs.map Wire.cell))
  let roots := Std.HashMap.ofList (m.outputs.zip d.outputs)
  return fun a => IO.ofExcept do
    let some q := roots[a]? | throw s!"missing property {a}"
    let (bad,store) ← (Diagram.ops.conj d.domain (Diagram.inv q)).run d.store
    if bad == 0 then return none
    let on ← {d with store}.witness bad
    let ps := m.parameters [.cell a]
    let w := Decision.overlay ps on.contains (Law.Options.base {})
    unless m.admissible.eval w && !m.run w (.cell a) do throw "failed diagram witness replay"
    return some (ps.map fun p => (p,w p))

def diagram : Engine where
  name := "diagram"
  link := fun r => IO.ofExcept do Diagram.reduce (← Diagram.admit r)
  refute := diagramTests
  separate := fun t => IO.ofExcept do
    let d ← Diagram.evaluate t.model (t.summary ++ t.questions)
    let (summary,questions) := d.outputs.splitAt t.summary.length
    let some (x,y) ← d.separate summary questions | return none
    return some (← t.replay x y)
  refutation := fun n => if n == 1 then "1 empty counterexample diagram" else s!"{n} empty counterexample diagrams"

structure ContractReport where
  signatures : Nat
  refutations : Nat
  passed : List (String × Nat)
  failures : List (Atom × Settings)

/-- As in Law.verify, test each property independently until its first
    failure. Report every failing property, even in an inherited contract. -/
def Engine.counterexample (e : Engine) (book : CheckedBook) (contract : Book) :
    IO ContractReport := do
  let (signatures,tests,request) ← IO.ofExcept (book.requestContract contract)
  let m ← e.link request
  let refute ← e.refute m
  let mut failures := #[]
  let mut count := 0
  let mut passed := #[]
  for name in tests do
    let targets := m.outputs.filter (·.name == name)
    let start := count
    for a in targets do
      if let some on ← refute a then
        failures := failures.push (a,on)
        break
      count := count + 1
    if count - start == targets.length then passed := passed.push (name,targets.length)
  return ⟨signatures,count,passed.toList,failures.toList⟩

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
