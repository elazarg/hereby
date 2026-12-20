import Gates
import Solver
import Observations
import Std.Sat.AIG

/-! Experimental existence checks. Every proposed model is replayed on
    the original inputs. Negative certificates apply to the lowered graph. -/
open Law Std.Sat
open Std.Tactic.BVDecide

namespace Search

/-- A record tag gives two disjoint parameter spaces without renaming user identifiers. -/
abbrev Bit := Bool × Parameter
abbrev Graph := AIG Bit
abbrev Edge := AIG.Fanin
abbrev Build := StateT Graph (Except String)

def lit (b : Bool) : Edge := .mk 0 b
def inv (a : Edge) := a.flip true

def ref (g : Graph) (a : Edge) : Except String (AIG.Ref g) :=
  if h : a.gate < g.decls.size then .ok ⟨a.gate,a.invert,h⟩
  else .error "forward graph reference"

def push (e : AIG.Entrypoint Bit) : Build Edge := do
  set e.aig
  return .mk e.ref.gate e.ref.invert

def binary (op : (g : Graph) → AIG.BinaryInput g → AIG.Entrypoint Bit)
    (a b : Edge) : Build Edge := do
  let g ← get
  let x ← ofExcept (ref g a)
  let y ← ofExcept (ref g b)
  push (op g ⟨x,y⟩)

def conj := binary AIG.mkAndCached
def disj := binary AIG.mkOrCached
def diff := binary AIG.mkXorCached

def ops : Gates Build Edge := ⟨lit, inv, conj, disj, diff⟩

/-- Retain the public roster. Constants may include pins and initial false
    registers. A later write shadows either kind of constant. -/
def prepare (m : Model) (ports : List Wire) (o : Law.Options := {}) : Model.Query :=
  let q := m.focus ports o
  let free := Std.HashSet.ofList q.parameters
  let known := fun k => match k with
    | Wire.param p => if free.contains p then none else some (o.base p)
    | _ => some false
  {q with steps := Program.residual q.steps ports known}

def inputs (side : Bool) (ps : List Parameter) (o : Law.Options) : Build (Parameter → Edge) := do
  let mut vars : Std.HashMap Parameter Edge := ∅
  for p in ps do vars := vars.insert p (← push ((← get).mkAtomCached (side,p)))
  return fun p => vars.getD p (lit (o.base p))

def run (m : Model) (q : Model.Query) (side : Bool) (o : Law.Options) :
    Build (Edge × (Wire → Edge)) := do
  let input ← inputs side q.parameters o
  let allowed ← ops.lower input m.admissible
  let base := fun k => match k with
    | Wire.param p => input p
    | _ => lit false
  let state ← ops.execute base q.steps
  return (allowed, fun k => state.getD k (base k))

def goal (m : Model) (q : Model.Query) (target : Wire) (value : Bool)
    (o : Law.Options) : Build Edge := do
  let (allowed,read) ← run m q false o
  conj allowed ((read target).flip (!value))

def build (task : Build Edge) : Except String (AIG.Entrypoint Bit) := do
  let (e,g) ← task.run .empty
  return ⟨g,← ref g e⟩

/-- The proof boundary starts at the graph. The translation from Law
    above it is tested against enumeration, not verified. -/
theorem checked (e : AIG.Entrypoint Bit) (proof : Array LRAT.IntAction)
    (h : LRAT.check proof (AIG.toCNF e)) : e.Unsat :=
  (AIG.toCNF_equisat e).mp (LRAT.check_sound _ _ h)

def solve (solver : Solver) (e : AIG.Entrypoint Bit) : IO (Option (List Bit) × Nat) := do
  let cnf := AIG.toCNF e
  let some on ← solver.solve cnf | return (none,cnf.clauses.size)
  let mut ps := []
  for (decl,i) in e.aig.decls.zipIdx do
    if let .atom p := decl then
      if on.contains i then ps := p :: ps
  return (some ps,cnf.clauses.size)

