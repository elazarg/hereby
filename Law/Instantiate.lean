import Law.Syntax

/-! A single traversal serves instantiation, carrying context arguments,
    tracing dependencies, and checking library boundaries. -/
namespace Law

private structure Names (m : Type → Type) [Monad m] where
  sort : String → m String := pure
  visit : Call → m Call := pure
  term : Term → m Unit := fun _ => pure ()
  predicate : String → String := id
  label : String → String → String := fun _ => id
  axis : String → String := id

namespace Names
variable {m : Type → Type} [Monad m]

private def call (f : Names m) (a : Call) : m Call := do
  a.args.forM f.term
  f.visit {a with name := f.predicate a.name}

private def roles (f : Names m) (xs : Binding) : m Binding :=
  xs.mapM fun (x,t) => do return (x,← f.sort t)

mutual
private def formula (f : Names m) : Formula → m Formula
  | .call a => return .call (← f.call a)
  | .applies label a => return .applies (f.label a.name label) (← f.call a)
  | .across all sources p reports => do
    let sources ← sources.mapM fun xs => xs.mapM f.call
    let reports ← reports.mapM fun (a,b) => do return (← f.call a, ← f.call b)
    return .across all sources (← f.formula p) reports
  | .equal x y => do
    f.term x
    f.term y
    return .equal x y
  | .neg p => return .neg (← f.formula p)
  | .and p q => return .and (← f.formula p) (← f.formula q)
  | .or p q => return .or (← f.formula p) (← f.formula q)
  | .quantify all x t p => return .quantify all x (← f.sort t) (← f.formula p)
  | .compare op x y => return .compare op (← f.quantity x) (← f.quantity y)

private def quantity (f : Names m) : Quantity → m Quantity
  | .scalar x => do
    f.term x
    return .scalar x
  | .measured n t => return .measured n (← f.sort t)
  | .size t => return .size (← f.sort t)
  | .count x t p => return .count x (← f.sort t) (← f.formula p)
  | .sumOver indices x t p => return .sumOver (← f.roles indices) x (← f.sort t) (← f.formula p)
  | .add x y => return .add (← f.quantity x) (← f.quantity y)
  | .sub x y => return .sub (← f.quantity x) (← f.quantity y)
  | .mul x y => return .mul (← f.quantity x) (← f.quantity y)
end

private def book (f : Names m) (b : Book) : m Book := do
  let domains ← b.domains.mapM fun (t,vs) => do return (← f.sort t,vs)
  let sorts ← b.sorts.mapM fun (t,s) => do
    let name ← f.sort t
    match s with
    | .role carrier => return (name,SortSpec.role (← f.sort carrier))
    | .kind _ => return (name,s)
    | .point x => return (name,SortSpec.point (f.axis x))
    | .unit u => return (name,SortSpec.unit ⟨u.numerator.map f.axis,u.denominator.map f.axis⟩)
  let inputs ← b.inputs.mapM fun i => do
    return {i with name := f.predicate i.name, roles := ← f.roles i.roles}
  let relations ← b.relations.mapM fun r => do
    let roles ← f.roles r.roles
    let clauses ← r.clauses.mapM fun c => do
      return Clause.mk (f.label r.name c.label) (← f.roles c.witnesses) (← f.formula c.body)
    return Relation.mk (f.predicate r.name) roles clauses (← r.coverage.mapM f.call)
  let categories := b.categories.map (Prod.map f.predicate id)
  return {b with domains,sorts,inputs,relations,categories,assumptions := ← b.assumptions.mapM f.formula}

private def collect : Names (StateM (Array String)) :=
  {visit := fun a => do modify (·.push a.name); return a}

end Names

def Formula.mapCallsM [Monad m] (f : Call → m Call) (q : Formula)
    (checkTerm : Term → m Unit := fun _ => pure ()) : m Formula :=
  Names.formula {visit := f, term := checkTerm} q

def Formula.mapCalls (f : Call → Call) (q : Formula) : Formula :=
  Id.run (q.mapCallsM (m := Id) f)

/-- Check even calls that occur only in a comparison, a modal selector
    or a report. Those are just as much part of a client's interface. -/
def Formula.checkCalls (check : Call → Except String Unit) (q : Formula) : Except String Unit :=
  discard <| q.mapCallsM fun a => do check a; return a

