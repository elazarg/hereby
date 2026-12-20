import Law.Publish
import Law.Instantiate

/-! A contract uses the book reader. Inputs and bare heads describe the
    interface. Clauses are independent tests over the exposed model.
    Nothing in a contract may narrow the records on which it is checked. -/
namespace Law

def CheckedBook.contract (b : CheckedBook) : Book :=
  {b.source with
    evidence := [], assumptions := [],
    sorts := b.source.annotations,
    categories := b.interface.map fun p => (p.name,p.category),
    relations := b.source.relations.map fun r => {r with clauses := [],coverage := none}}

/-- An absent optional contract is fine. Each supplied contract must
    require something, even when a manifest attaches several contracts. -/
def Book.checkContract (spec : Book) : Except String Unit := do
  unless spec.evidence.isEmpty && spec.assumptions.isEmpty do
    throw "a contract cannot supply evidence or assumptions"
  if spec.domains.isEmpty && spec.sorts.isEmpty && spec.categories.isEmpty &&
      spec.inputs.isEmpty && spec.relations.isEmpty then
    throw "empty contract, expected a declaration or property"

def Text.readContract (text : String) (lex : Text.Lexicon := {}) : Except String Book := do
  let spec ← Text.read text lex
  spec.checkContract
  return spec

/-- Count the promised tuples from the typed head before grounding. -/
structure Property where
  name : String
  roles : Binding
  tuples : Nat

structure PreparedContract where
  private mk ::
  combined : Book
  signatures : Nat
  declarations : List String
  observed : List String
  properties : List Property

private def describe (api : Book) : Except String (List String) := do
  let sorts := api.sorts.map fun (k,s) => (k,s.normal)
  let lines ← Text.sourceLines {api with sorts}
  return (lines.map Prod.snd).filter (!·.isEmpty)

/-- Keep explicit requirements separate from the actual types in this
    run. A client can pin both, including an otherwise unspecified roster. -/
private def observedInterface (b : CheckedBook) (spec : Book) (ports : List String) : Book :=
  let exported := b.contract
  let used : Book := {
    inputs := exported.inputs.filter (ports.contains ·.name)
    relations := exported.relations.filter (ports.contains ·.name)
    categories := exported.categories.filter (ports.contains ·.1) }
  let names := spec.sortNames ++ used.sortNames
  let relevant := names ++ names.map b.source.carrier
  {used with
    domains := exported.domains.filter (relevant.contains ·.1)
    sorts := exported.sorts.filter (relevant.contains ·.1) }

/-- An omitted domain leaves the choice of roster to the implementation.
    A contract can require units without committing to the exact amounts. -/
def CheckedBook.prepareContract (b : CheckedBook) (spec : Book) : Except String PreparedContract := do
  spec.checkContract
  let (ports,tests) := spec.relations.partition (·.clauses.isEmpty)
  if ports.any (·.coverage.isSome) then throw "a contract signature cannot have a coverage guard"
  let interface := {spec with relations := ports}
  let required := interface.signatures
  let exports := required.map Signature.name
  unless exports.Nodup && (spec.domains.map Prod.fst).Nodup &&
      (spec.sorts.map Prod.fst).Nodup && (spec.categories.map Prod.fst).Nodup do
    throw "duplicate declaration in contract"
  for (name,_) in spec.categories do
    unless exports.contains name do throw s!"declare a signature for {name} in the contract"
  for (name,vs) in spec.domains do
    unless b.source.domains.lookup name == some vs do throw s!"domain mismatch for {name}"
  for (name,expected) in spec.sorts do
    unless (b.source.annotation name).map SortSpec.normal == some expected.normal do
      throw s!"expected {Text.sortText name expected}"
  for expected in required do
    let name := expected.name
    let some port := b.interface.find? (·.name == name) | throw s!"missing relation {name}"
    unless expected.mode == port.mode do throw s!"input or output mode mismatch for {name}"
    unless expected.roles == port.roles do
      throw s!"signature mismatch for {name}, expected ({Text.rolesText expected.roles})"
    if let some k := spec.categories.lookup name then
      unless k == port.category do throw s!"expected {k} for {name}, got {port.category}"
  let properties ← tests.mapM fun r => do
    let counts ← r.roles.mapM fun (_,s) => do return (← b.source.domain s).length
    return Property.mk r.name r.roles counts.prod
  let combined := {b.source with relations := b.source.relations ++ tests}
  let observed := observedInterface b spec (exports ++ tests.flatMap Relation.references)
  return ⟨combined,exports.length,← describe interface,← describe observed,properties⟩

def PreparedContract.requestChecked (c : PreparedContract) :=
  c.combined.requestRelationsChecked (c.properties.map Property.name)

def PreparedContract.request (c : PreparedContract) := Evaluation.text c.requestChecked

/-- A counterexample is data about a well-formed book. The settings
    are the free parameters of the failing tuple after focusing. -/
inductive PropertyResult where
  | verified (name : String) (tuples : Nat)
  | failed (tuple : Atom) (settings : List (Parameter × Bool))

