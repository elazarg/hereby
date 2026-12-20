import LawSearch.Gates
import Law.Failure
import LawSearch.Solver
import LawSearch.Observations
import Std.Sat.AIG

/-! Experimental existence checks. Every proposed model is replayed on
    the original inputs. ArithmeticAIG proves refutations on the linked model. -/
open Law Std.Sat
open Std.Tactic.BVDecide

namespace Law.Search

/-- A record tag gives two disjoint parameter spaces without renaming user identifiers. -/
abbrev Bit := Bool × Parameter
abbrev Graph := AIG Bit
abbrev Edge := AIG.Fanin

/-- Only append declarations. A reference can then be interpreted in
    the final graph even when its creator ran many steps earlier. -/
structure Build (α : Type) where
  run : Graph → Except String (α × Graph)
  extendsGraph : ∀ g x r, run g = .ok (x,r) → AIG.IsPrefix g.decls r.decls

namespace Build

theorem extend {g r t : Graph} (hg : AIG.IsPrefix g.decls r.decls)
    (hr : AIG.IsPrefix r.decls t.decls) : AIG.IsPrefix g.decls t.decls := by
  refine ⟨Nat.le_trans hg.size_le hr.size_le,?_⟩
  intro i hi
  exact (hr.idx_eq i (Nat.lt_of_lt_of_le hi hg.size_le)).trans (hg.idx_eq i hi)

instance : Monad Build where
  pure a := ⟨fun g => .ok (a,g), by
    intro g x r h
    cases h
    exact .rfl⟩
  bind x f := ⟨fun g => match x.run g with
    | .ok (a,i) => (f a).run i
    | .error e => .error e, by
      intro g b r h
      split at h
      · next a i hx => exact extend (x.extendsGraph g a i hx) ((f a).extendsGraph i b r h)
      · contradiction⟩

theorem run_bind (x : Build α) (f : α → Build β) (g : Graph) :
    (x >>= f).run g = match x.run g with
    | .ok (a,i) => (f a).run i
    | .error e => .error e := rfl

private theorem ext {x y : Build α} (h : ∀ g, x.run g = y.run g) : x = y := by
  cases x; cases y; congr; exact funext h

instance : LawfulMonad Build := LawfulMonad.mk' _
  (by
    intro α x
    apply ext
    intro g
    change (x >>= pure).run g = _
    rw [run_bind]
    cases x.run g <;> rfl)
  (by intros; rfl)
  (by
    intro α β γ x f k
    apply ext
    intro g
    simp only [run_bind]
    cases x.run g <;> rfl)

end Build

def lit (b : Bool) : Edge := .mk 0 b
def inv (a : Edge) := a.flip true

def ref (g : Graph) (a : Edge) : Except String (AIG.Ref g) :=
  if h : a.gate < g.decls.size then .ok ⟨a.gate,a.invert,h⟩
  else .error "forward graph reference"

private def push (e : AIG.Entrypoint Bit) : Edge × Graph :=
  (.mk e.ref.gate e.ref.invert,e.aig)

def atom (b : Bit) : Build Edge :=
  ⟨fun g => .ok (push (g.mkAtomCached b)), by
    intro g x r h
    cases h
    exact AIG.LawfulOperator.isPrefix_aig (f := AIG.mkAtomCached) g b⟩

def binary (op : (g : Graph) → AIG.BinaryInput g → AIG.Entrypoint Bit)
    [AIG.LawfulOperator Bit AIG.BinaryInput op] (a b : Edge) : Build Edge :=
  ⟨fun g => match ref g a, ref g b with
    | .ok x, .ok y => .ok (push (op g ⟨x,y⟩))
    | .error e, _ | _, .error e => .error e, by
      intro g x r h
      split at h
      · next a b _ _ =>
        cases h
        exact AIG.LawfulOperator.isPrefix_aig (f := op) g ⟨a,b⟩
      all_goals contradiction⟩

def conj := binary AIG.mkAndCached
def disj := binary AIG.mkOrCached
def diff := binary AIG.mkXorCached

def ops : Gates Build Edge := ⟨lit, inv, conj, disj, diff⟩

/-- Retain the public roster. Constants may include pins and initial false
    registers. A later write shadows either kind of constant. -/