def Formula.references (p : Formula) : List String :=
  ((Names.collect.formula p).run #[]).2.toList

def Quantity.references (q : Quantity) : List String :=
  ((Names.collect.quantity q).run #[]).2.toList

def Relation.references (r : Relation) :=
  (r.coverage.toList.map Call.name ++ r.clauses.flatMap (·.body.references)).eraseDups

/-- Distinct sorts in source order within each section. The carrier of
    a role is a sort. A kind, a unit axis and a predicate category are not. -/
def Book.sortNames (b : Book) : List String :=
  let collect : Names (StateM (Array String)) :=
    {sort := fun t => do modify (·.push t); return t}
  ((collect.book b).run #[]).2.toList.eraseDups

/-- Names collected across the fragments of a manifest before resolving any
    references. A declared dotted name is local too. An otherwise unbound
    dotted reference already names another book or a library instance. -/
structure Book.Declarations where
  predicates : List String
  sorts : List String
  implicitUnits : List String

/-- Keep local references together, including those in guards and evidence.
    The head determines the namespace of an application, since a clause
    label can contain arbitrary dots. Roles and literal values stay put. -/
def Book.qualify (b : Book) (scope : String) (decls : Book.Declarations) : Book :=
  let name := fun x => scope ++ "." ++ x
  let external := fun (declared : List String) (x : String) =>
    x.contains '.' && !declared.contains (name x)
  let pred := fun x => if external decls.predicates x then x else name x
  let rename : Names Id := {
    sort := fun x => if external decls.sorts x then x else name x
    predicate := pred
    label := fun head l => if external decls.predicates head then l else name l
    axis := fun x => if decls.implicitUnits.contains (name x) then name x else x }
  let atom := fun (a : Atom) => {a with name := pred a.name}
  let parameter : Parameter → Parameter
    | .finding x => .finding (name x)
    | .fixed a v => .fixed (atom a) v
    | .pending a => .pending (atom a)
    | .provider k a => .provider (atom k) (atom a)
    | .provision l => .provision (name l)
  let evidence := b.evidence.map fun (a,e) => (atom a,e.subst fun p => .var (parameter p))
  {Id.run (rename.book b) with evidence}

namespace Library

/-- Pairs are formal field → local field, in the provider's declared
    order. They apply to one formal input before predicate renaming.
    Two inputs may use the same provider in different directions. -/
abbrev FieldMaps := List (String × Binding)

private structure Alignment where
  formal : List String
  fields : Binding

private def alignments (inputs : List Input) (maps : FieldMaps) :
    Except String (List (String × Alignment)) := do
  unless (maps.map Prod.fst).Nodup do throw "repeated field map"
  maps.mapM fun (name,fields) => do
    let some input := inputs.find? (·.name == name)
      | throw s!"fields require a formal input, got {name}"
    let formal := input.roles.map Prod.fst
    if formal.isEmpty || formal.contains "" then
      throw s!"fields require a fully named input, got {name}"
    unless (fields.map Prod.fst).mergeSort == formal.mergeSort do
      throw s!"map each field of {name} exactly once, expected {String.intercalate ", " formal}"
    let actual := fields.map Prod.snd
    unless actual.Nodup && !actual.contains "" do
      throw s!"expected distinct provider fields for {name}"
    return (name,⟨formal,fields⟩)

private def Alignment.arrange (p : Alignment) (name : String) (xs : List α) :
    Except String (List α) := do
  unless xs.length == p.formal.length do throw s!"wrong number of arguments for {name}"
  let byField := p.formal.zip xs
  p.fields.mapM fun (field,_) => do
    let some x := byField.lookup field | throw s!"unknown field {name}.{field}"
    return x

private def align (plans : List (String × Alignment)) (b : Book) : Except String Book := do
  if plans.isEmpty then return b
  let inputs ← b.inputs.mapM fun i => do
    let some p := plans.lookup i.name | return i
    unless i.roles.map Prod.fst == p.formal do
      throw s!"contract fields disagree with input {i.name}"
    let sorts ← p.arrange i.name i.sorts
    return {i with roles := (p.fields.map Prod.snd).zip sorts}
  let visit : Call → Except String Call := fun a => do
    let some p := plans.lookup a.name | return a
    return {a with args := ← p.arrange a.name a.args}
  Names.book {visit} {b with inputs}

structure Mapping where
  aliasName : String
  sorts : Binding
  inputs : Binding
  fields : FieldMaps := []

def Mapping.predicate (m : Mapping) (name : String) : String :=
  (m.inputs.lookup name).getD (m.aliasName ++ "." ++ name)

def Mapping.sort (m : Mapping) (name : String) : String :=
  (m.sorts.lookup name).getD (m.aliasName ++ "." ++ name)

def Mapping.label (m : Mapping) (name : String) : String := m.aliasName ++ "." ++ name

/-- A contract can call a port without redeclaring its signature. In that
    case use the rule template's declarations to arrange those arguments.
    Local variables, literal values and the output order stay put. -/
def Mapping.instantiate (m : Mapping) (b : Book) (declarations : List Input := b.inputs) :
    Except String Book := do
  unless b.evidence.isEmpty && b.assumptions.isEmpty do
    throw "a library cannot supply facts or restrict the record"
  let rename : Names Id := {sort := m.sort, predicate := m.predicate, label := fun _ => m.label}
  let aligned ← align (← alignments declarations m.fields) b
  return Id.run (rename.book aligned)

end Library
end Law
