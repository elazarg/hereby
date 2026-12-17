import Law.Syntax

/-! A single traversal serves instantiation, carrying context arguments,
    tracing dependencies, and checking library boundaries. -/
namespace Law

private structure Names (m : Type → Type) [Monad m] where
  sort : String → m String := pure
  visit : Call → m Call := pure
  predicate : String → String := id
  label : String → String := id

namespace Names
variable {m : Type → Type} [Monad m]

private def call (f : Names m) (a : Call) : m Call := f.visit {a with name := f.predicate a.name}

private def roles (f : Names m) (xs : Binding) : m Binding :=
  xs.mapM fun (x,t) => do return (x,← f.sort t)

mutual
private def formula (f : Names m) : Formula → m Formula
  | .call a => return .call (← f.call a)
  | .applies label a => return .applies (f.label label) (← f.call a)
  | .across all sources p reports => do
    let sources ← sources.mapM fun xs => xs.mapM f.call
    let reports ← reports.mapM fun (a,b) => do return (← f.call a, ← f.call b)
    return .across all sources (← f.formula p) reports
  | .equal x y => return .equal x y
  | .neg p => return .neg (← f.formula p)
  | .and p q => return .and (← f.formula p) (← f.formula q)
  | .or p q => return .or (← f.formula p) (← f.formula q)
  | .quantify all x t p => return .quantify all x (← f.sort t) (← f.formula p)
  | .compare op x y => return .compare op (← f.quantity x) (← f.quantity y)

private def quantity (f : Names m) : Quantity → m Quantity
  | .scalar x => return .scalar x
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
    | .kind _ | .unit _ | .point _ => return (name,s)
  let inputs ← b.inputs.mapM fun i => do
    return {i with name := f.predicate i.name, roles := ← f.roles i.roles}
  let relations ← b.relations.mapM fun r => do
    let roles ← f.roles r.roles
    let clauses ← r.clauses.mapM fun c => do
      return Clause.mk (f.label c.label) (← f.roles c.witnesses) (← f.formula c.body)
    return Relation.mk (f.predicate r.name) roles clauses (← r.coverage.mapM f.call)
  let categories := b.categories.map (Prod.map f.predicate id)
  return {b with domains,sorts,inputs,relations,categories,assumptions := ← b.assumptions.mapM f.formula}

private def collect : Names (StateM (Array String)) :=
  {visit := fun a => do modify (·.push a.name); return a}

end Names

def Formula.mapCalls (f : Call → Call) (q : Formula) : Formula :=
  Id.run (Names.formula (m := Id) {visit := f} q)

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

namespace Library

structure Mapping where
  aliasName : String
  sorts : Binding
  inputs : Binding

def Mapping.predicate (m : Mapping) (name : String) : String :=
  (m.inputs.lookup name).getD (m.aliasName ++ "." ++ name)

def Mapping.sort (m : Mapping) (name : String) : String :=
  (m.sorts.lookup name).getD (m.aliasName ++ "." ++ name)

def Mapping.label (m : Mapping) (name : String) : String := m.aliasName ++ "." ++ name

/-- The caller validates bindings and wires the transformed input
    signatures to their providers. Local roles and literal values stay put. -/
def Mapping.instantiate (m : Mapping) (b : Book) : Except String Book := do
  unless b.evidence.isEmpty && b.assumptions.isEmpty do
    throw "a library cannot supply facts or restrict the record"
  let rename : Names Id := {sort := m.sort, predicate := m.predicate, label := m.label}
  return Id.run (rename.book b)

end Library
end Law
