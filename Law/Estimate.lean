import Law.Types
import Law.Failure
import Law.Factor
import Lean.Util.SCC

/-!
Count before grounding. Products of role sizes replace lists of
environments. Counts use the declared carriers, including required
inputs that have no evidence. Retain the tests that justified a smaller
body count for use by the grounder.
-/
namespace Law

/-- Counts before specialization, focusing, scheduling or scope replay.
    A clause position is a clause at one head. Its witnesses multiply it
    into applications. Each application records every witness binding.
    An impossible application keeps its address and a one-node false body.
    Quantified branches count ordinary quantifiers. Terms include rows
    of counts and sums plus the pairs introduced by multiplication.
    Nodes cover source formula trees, private question bodies and ports,
    before input substitution, compiler wrappers and clause lookup. -/
structure Estimate where
  inputs : Nat := 0
  heads : Nat := 0
  clauses : Nat := 0
  applications : Nat := 0
  skipped : Nat := 0
  witnesses : Nat := 0
  quantified : Nat := 0
  terms : Nat := 0
  products : Nat := 0
  questions : Nat := 0
  nodes : Nat := 0
  deriving Repr, DecidableEq

namespace Estimate

/-- Inclusive cumulative bounds. Each full application requires an
    address and a body expansion. Even an impossible application needs
    an address, witness bindings and a literal. Bound addresses by the
    ordinary write budget before allocating any. The linker separately
    accounts for the inputs, heads and repeated writes of its actual plan. -/
structure Budget where
  inputs : Nat := 65_536
  heads : Nat := 32_768
  applications : Nat := 131_072
  addresses : Nat := ({} : Expansion.Limits).writes
  witnesses : Nat := 262_144
  quantified : Nat := 524_288
  terms : Nat := 524_288
  questions : Nat := 4_096
  nodes : Nat := 2_097_152
  deriving Repr, DecidableEq

private def check (budget : Option Budget) (subject : String) (n : Estimate) :
    Evaluation Unit := do
  let some b := budget | return
  let limit := fun (name : String) (requested bound : Nat) => do
    if requested > bound then
      throw <| Failure.under subject (.limit .grounding name requested bound)
  limit "input tuples" n.inputs b.inputs
  limit "ground heads" n.heads b.heads
  limit "clause applications" (n.applications - n.skipped) b.applications
  limit "ground addresses" n.applications b.addresses
  limit "witness bindings" n.witnesses b.witnesses
  limit "quantifier branches" n.quantified b.quantified
  limit "aggregate terms" n.terms b.terms
  limit "private questions" n.questions b.questions
  limit "expression nodes" n.nodes b.nodes

private structure Sizes where
  domains : Std.HashMap String Nat
  incomplete : Std.HashSet String := ∅

private def sizes (b : Book) : Sizes := Id.run do
  let mut counts := Std.HashMap.ofList (b.domains.map fun (name,vs) => (name,vs.length))
  for (name,spec) in b.sorts do
    if let .role base := spec then
      if let some n := counts[base]? then counts := counts.insert name n
  return {domains := counts}

private def size (counts : Sizes) (sort : String) : Evaluation Nat := do
  let some n := counts.domains[sort]? | throw (.invalid .validation s!"unknown domain {sort}")
  return n

private def rows (counts : Sizes) (binding : Binding) : Evaluation Nat :=
  binding.foldlM (fun n (_,t) => do return n * (← size counts t)) 1

/-- Elaboration checks the arity and domain of every recorded tuple.
    Thus distinct keys covering the product certify completeness without
    building it. A named finding supplies a cell even before it is settled.
    Ordinary record validation still rejects duplicate evidence. -/
