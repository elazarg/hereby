import Law.Syntax

/-! Types are checked once on binders, before constructing any product
    of their finite domains. A role sort refines an identity for use at
    a particular port. Numerical expressions carry units, not domains. -/
namespace Law

namespace UnitExpr

def one : UnitExpr := ⟨[],[]⟩

def base (axis : String) : UnitExpr := ⟨[axis],[]⟩

def normalize (u : UnitExpr) : UnitExpr := Id.run do
  let mut top := []
  let mut bottom := u.denominator
  for name in u.numerator do
    if bottom.contains name then bottom := bottom.erase name
    else top := name :: top
  return ⟨top.mergeSort,bottom.mergeSort⟩

def times (x y : UnitExpr) : UnitExpr :=
  normalize ⟨x.numerator ++ y.numerator,x.denominator ++ y.denominator⟩

/-- An inferred axis can itself be called "1" or contain a slash. -/
private def axis (name : String) : String :=
  if name.toNat?.isSome || name.startsWith "\\" ||
      name.toList.any (fun c => c.isWhitespace || "/#\"(),:=<>+*".contains c) then
    "\"" ++ name.replace "\"" "\"\"" ++ "\""
  else name

def render (u : UnitExpr) : String :=
  let top := if u.numerator.isEmpty then "1" else String.intercalate " * " (u.numerator.map axis)
  u.denominator.foldl (fun s d => s ++ " / " ++ axis d) top
end UnitExpr

def SortSpec.normal : SortSpec → SortSpec
  | .unit u => .unit u.normalize
  | s => s

/-- A bare literal can take its unit from addition or comparison. A
    factor is a pure number. An instant is a position on a named axis. -/
inductive Measure where
  | literal
  | linear (unit : UnitExpr)
  | point (axis : String)
  deriving DecidableEq, Repr

namespace Measure

def render : Measure → String
  | .literal => "number"
  | .linear u => u.render
  | .point axis => "point on " ++ axis

def scalar := linear UnitExpr.one

def comparable (x y : Measure) := x == .literal || y == .literal || x == y

def add (subtract : Bool) (x y : Measure) : Except String Measure := do
  match x,y with
  | .point a,.point b =>
    if subtract && a == b then return .linear (.base a)
  | .point a,t =>
    if t == .literal || t == .linear (.base a) then return x
  | t,.point a =>
    if !subtract && (t == .literal || t == .linear (.base a)) then return y
  | _,_ =>
    if x.comparable y then return if x == .literal then y else x
  let op := if subtract then "-" else "+"
  throw s!"incompatible units in {x.render} {op} {y.render}"

def multiply (x y : Measure) : Except String Measure := do
  match x,y with
  | .point _,_ | _,.point _ => throw s!"cannot multiply {x.render} by {y.render}"
  | .literal,.literal => return .literal
  | .literal,t | t,.literal => return t
  | .linear a,.linear b => return .linear (a.times b)

end Measure

structure Signature where
  name : String
  roles : Binding
  category : String
  /-- A defined relation has no input policy. -/
  mode : Option InputMode
  deriving Repr, DecidableEq

structure CheckedBook where
  private mk ::
  source : Book
  interface : List Signature

namespace Book

def carrier (b : Book) (sort : String) : String :=
  match b.sorts.lookup sort with
  | some (.role base) => base
  | _ => sort

def domain (b : Book) (sort : String) : Except String (List String) := do
  let some xs := b.domains.lookup (b.carrier sort) | throw s!"unknown domain {sort}"
  return xs

def signature (b : Book) (name : String) : Except String (List String) := do
  if let some i := b.inputs.find? (·.name == name) then return i.sorts
  if let some r := b.relations.find? (·.name == name) then return r.roles.map Prod.snd
  throw s!"undeclared relation {name}"

def category (b : Book) (name : String) : String :=
  (b.categories.lookup name).getD "Proposition"

def signatures (b : Book) : List Signature :=
  let ins := b.inputs.map fun i => Signature.mk i.name i.roles (b.category i.name) (some i.mode)
  ins ++ b.relations.map fun r => ⟨r.name,r.roles,b.category r.name,none⟩

