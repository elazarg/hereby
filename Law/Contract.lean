import Law.Publish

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

/-- A counterexample is data about a well-formed book. The settings
    are the free parameters of the failing tuple after focusing. -/
inductive PropertyResult where
  | verified (name : String) (tuples : Nat)
  | failed (tuple : Atom) (settings : List (Parameter × Bool))

structure Verification where
  signatures : Nat
  properties : List PropertyResult

def Verification.passed (r : Verification) : Bool :=
  r.properties.all (· matches .verified ..)

def Verification.lines (r : Verification) : List String :=
  s!"matched {r.signatures} signatures" :: r.properties.map fun
    | .verified name n => s!"verified {name} on {n} tuples in all admissible records"
    | .failed tuple settings =>
      let facts := settings.map fun (p,v) => s!"{p}={v}"
      s!"contract failed at {tuple} on [{String.intercalate ", " facts}]"

private def checkProperty (m : Model) (name : String) : Except String PropertyResult := do
  let targets := m.outputs.filter (·.name == name)
  for a in targets do
    let k := Wire.cell a
    let (ps,rows) ← m.enumerate [k] fun on state => if state k then none else some on
    if let some on := rows.findSome? id then
      return .failed a (ps.map fun p => (p,on.contains p))
  return .verified name targets.length

/-- An omitted domain leaves the choice of roster to the implementation.
    A contract can require units without committing to the exact amounts. -/
def CheckedBook.prepareContract (b : CheckedBook) (spec : Book) : Except String (Nat × List Relation) := do
  unless spec.evidence.isEmpty && spec.assumptions.isEmpty do
    throw "a contract cannot supply evidence or assumptions"
  let (ports,tests) := spec.relations.partition (·.clauses.isEmpty)
  if ports.any (·.coverage.isSome) then throw "a contract signature cannot have a coverage guard"
  let required := {spec with relations := ports}.signatures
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
  return (exports.length,tests)

/-- Generate the same obligations for every evaluation strategy. Keep
    property bodies local to this contract and use only the book's domain. -/
def CheckedBook.requestContract (b : CheckedBook) (spec : Book) :
    Except String (Nat × List String × Book.Request) := do
  let (count,tests) ← b.prepareContract spec
  let combined := {b.source with relations := b.source.relations ++ tests}
  let names := tests.map Relation.name
  return (count,names,← combined.requestRelations names)

def CheckedBook.verify (b : CheckedBook) (spec : Book) : Except String Verification := do
  let (count,names,r) ← b.requestContract spec
  let m ← (← r.reference).expand
  return ⟨count,← names.mapM (checkProperty m)⟩

end Law