private def Sizes.withCoverage (counts : Sizes) (checked : CheckedBook) : Evaluation Sizes := do
  let mut missing : Std.HashMap String Nat := ∅
  for input in checked.source.inputs do
    if input.mode == .required then
      missing := missing.insert input.name (← rows counts input.roles)
  let mut seen : Std.HashSet Atom := ∅
  for (a,_) in checked.source.evidence do
    if missing.isEmpty then break
    let some n := missing[a.name]? | continue
    if seen.contains a then continue
    seen := seen.insert a
    missing := if n == 1 then missing.erase a.name else missing.insert a.name (n-1)
  return {counts with incomplete := .ofList missing.keys}

/-- Width counts terms in the returned linear form. Terms also include
    nested comparisons. Nodes count traversals of the resulting formula
    trees, including repeated occurrences of a shared subtree. Private
    bodies and report ports are stored separately from the returned tree. -/
private structure Shape where
  width : Nat := 0
  nodes : Nat := 0
  separate : Nat := 0
  terms : Nat := 0
  products : Nat := 0
  quantified : Nat := 0
  questions : Nat := 0
  required : Bool := false

private def Shape.plus (l r : Shape) : Shape :=
  { width := l.width + r.width
    nodes := l.nodes + r.nodes
    separate := l.separate + r.separate
    terms := l.terms + r.terms
    products := l.products + r.products
    quantified := l.quantified + r.quantified
    questions := l.questions + r.questions
    required := l.required || r.required }

private def Shape.times (q : Shape) (n : Nat) : Shape :=
  { width := n*q.width
    nodes := n*q.nodes
    separate := n*q.separate
    terms := n*q.terms
    products := n*q.products
    quantified := n*q.quantified
    questions := n*q.questions
    required := q.required }

private def Shape.branch (q : Shape) : Shape := {q with width := 0, nodes := q.nodes+1}

private def Shape.aggregate (q : Shape) (n : Nat) : Shape :=
  let body := q.times n
  {body with width := n, terms := body.terms+n}

/-- Book.multiply retains both lists even for zero coefficients. Each
    pair adds one conjunction and visits both operand subtrees again.
    References to an existing private question reuse the same question. -/
private def Shape.multiply (l r : Shape) : Shape :=
  let total := l.plus r
  let pairs := l.width*r.width
  {total with
    width := total.width+pairs, terms := total.terms+pairs,
    products := total.products+pairs,
    nodes := total.nodes + pairs + l.nodes*r.width + r.nodes*l.width}

mutual
private def formula (counts : Sizes) : Formula → Evaluation Shape
  | .call a => return {nodes := 1, required := counts.incomplete.contains a.name}
  | .equal .. => return {nodes := 1}
  | .applies .. => return {nodes := 1, questions := 1}
  | .across _ sources body reports => do
    let q ← formula counts body
    let ports := (sources.getD []).length + 2*reports.length
    return {q with nodes := 1, separate := q.separate+q.nodes+ports, questions := q.questions+1}
  | .neg p => return (← formula counts p).branch
  | .and p q | .or p q =>
    return ((← formula counts p).plus (← formula counts q)).branch
  | .quantify _ _ t p => do
    let n ← size counts t
    let body := (← formula counts p).times n
    return {body.branch with quantified := body.quantified+n}
  | .compare _ l r => return ((← quantity counts l).plus (← quantity counts r)).branch

private def quantity (counts : Sizes) : Quantity → Evaluation Shape
  | .scalar _ | .measured .. | .size _ => return {}
  | .add l r | .sub l r => return (← quantity counts l).plus (← quantity counts r)
  | .mul l r => return (← quantity counts l).multiply (← quantity counts r)
  | .count _ t q => return (← formula counts q).aggregate (← size counts t)
  | .sumOver indices _ t q =>
    return (← formula counts q).aggregate ((← rows counts indices) * (← size counts t))
end

private def includeShape (total : Estimate) (shape : Shape) (n := 1) : Estimate :=
  {total with
    quantified := total.quantified+n*shape.quantified,
    terms := total.terms+n*shape.terms, products := total.products+n*shape.products,
    questions := total.questions+n*shape.questions,
    nodes := total.nodes+n*(shape.nodes+shape.separate)}