private def number (v : String) : Except String Unit := do
  let some n := v.toNat? | throw s!"{v} is not a natural amount"
  unless toString n == v do throw s!"noncanonical amount {v}"

def measureOf (b : Book) (sort : String) : Except String Measure := do
  let values ← b.domain sort
  match b.sorts.lookup sort with
  | some (.kind k) => throw s!"{sort} has kind {k}, expected a quantity"
  | some (.role _) => throw s!"{sort} is a role, expected a quantity"
  | _ => pure ()
  for v in values do number v
  match b.sorts.lookup sort with
  | some (.unit u) => return .linear u.normalize
  | some (.point axis) => return .point axis
  | _ => return .linear (.base sort)

/-- The default unit of a numeric domain is its own name. -/
def annotation (b : Book) (name : String) : Option SortSpec :=
  b.sorts.lookup name <|> do
    let .linear u ← (b.measureOf name).toOption | none
    return .unit u

/-- Preserve explicit declarations in their source order, then fill in
    every unit that a client can use without an explicit declaration. -/
def annotations (b : Book) : List (String × SortSpec) :=
  b.sorts ++ b.domains.filterMap fun (name,_) => do
    guard (b.sorts.lookup name).isNone
    return (name,← b.annotation name)

/-- Calls use the signature as written. Values, comparisons and units
    use the client's domains. With no imports these are the same book. -/
private structure Typing where
  ports : Book
  client : Book
  resolve : String → String

namespace Typing

private def domain (b : Typing) (t : String) := b.client.domain (b.resolve t)
private def carrier (b : Typing) (t : String) := b.client.carrier (b.resolve t)
private def measureOf (b : Typing) (t : String) := b.client.measureOf (b.resolve t)

private def scope (b : Typing) (env vars : Binding) : Except String Binding := do
  let mut next := env
  for (x,t) in vars do
    if (next.lookup x).isSome then throw s!"role {x} already bound"
    discard <| b.domain t
    next := (x,t) :: next
  return next

private def sortOf (env : Binding) (x : String) : Except String String := do
  let some t := env.lookup x | throw s!"unbound role {x}"
  return t

private def argument (b : Typing) (env : Binding) (sort : String) : Term → Except String Unit
  | .value v => do
    unless (← b.domain sort).contains v do throw s!"{v} outside {sort}"
  | .role x => do
    let actual ← sortOf env x
    unless actual == sort do throw s!"role {x} has type {actual}, expected {sort}"

private def checkCall (b : Typing) (env : Binding) (a : Call) : Except String Unit := do
  let ss ← b.ports.signature a.name
  unless ss.length == a.args.length do throw s!"{a.name} expects {ss.length} arguments"
  for ((s,t),i) in (ss.zip a.args).zipIdx do
    (b.argument env s t).mapError fun e => s!"{a.name} argument {i+1} — {e}"

mutual
private def checkFormula (b : Typing) (env : Binding) : Formula → Except String Unit
  | .call a => b.checkCall env a
  | .applies label a => do
    b.checkCall env a
    let some r := b.ports.relations.find? (·.name == a.name)
      | throw s!"expected a defined relation for {a.name}"
    unless r.clauses.any (·.label == label) do throw s!"no clause {label} for {a.name}"
  | .across _ sources q pairs => do
    if sources == some [] then throw "across needs at least one input"
    for a in sources.getD [] do
      b.checkCall env a
      unless b.ports.inputs.any (·.name == a.name) do throw s!"across expects an input, found {a.name}"
    for (x,y) in pairs do
      b.checkCall env x
      b.checkCall env y
    checkFormula b env q
  | .equal (.role x) (.role y) => do
    let t ← sortOf env x
    let u ← sortOf env y
    unless b.carrier t == b.carrier u do
      if let (.ok a,.ok z) := (b.measureOf t,b.measureOf u) then
        if a == z then return
      throw s!"role {y} has type {u}, expected {t}"
  | .equal (.role x) v | .equal v (.role x) => do b.argument env (← sortOf env x) v
  | .equal _ _ => throw "equality needs a bound role"
  | .neg p => checkFormula b env p
  | .and p q | .or p q => do
    checkFormula b env p
    checkFormula b env q
  | .quantify _ x t q => do checkFormula b (← b.scope env [(x,t)]) q
  | .compare _ x y => do
    let l ← inferQuantity b env x
    let r ← inferQuantity b env y
    unless l.comparable r do throw s!"cannot compare {l.render} with {r.render}"