def extract (side : Bool) (bits : List Bit) : List Parameter :=
  bits.filterMap fun (s,p) => if s == side then some p else none

/-- Preserve canonical domain simplification on reference-sized books.
    For a wider domain only the checked positive witness permits linking. -/
def admit (solver : Solver) (r : Book.Request) : IO Schedule := do
  let ps := r.domain.vars.eraseDups
  if ps.length ≤ Decision.maxParameters then return ← IO.ofExcept r.reference
  let graph ← IO.ofExcept <| build do ops.lower (← inputs false ps {}) r.domain
  let (some bits,_) ← solve solver graph
    | throw (IO.userError "assumptions — no admissible world in the SAT encoding")
  IO.ofExcept (r.admit (extract false bits))

/-- Align the entire signal. A discrepancy on a single promised tuple
    or ground suffices. No free input of one record constrains the other. -/
def pair (task : Observations.Task) : Build Edge := do
  let q := prepare task.model task.ports
  let (a,x) ← run task.model q false {}
  let (b,y) ← run task.model q true {}
  let mismatches := fun (ks : List Wire) => ks.foldlM
    (fun acc k => do disj acc (← diff (x k) (y k))) (lit false)
  let same := inv (← mismatches task.summary)
  conj (← conj a b) (← conj same (← mismatches task.questions))

def separate (solver : Solver) (task : Observations.Task) :
    IO (Option Observations.Difference) := do
  IO.ofExcept (task.model.checkPorts task.ports)
  let graph ← IO.ofExcept (build (pair task))
  let (some bits,_) ← solve solver graph | return none
  return some (← IO.ofExcept (task.replay (extract false bits) (extract true bits)))

/-- Check an existential claim. Replay in the original, unsliced program
    with the same parameter identity, pins and admissibility test. -/
def seek (solver : Solver) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (verbose := false) :
    IO (Option (List (Parameter × Bool))) := do
  IO.ofExcept (m.checkOptions o)
  IO.ofExcept (m.checkPorts [target])
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw (IO.userError "this experiment only tests unquantified ports")
  let q := prepare m [target] o
  let truth := fun (on : List Parameter) =>
    let w := Decision.overlay q.parameters on.contains o.base
    m.admissible.eval w && (m.run w target == value)
  let e ← IO.ofExcept (build (goal m q target value o))
  let (bits,clauses) ← solve solver e
  let found := bits.map (extract false)
  if let some on := found then
    unless truth on do throw (IO.userError "failed witness replay")
  if verbose then
    let outcome := if found.isSome then "SAT replayed" else "UNSAT checked"
    IO.println (s!"{value} · {q.parameters.length} parameters · {q.steps.length} steps · " ++
      s!"{e.aig.decls.size} nodes · {clauses} clauses · {outcome}")
  return found.map fun on => q.parameters.map fun p => (p,on.contains p)

def search (solver : Solver) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (showRecord := false) : IO Bool := do
  let found ← seek solver m target value o (verbose := true)
  if showRecord then
    if let some settings := found then
      for (p,v) in settings do IO.println s!"  {p} = {v}"
  return found.isSome

structure ContractReport where
  signatures : Nat
  refutations : Nat
  failure : Option (Atom × List (Parameter × Bool)) := none

/-- One counterexample suffices. We do not issue Law's 'verified' result
    on an unchecked translation, even with a checked graph refutation. -/
def counterexample (solver : Solver) (book : CheckedBook) (contract : Book) :
    IO ContractReport := do
  let (signatures,tests) ← IO.ofExcept (book.prepareContract contract)
  let combined := {book.source with relations := book.source.relations ++ tests}
  let request ← IO.ofExcept (combined.requestRelations (tests.map Relation.name))
  let m ← IO.ofExcept (← admit solver request).expand
  for (a,i) in m.outputs.zipIdx do
    if let some on ← seek solver m (.cell a) false then return ⟨signatures,i,some (a,on)⟩
  return ⟨signatures,m.outputs.length,none⟩

end Search
