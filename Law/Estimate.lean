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

private def Budget.uses (b : Budget) (n : Estimate) : List (String × Nat × Nat) :=
  [("input tuples",n.inputs,b.inputs),
   ("ground heads",n.heads,b.heads),
   ("clause applications",n.applications - n.skipped,b.applications),
   ("ground addresses",n.applications,b.addresses),
   ("witness bindings",n.witnesses,b.witnesses),
   ("quantifier branches",n.quantified,b.quantified),
   ("aggregate terms",n.terms,b.terms),
   ("private questions",n.questions,b.questions),
   ("expression nodes",n.nodes,b.nodes)]

private def check (budget : Option Budget) (subject : String) (n : Estimate) :
    Evaluation Unit := do
  let some b := budget | return
  for (name,requested,bound) in b.uses n do
    if requested > bound then
      throw <| Failure.under subject (.limit .grounding name requested bound)

/-- How far these counts are over the limits, as parts of each limit in
    millionths. It is zero exactly when they are admitted. -/
private def Budget.excess (b : Budget) (n : Estimate) : Nat :=
  (b.uses n).foldl (fun total (_,requested,bound) =>
    if requested ≤ bound then total
    else total + (requested-bound) * 1_000_000 / (bound+1) + 1) 0

private def combine (f : Nat → Nat → Nat) (l r : Estimate) : Estimate :=
  { inputs := f l.inputs r.inputs
    heads := f l.heads r.heads
    clauses := f l.clauses r.clauses
    applications := f l.applications r.applications
    skipped := f l.skipped r.skipped
    witnesses := f l.witnesses r.witnesses
    quantified := f l.quantified r.quantified
    terms := f l.terms r.terms
    products := f l.products r.products
    questions := f l.questions r.questions
    nodes := f l.nodes r.nodes }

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

/-- What one clause adds to the counts at all of its heads, and the
    constants that a full application has to match. -/
private def clauseCost (counts : Sizes) (b : Book) (r : Relation) (c : Clause) :
    Evaluation (Estimate × Binding) := do
  let heads ← rows counts r.roles
  let applications := heads * (← rows counts c.witnesses)
  let shape ← formula counts c.body
  -- The linker must still check every private question and every
  -- use of a possibly missing required input, even behind false.
  let fixed := if shape.required || shape.questions != 0 then ∅ else constants ∅ c.body
  let kept ← if fixed.isEmpty then pure applications
    else candidates counts b (r.roles ++ c.witnesses) fixed
  let skipped := applications - kept
  let base := {clauses := heads, applications, skipped, nodes := skipped,
               witnesses := applications*c.witnesses.length}
  return (includeShape base shape kept,fixed.toList)

/-- Groups of definitions that read each other, prerequisites first. The
    flag marks a loop. Every ground dependency follows a reference in the
    source, so a loop among tuples stays inside one marked group. -/
private def groups (b : Book) : (String → List String) × List (List String × Bool) :=
  let names := b.relations.map Relation.name
  let defined := Std.HashSet.ofList names
  let graph := Std.HashMap.ofList <| b.relations.map fun r =>
    (r.name,r.references.filter defined.contains)
  let reads := fun name => graph.getD name []
  (reads,(Lean.SCC.scc names reads).map fun group =>
    (group,group.length > 1 || group.any fun name => (reads name).contains name))

/-- A request reads the answers of some definitions. For some of those it
    also explains the answer, so their grounds must keep their witnesses.
    Neither list says which definitions decide whether the book is valid.
    focus adds those, and factor leaves them as they are. -/
structure Demand where
  reads : List String
  explains : List String := reads

/-- The definitions that a request has to ground. Those that it reads,
    directly or not, are needed for the answer. The others are needed only
    if grounding could still find a fault in them, since a request must not
    hide an invalid book. The type checker has settled their calls, values
    and labels. What remains is a missing required cell, a private question,
    a coverage key, a definition without clauses, or a loop whose edges
    depend on the tuples. A definition with none of these can be left out,
    if all that it reads is either left out for the same reason or kept. -/
def focus (checked : CheckedBook) (demand : Demand) : Evaluation (Std.HashSet String) := do
  let b := checked.source
  let counts ← (sizes b).withCoverage checked
  let (reads,components) := groups b
  let mut needed := Std.HashSet.ofList (demand.reads ++ demand.explains)
  for r in b.relations do
    let shapes ← r.clauses.mapM fun c => formula counts c.body
    if r.clauses.isEmpty || r.coverage.isSome ||
        shapes.any (fun q => q.required || q.questions != 0) then
      needed := needed.insert r.name
  for (component,loop) in components do
    if loop then needed := needed.insertMany component
  -- Prerequisites come first, so demand travels backwards in one pass.
  for (component,_) in components.reverse do
    if component.any needed.contains then
      needed := needed.insertMany (component ++ component.flatMap reads)
  return needed