def prepare (m : Model) (ports : List Wire) (o : Law.Options := {}) : Model.Query :=
  (m.focus ports o).specialize ports o

def inputs (side : Bool) (ps : List Parameter) (o : Law.Options) : Build (Parameter → Edge) := do
  let vars ← ps.foldlM (fun table p => do
    return table.insert p (← atom (side,p)))
    (∅ : Std.HashMap Parameter Edge)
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

/-- The common certificate step. ArithmeticAIG composes it with the
    lowering proofs for admission, a single port and a pair of records. -/
theorem checked (e : AIG.Entrypoint Bit) (proof : Array LRAT.IntAction)
    (h : LRAT.check proof (AIG.toCNF e)) : e.Unsat :=
  (AIG.toCNF_equisat e).mp (LRAT.check_sound _ _ h)

def solveChecked (solver : Solver) (e : AIG.Entrypoint Bit) : Execution (Option (List Bit) × Nat) := do
  let cnf := AIG.toCNF e
  let some on ← solver.solveChecked cnf | return (none,cnf.clauses.size)
  let mut ps := []
  for (decl,i) in e.aig.decls.zipIdx do
    if let .atom p := decl then
      if on.contains i then ps := p :: ps
  return (some ps,cnf.clauses.size)

def solve (solver : Solver) (e : AIG.Entrypoint Bit) : IO (Option (List Bit) × Nat) :=
  Execution.text (solveChecked solver e)

def extract (side : Bool) (bits : List Bit) : List Parameter :=
  bits.filterMap fun (s,p) => if s == side then some p else none

def domainGoal (domain : Expr Parameter) : Build Edge := do
  ops.lower (← inputs false domain.vars.eraseDups {}) domain

/-- Preserve canonical domain simplification on reference-sized books.
    For a wider domain only the checked positive witness permits linking. -/
def admitChecked (solver : Solver) (r : Book.Request) : Execution Schedule := do
  let ps := r.domain.vars.eraseDups
  if ps.length ≤ Decision.maxParameters then return ← ofExcept r.referenceChecked
  let graph ← ofExcept <| Evaluation.validate .search (build (domainGoal r.domain))
  let result ← try solveChecked solver graph
    catch e => throw (e.under "assumptions")
  let (some bits,_) := result | throw (Failure.inconsistent.under "assumptions")
  ofExcept (r.admitChecked (extract false bits))

def admit (solver : Solver) (r : Book.Request) : IO Schedule :=
  Execution.text (admitChecked solver r)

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
def seekChecked (solver : Solver) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (verbose := false) :
    Execution (Option (List (Parameter × Bool))) := do
  ofExcept (Evaluation.validate .query (m.checkOptions o))
  ofExcept (Evaluation.validate .query (m.checkPorts [target]))
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw (Failure.invalid .query "this experiment only tests unquantified ports")
  let q := prepare m [target] o
  let truth := fun (on : List Parameter) =>
    let w := Decision.overlay q.parameters on.contains o.base
    m.admissible.eval w && (m.run w target == value)
  let e ← ofExcept (Evaluation.validate .search (build (goal m q target value o)))
  let (bits,clauses) ← solveChecked solver e
  let found := bits.map (extract false)
  if let some on := found then
    unless truth on do throw (Failure.rejected .replay "failed witness replay")
  if verbose then
    let outcome := if found.isSome then "SAT replayed" else "UNSAT checked"
    Execution.load .output <| IO.println (s!"{value} · {q.parameters.length} parameters · {q.steps.length} steps · " ++
      s!"{e.aig.decls.size} nodes · {clauses} clauses · {outcome}")
  return found.map fun on => q.parameters.map fun p => (p,on.contains p)

def seek (solver : Solver) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (verbose := false) :
    IO (Option (List (Parameter × Bool))) :=
  Execution.text (seekChecked solver m target value o verbose)

def search (solver : Solver) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (showRecord := false) : IO Bool := do
  let found ← seek solver m target value o (verbose := true)
  if showRecord then
    if let some settings := found then
      for (p,v) in settings do IO.println s!"  {p} = {v}"
  return found.isSome

end Law.Search