private def scanInputs (counts : Sizes) (inputs : List Input) (budget : Option Budget) :
    Evaluation Estimate := do
  let mut total : Estimate := {}
  for i in inputs do
    total := {total with inputs := total.inputs + (← rows counts i.roles)}
    check budget s!"input {i.name}" total
  return total

/-- Audits and reading catalogues may materialize input rows without
    grounding any definitions. Bound only the rows they actually request. -/
def checkInputs (b : Book) (inputs : List Input) (budget : Budget := {}) : Evaluation Unit := do
  discard <| scanInputs (sizes b) inputs (some budget)

/-- A necessary equality on a head or witness. Only a conjunction
    exposes further requirements. Keep at most one test per role.
    Even contradictory tests leave a safe filter, since the entire
    unmodified body is still evaluated on a match. Numeric roles and
    literals have canonical decimal spelling after type checking. -/
def constants (acc : Std.HashMap String String) : Formula → Std.HashMap String String
  | .and p q => constants (constants acc p) q
  | .equal (.role x) (.value v) | .equal (.value v) (.role x)
  | .compare .eq (.scalar (.role x)) (.scalar (.value v))
  | .compare .eq (.scalar (.value v)) (.scalar (.role x)) => acc.insert x v
  | .compare .eq (.scalar (.role x)) (.measured n _)
  | .compare .eq (.measured n _) (.scalar (.role x)) => acc.insert x (toString n)
  | _ => acc

private def candidates (counts : Sizes) (b : Book) (roles : Binding)
    (tests : Std.HashMap String String) : Evaluation Nat := do
  let mut n := 1
  for (x,t) in roles do
    if let some v := tests[x]? then
      -- An integer used in a comparison can be outside the roster.
      unless (← Evaluation.validate .validation (b.domain t)).contains v do return 0
    else n := n * (← size counts t)
  return n

/-- Labels are unique in a checked book. Each entry lists the roles
    and constant values required before expanding that clause body. -/
structure Plan where
  cost : Estimate
  tests : Std.HashMap String Binding

/-- The definitions that a request has to ground. Those that it reads,
    directly or not, are needed for the answer. The others are needed only
    if grounding could still find a fault in them, since a request must not
    hide an invalid book. The type checker has settled their calls, values
    and labels. What remains is a missing required cell, a private question,
    a coverage key, a definition without clauses, or a loop whose edges
    depend on the tuples. A definition with none of these can be left out,
    if all that it reads is either left out for the same reason or kept. -/
def focus (checked : CheckedBook) (roots : List String) : Evaluation (Std.HashSet String) := do
  let b := checked.source
  let counts ← (sizes b).withCoverage checked
  let names := b.relations.map Relation.name
  let defined := Std.HashSet.ofList names
  let graph := Std.HashMap.ofList <| b.relations.map fun r =>
    (r.name,r.references.filter defined.contains)
  let reads := fun name => graph.getD name []
  let mut needed := Std.HashSet.ofList roots
  for r in b.relations do
    let shapes ← r.clauses.mapM fun c => formula counts c.body
    if r.clauses.isEmpty || r.coverage.isSome ||
        shapes.any (fun q => q.required || q.questions != 0) then
      needed := needed.insert r.name
  let components := Lean.SCC.scc names reads
  for component in components do
    if component.length > 1 || component.any (fun name => (reads name).contains name) then
      needed := needed.insertMany component
  -- Prerequisites come first, so demand travels backwards in one pass.
  for component in components.reverse do
    if component.any needed.contains then
      needed := needed.insertMany (component ++ component.flatMap reads)
  return needed

/-- Rebind the witnesses of definitions that a request reads but does not
    ask for. A private question belongs to one application, and a missing
    required cell must be reported there, so leave those clauses alone. -/