private def inferQuantity (b : Typing) (env : Binding) : Quantity → Except String Measure
  | .scalar (.role r) => do b.measureOf (← sortOf env r)
  | .scalar (.value v) => do number v; return .literal
  | .measured _ t => b.measureOf t
  | .size t => do discard <| b.domain t; return .scalar
  | .count x t p => do
    checkFormula b (← b.scope env [(x,t)]) p
    return .scalar
  | .sumOver indices x t p => do
    checkFormula b (← b.scope env (indices ++ [(x,t)])) p
    let m ← b.measureOf t
    if let .point _ := m then throw s!"cannot sum positions on {t}"
    return m
  | .add p q => do Measure.add false (← inferQuantity b env p) (← inferQuantity b env q)
  | .sub p q => do Measure.add true (← inferQuantity b env p) (← inferQuantity b env q)
  | .mul p q => do Measure.multiply (← inferQuantity b env p) (← inferQuantity b env q)
end

end Typing

def inferQuantity (b : Book) (env : Binding) : Quantity → Except String Measure :=
  Typing.inferQuantity ⟨b,b,id⟩ env

/-- Check calls before a binding can erase a difference between argument
    types. Equality still asks whether the two values can be compared.
    Only elaborating the assembled book produces a CheckedBook. -/
def checkRules (ports client : Book) (resolve : String → String) : Except String Unit := do
  let b : Typing := ⟨ports,client,resolve⟩
  for r in ports.relations do
    let head ← b.scope [] r.roles
    if let some a := r.coverage then b.checkCall head a
    for c in r.clauses do
      let check := do b.checkFormula (← b.scope head c.witnesses) c.body
      check.mapError fun e => s!"{r.name} under {c.label} — {e}"

/-- Inspect an interface even when the required facts have yet to arrive. -/
def elaborate (b : Book) : Except String CheckedBook := do
  unless (b.domains.map Prod.fst).Nodup do throw "duplicate domain"
  for (name,xs) in b.domains do
    if xs.isEmpty || !xs.Nodup then throw s!"need distinct, nonempty values for {name}"
  unless (b.sorts.map Prod.fst).Nodup do throw "duplicate sort annotation"
  for (name,spec) in b.sorts do
    match spec with
    | .role root =>
      if (b.domains.lookup name).isSome then throw s!"role {name} already has a domain"
      unless (b.domains.lookup root).isSome do throw s!"role {name} needs a base domain {root}"
    | .kind _ => discard <| b.domain name
    | _ => discard <| b.measureOf name
  let names := b.inputs.map Input.name ++ b.relations.map Relation.name
  if names.contains "" then throw "empty relation name"
  unless names.Nodup do throw "duplicate declaration"
  unless (b.categories.map Prod.fst).Nodup do throw "duplicate predicate category"
  for (name,_) in b.categories do
    unless names.contains name do throw s!"unknown predicate category target {name}"
  unless (b.relations.flatMap fun r => r.clauses.map Clause.label).Nodup do
    throw "clause labels must be unique"
  for i in b.inputs do
    i.checkRoles
    for t in i.sorts do discard <| b.domain t
  b.checkRules b id
  let record : Typing := ⟨{b with relations := []},b,id⟩
  for (a,_) in b.evidence do
    unless b.inputs.any (·.name == a.name) do throw s!"not an input {a.name}"
    record.checkCall [] ⟨a.name,a.args.map Term.value⟩
  for p in b.assumptions do
    (record.checkFormula [] p).mapError fun e => s!"assumptions — {e}"
  return ⟨b,b.signatures⟩
end Book

def CheckedBook.measure (book : CheckedBook) (q : Quantity) : Except String Measure :=
  book.source.inferQuantity [] q

end Law
