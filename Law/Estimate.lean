import Law.Types
import Law.Failure

/-!
Count before grounding. Each expression is visited once in the source.
Products of role sizes replace lists of environments. Counts use
the declared carriers, including required inputs that have no evidence.
-/
namespace Law

/-- Counts before specialization, focusing, scheduling or scope replay.
    A clause position is a clause at one head. Its witnesses multiply it
    into applications. Each application records every witness binding.
    Quantified branches count ordinary quantifiers. Terms include rows
    of counts and sums plus the pairs introduced by multiplication.
    Nodes cover source formula trees, private question bodies and ports,
    before input substitution, compiler wrappers and clause lookup. -/
structure Estimate where
  inputs : Nat := 0
  heads : Nat := 0
  clauses : Nat := 0
  applications : Nat := 0
  witnesses : Nat := 0
  quantified : Nat := 0
  terms : Nat := 0
  products : Nat := 0
  questions : Nat := 0
  nodes : Nat := 0
  deriving Repr, DecidableEq

namespace Estimate

/-- Inclusive cumulative bounds. Clause positions are bounded by applications
    because checked carriers are nonempty. Products are included in terms.
    The reference books and cases fit well below these guardrails. The
    largest observed formula trees used about 205,000 nodes. These are
    work counts and do not imply a memory or elapsed-time guarantee. -/
structure Budget where
  inputs : Nat := 65_536
  heads : Nat := 32_768
  applications : Nat := 65_536
  witnesses : Nat := 131_072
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
  limit "clause applications" n.applications b.applications
  limit "witness bindings" n.witnesses b.witnesses
  limit "quantifier branches" n.quantified b.quantified
  limit "aggregate terms" n.terms b.terms
  limit "private questions" n.questions b.questions
  limit "expression nodes" n.nodes b.nodes

private abbrev Sizes := Std.HashMap String Nat

private def sizes (b : Book) : Sizes := Id.run do
  let mut counts := Std.HashMap.ofList (b.domains.map fun (name,vs) => (name,vs.length))
  for (name,spec) in b.sorts do
    if let .role base := spec then
      if let some n := counts[base]? then counts := counts.insert name n
  return counts

private def size (counts : Sizes) (sort : String) : Evaluation Nat := do
  let some n := counts[sort]? | throw (.invalid .validation s!"unknown domain {sort}")
  return n

private def rows (counts : Sizes) (binding : Binding) : Evaluation Nat :=
  binding.foldlM (fun n (_,t) => do return n * (← size counts t)) 1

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

private def Shape.plus (l r : Shape) : Shape :=
  { width := l.width + r.width
    nodes := l.nodes + r.nodes
    separate := l.separate + r.separate
    terms := l.terms + r.terms
    products := l.products + r.products
    quantified := l.quantified + r.quantified
    questions := l.questions + r.questions }

private def Shape.times (q : Shape) (n : Nat) : Shape :=
  { width := n*q.width
    nodes := n*q.nodes
    separate := n*q.separate
    terms := n*q.terms
    products := n*q.products
    quantified := n*q.quantified
    questions := n*q.questions }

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
  | .call _ | .equal .. => return {nodes := 1}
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

private def scan (checked : CheckedBook) (query : Option Quantity) (budget : Option Budget) :
    Evaluation Estimate := do
  let b := checked.source
  let counts := sizes b
  let mut total ← scanInputs counts b.inputs budget
  for r in b.relations do
    let heads ← rows counts r.roles
    total := {total with heads := total.heads+heads}
    check budget s!"definition {r.name}" total
    for c in r.clauses do
      let subject := s!"{r.name} under {c.label}"
      let applications := heads * (← rows counts c.witnesses)
      total := {total with
        clauses := total.clauses+heads,
        applications := total.applications+applications,
        witnesses := total.witnesses+applications*c.witnesses.length}
      check budget subject total
      total := includeShape total (← formula counts c.body) applications
      check budget subject total
  for p in b.assumptions, i in [:b.assumptions.length] do
    total := includeShape total (← formula counts p)
    check budget s!"assumption {i+1}" total
  if let some q := query then
    total := includeShape total (← quantity counts q)
    check budget "quantity query" total
  return total

def render (e : Estimate) : String := String.intercalate "\n" [
  s!"{e.inputs} input tuples · {e.heads} ground heads",
  s!"{e.clauses} clause positions · {e.applications} applications · {e.witnesses} witness bindings",
  s!"{e.quantified} quantifier branches · {e.terms} aggregate terms ({e.products} product pairs)",
  s!"{e.questions} private questions · {e.nodes} expression nodes"]

end Estimate

/-- Describe structural growth for a checked book and, if supplied, a
    quantity already checked with CheckedBook.measure. -/
def CheckedBook.estimate (checked : CheckedBook) (quantity : Option Quantity := none) :
    Evaluation Estimate :=
  Estimate.scan checked quantity none

/-- Check before allocating any products of rows. This traverses the
    whole book even when the eventual query requests only a few cells. -/
def CheckedBook.preflight (checked : CheckedBook) (quantity : Option Quantity := none)
    (budget : Estimate.Budget := {}) : Evaluation Estimate :=
  Estimate.scan checked quantity (some budget)

end Law