def factor (checked : CheckedBook) (roots : List String) : Evaluation Book := do
  let b := checked.source
  let counts ← (sizes b).withCoverage checked
  let relations ← b.relations.mapM fun r => do
    if roots.contains r.name then return r
    let clauses ← r.clauses.mapM fun c => do
      let shape ← formula counts c.body
      if c.witnesses.isEmpty || shape.required || shape.questions != 0 then return c
      return Factor.clause (counts.domains.getD · 1) c
    return {r with clauses}
  return {b with relations}

private def scan (checked : CheckedBook) (query : Option Quantity) (budget : Option Budget)
    (keep : String → Bool := fun _ => true) : Evaluation Plan := do
  let b := checked.source
  let counts := sizes b
  let mut total ← scanInputs counts b.inputs budget
  let counts ← counts.withCoverage checked
  let mut tests := ∅
  for r in b.relations.filter (keep ·.name) do
    let heads ← rows counts r.roles
    total := {total with heads := total.heads+heads}
    check budget s!"definition {r.name}" total
    for c in r.clauses do
      let subject := s!"{r.name} under {c.label}"
      let applications := heads * (← rows counts c.witnesses)
      let shape ← formula counts c.body
      -- The linker must still check every private question and every
      -- use of a possibly missing required input, even behind false.
      let fixed := if shape.required || shape.questions != 0 then ∅ else constants ∅ c.body
      let mut kept := applications
      unless fixed.isEmpty do
        kept ← candidates counts b (r.roles ++ c.witnesses) fixed
        tests := tests.insert c.label fixed.toList
      let skipped := applications - kept
      total := {total with
        clauses := total.clauses+heads,
        applications := total.applications+applications,
        skipped := total.skipped+skipped,
        nodes := total.nodes+skipped,
        witnesses := total.witnesses+applications*c.witnesses.length}
      total := includeShape total shape kept
      check budget subject total
  for p in b.assumptions, i in [:b.assumptions.length] do
    total := includeShape total (← formula counts p)
    check budget s!"assumption {i+1}" total
  if let some q := query then
    total := includeShape total (← quantity counts q)
    check budget "quantity query" total
  return ⟨total,tests⟩

def render (e : Estimate) : String := String.intercalate "\n" ([
  s!"{e.inputs} input tuples · {e.heads} ground heads",
  s!"{e.clauses} clause positions · {e.applications} applications · {e.witnesses} witness bindings"] ++
  (if e.skipped == 0 then [] else
    [s!"{e.applications-e.skipped} expanded bodies · {e.skipped} constant-false bodies"]) ++ [
  s!"{e.quantified} quantifier branches · {e.terms} aggregate terms ({e.products} product pairs)",
  s!"{e.questions} private questions · {e.nodes} expression nodes"])

end Estimate

/-- Describe structural growth for a checked book and, if supplied, a
    quantity already checked with CheckedBook.measure. -/
def CheckedBook.estimate (checked : CheckedBook) (quantity : Option Quantity := none) :
    Evaluation Estimate :=
  Estimate.Plan.cost <$> Estimate.scan checked quantity none

/-- Use the same filters that justify the bound, including when
    computing a model for an editable record. A focused request counts
    only the definitions that it keeps. -/
def CheckedBook.groundPlan (checked : CheckedBook) (quantity : Option Quantity := none)
    (budget : Estimate.Budget := {}) (keep : String → Bool := fun _ => true) :
    Evaluation Estimate.Plan :=
  Estimate.scan checked quantity (some budget) keep

/-- Check before allocating any products of rows. This traverses the
    whole book. A focused request can fit even if the whole does not. -/
def CheckedBook.preflight (checked : CheckedBook) (quantity : Option Quantity := none)
    (budget : Estimate.Budget := {}) : Evaluation Estimate :=
  Estimate.Plan.cost <$> checked.groundPlan quantity budget

end Law