/-- A clause that can be rebound, and what that saves of the budget. -/
structure Rebinding where
  clause : Clause
  before : Estimate
  after : Estimate

/-- Find the clauses whose witnesses can be bound separately. The rewritten
    clause has the same truth value, but that is not enough to keep the
    book's faults. A private question belongs to one application, and a
    missing required cell must be reported there. In a loop, one true
    witness could erase the reference that makes the loop invalid. Leave
    all of those alone, and every definition whose grounds are explained. -/
def rebindings (checked : CheckedBook) (explained : List String)
    (keep : String → Bool := fun _ => true) : Evaluation (List Rebinding) := do
  let b := checked.source
  let counts ← (sizes b).withCoverage checked
  let loops := Std.HashSet.ofList ((groups b).2.filter Prod.snd |>.flatMap Prod.fst)
  let mut found := #[]
  for r in b.relations do
    if explained.contains r.name || !keep r.name || loops.contains r.name then continue
    for c in r.clauses do
      let shape ← formula counts c.body
      if c.witnesses.isEmpty || shape.required || shape.questions != 0 then continue
      let clause := Factor.clause (counts.domains.getD · 1) c
      found := found.push ⟨clause,(← clauseCost counts b r c).1,(← clauseCost counts b r clause).1⟩
  return found.toList

/-- Labels are unique in a checked book. -/
def rebind (b : Book) (chosen : List Rebinding) : Book :=
  let clauses := Std.HashMap.ofList (chosen.map fun x => (x.clause.label,x.clause))
  {b with relations := b.relations.map fun r =>
    {r with clauses := r.clauses.map fun c => clauses.getD c.label c}}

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
      let (cost,fixed) ← clauseCost counts b r c
      unless fixed.isEmpty do tests := tests.insert c.label fixed
      total := combine (· + ·) total cost
      check budget s!"{r.name} under {c.label}" total
  for p in b.assumptions, i in [:b.assumptions.length] do
    total := includeShape total (← formula counts p)
    check budget s!"assumption {i+1}" total
  if let some q := query then
    total := includeShape total (← quantity counts q)
    check budget "quantity query" total
  return ⟨total,tests⟩

/-- Rebind one clause at a time, each time the one that brings the whole
    request closest to its limits. So a rewrite that saves witnesses is not
    chosen if it spends more than is left of the quantifier branches. This
    search is not exhaustive. The result is none if it finds no way to fit. -/
private def choose (budget : Budget) (total : Estimate) (options : List Rebinding) :
    Option (List Rebinding) :=
  go options.length (budget.excess total) total options []
where
  go : Nat → Nat → Estimate → List Rebinding → List Rebinding → Option (List Rebinding)
  | _, 0, _, _, chosen => some chosen
  | 0, _, _, _, _ => none
  | n+1, excess, total, options, chosen => do
    let next := fun (x : Rebinding) => combine (· + ·) (combine (· - ·) total x.before) x.after
    let (best,x) ← options.foldl (init := none) fun best x =>
      let e := budget.excess (next x)
      if e < (best.map Prod.fst).getD excess then some (e,x) else best
    go n best (next x) (options.filter (·.clause.label != x.clause.label)) (x :: chosen)

/-- Fit a request into the budget. Try first to keep the grounds of all
    that it reads. So a request for an answer fits whenever the request to
    explain that answer does. -/
def factor (checked : CheckedBook) (query : Option Quantity) (demand : Demand)
    (keep : String → Bool) (budget : Budget := {}) : Evaluation (Option Book) := do
  let total := (← scan checked query none keep).cost
  for explained in [demand.reads ++ demand.explains,demand.explains] do
    if let some chosen := choose budget total (← rebindings checked explained keep) then
      return some (rebind checked.source chosen)
  return none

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

/-- The clauses that use the largest part of any one limit, largest first:
    the clause, its share in thousandths and the name of that limit. -/
def CheckedBook.largest (checked : CheckedBook) (count : Nat := 3)
    (budget : Estimate.Budget := {}) : Evaluation (List (String × Nat × String)) := do
  let b := checked.source
  let counts ← (Estimate.sizes b).withCoverage checked
  let mut found := #[]
  for r in b.relations do
    for c in r.clauses do
      let (cost,_) ← Estimate.clauseCost counts b r c
      let (name,share) := (budget.uses cost).foldl (init := ("",0)) fun best (name,n,bound) =>
        let share := n * 1000 / (bound+1)
        if share > best.2 then (name,share) else best
      found := found.push (s!"{r.name} under {c.label}",share,name)
  return (found.qsort fun x y => x.2.1 > y.2.1).toList.take count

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