structure PropertyCheck extends Property where
  checked : Nat
  failure : Option (Atom × List (Parameter × Bool))

structure Verification where
  signatures : Nat
  declarations : List String
  checks : List PropertyCheck

def Verification.properties (r : Verification) : List PropertyResult :=
  r.checks.map fun c => match c.failure with
    | none => .verified c.name c.tuples
    | some (a,on) => .failed a on

def Verification.passed (r : Verification) : Bool :=
  (!r.declarations.isEmpty || !r.checks.isEmpty) && r.checks.all fun c =>
    c.failure.isNone && c.checked == c.tuples && c.tuples > 0

def Verification.failures (r : Verification) := r.checks.filterMap PropertyCheck.failure

/-- Count precisely the tuples on which the search found no counterexample. -/
def Verification.refutations (r : Verification) : Nat :=
  (r.checks.map PropertyCheck.checked).sum - r.failures.length

def Verification.interfaceLines (r : Verification) : List String :=
  let count := match r.declarations.length with
    | 0 => ""
    | 1 => " · 1 declaration"
    | n => s!" · {n} declarations"
  s!"matched {r.signatures} signatures{count}" :: r.declarations

def Verification.lines (r : Verification) : List String :=
  r.interfaceLines ++ r.checks.map fun c => match c.failure with
    | none => s!"verified {c.name} on {c.tuples} tuples in all admissible records"
    | some (tuple,settings) =>
      let facts := settings.map fun (p,v) => s!"{p}={v}"
      s!"contract failed at {tuple} on [{String.intercalate ", " facts}] · tuple {c.checked} of {c.tuples}"

/-- Never publish a partial or invalid witness as a failed property.
    The linked model supplies both the parameter roster and the verdict. -/
private def replay (model : Model) (a : Atom) (settings : List (Parameter × Bool)) : Bool :=
  let ps := model.parameters [.cell a]
  let w := Decision.overlay ps (fun p => (settings.lookup p).getD false) (Options.base {})
  settings.map Prod.fst == ps && model.admissible.eval w && !model.run w (.cell a)

/-- Distinct members of a finite product exhaust it when their count
    equals its cardinality. Check without building a second product. -/
private def Property.checkTargets (p : Property) (b : Book) (targets : List Atom) :
    Except String Unit := do
  unless targets.length == p.tuples do
    throw s!"{p.name} expected {p.tuples} property tuples, got {targets.length}"
  let domains ← p.roles.mapM fun (_,sort) => do
    return (sort, Std.HashSet.ofList (← b.domain sort))
  let mut seen : Std.HashSet Atom := ∅
  for a in targets do
    if seen.contains a then throw s!"duplicate property tuple {a}"
    seen := seen.insert a
    unless a.args.length == domains.length do throw s!"wrong arity for property tuple {a}"
    for value in a.args, (sort,allowed) in domains do
      unless allowed.contains value do throw s!"property tuple {a} has {value} outside {sort}"

/-- Every backend tests the same tuples, stopping at the first failure
    of each property. A missing tuple is an evaluation error. -/
def PreparedContract.checkChecked [Monad m] (c : PreparedContract) (model : Model)
    (refute : Atom → m (Option (List (Parameter × Bool)))) : m (Evaluation Verification) := do
  let total := (c.properties.map Property.tuples).sum
  unless model.outputs.length == total do
    return .error (Failure.rejected .contract s!"expected {total} property tuples, got {model.outputs.length}")
  let mut results := #[]
  for p in c.properties do
    let targets := model.outputs.filter (·.name == p.name)
    if let .error e := p.checkTargets c.combined targets then return .error (Failure.rejected .contract e)
    let mut failure := none
    let mut checked := 0
    for a in targets do
      checked := checked + 1
      if let some on ← refute a then
        unless replay model a on do
          return .error (Failure.under a.text (Failure.rejected .replay "failed witness replay"))
        failure := some (a,on)
        break
    results := results.push (PropertyCheck.mk p checked failure)
  return .ok ⟨c.signatures,c.declarations,results.toList⟩

def PreparedContract.check [Monad m] (c : PreparedContract) (model : Model)
    (refute : Atom → m (Option (List (Parameter × Bool)))) : m (Except String Verification) :=
  Evaluation.text <$> c.checkChecked model refute

private def enumerateFailure (m : Model) (a : Atom) : Evaluation (Option (List (Parameter × Bool))) := do
  let k := Wire.cell a
  let (ps,rows) ← (m.enumerateChecked [k] fun on state =>
    if state k then none else some on).mapError (Failure.under a.text)
  let some on := rows.findSome? id | return none
  return some (ps.map fun p => (p,on.contains p))

def PreparedContract.verifyChecked (c : PreparedContract) : Evaluation Verification := do
  let m ← (← c.requestChecked).evaluate
  (← c.checkChecked m (enumerateFailure m))

def PreparedContract.verify (c : PreparedContract) := Evaluation.text c.verifyChecked

def CheckedBook.verify (b : CheckedBook) (spec : Book) : Except String Verification := do
  (← b.prepareContract spec).verify

end Law
