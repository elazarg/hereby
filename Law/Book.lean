import Law.Link

/-! Finite typed roles and relational clauses. Roles are local to a
    definition, clause or quantifier. A typed binding enumerates its domain,
    never the union of every value mentioned anywhere in the record. -/
namespace Law

inductive Term where
  | role (name : String)
  | value (name : String)
  deriving Repr

structure Call where
  name : String
  args : List Term
  deriving Repr

inductive Formula where
  | call (a : Call)
  | equal (x y : Term)
  | neg (q : Formula)
  | and (p q : Formula)
  | or (p q : Formula)
  | quantify (all : Bool) (role domain : String) (q : Formula)
  | count (op : Comparison) (n : Term) (role domain : String) (q : Formula)
  | sum (op : Comparison) (n : Term) (index rows amount unit : String) (q : Formula)
  deriving Repr

structure Clause where
  label : String
  witnesses : Binding
  body : Formula
  deriving Repr

structure Relation where
  name : String
  roles : Binding
  clauses : List Clause
  coverage : Option Call := none
  deriving Repr

structure Input where
  name : String
  sorts : List String
  closed : Bool
  deriving Repr

structure Book where
  domains : List (String × List String) := []
  inputs : List Input := []
  relations : List Relation := []
  evidence : List (Atom × Expr Parameter) := []

namespace Book

private abbrev Env := List (String × (String × String))

private def domain (b : Book) (sort : String) : Except String (List String) := do
  let some xs := b.domains.lookup sort | throw s!"unknown domain {sort}"
  return xs

private def extend (b : Book) (env : Env) (role sort : String) : Except String (List Env) := do
  if (env.lookup role).isSome then throw s!"role {role} already bound"
  return (← b.domain sort).map fun v => (role,sort,v) :: env

private def assign (b : Book) (env : Env) (roles : Binding) : Except String (List Env) :=
  roles.foldlM (fun xs (role,sort) => do
    return (← xs.mapM (fun e => b.extend e role sort)).flatten) [env]

private def signature (b : Book) (name : String) : Except String (List String) := do
  if let some i := b.inputs.find? (·.name == name) then return i.sorts
  if let some r := b.relations.find? (·.name == name) then return r.roles.map Prod.snd
  throw s!"undeclared relation {name}"

private def known (env : Env) : Term → Option String
  | .role x => (env.lookup x).map Prod.fst
  | .value _ => none

private def resolve (b : Book) (env : Env) (sort : String) : Term → Except String String
  | .role r => do
    let some (s,v) := env.lookup r | throw s!"unbound role {r}"
    unless s == sort do throw s!"role {r} has type {s}, expected {sort}"
    return v
  | .value v => do
    unless (← b.domain sort).contains v do throw s!"{v} outside {sort}"
    return v

private def instantiate (b : Book) (env : Env) (a : Call) : Except String Atom := do
  let sorts ← b.signature a.name
  unless sorts.length == a.args.length do throw s!"{a.name} expects {sorts.length} arguments"
  return ⟨a.name, ← (sorts.zip a.args).mapM fun (s,t) => b.resolve env s t⟩

private def amount (env : Env) (t : Term) : Except String Nat := do
  let v ← match t with
    | .value v => pure v
    | .role r => do
      let some (_,v) := env.lookup r | throw s!"unbound threshold {r}"
      pure v
  let some n := v.toNat? | throw s!"{v} is not a natural amount"
  unless toString n == v do throw s!"noncanonical amount {v}"
  return n

private def ground (b : Book) (env : Env) : Formula → Except String (Expr Atom)
  | .call a => return .var (← b.instantiate env a)
  | .equal x y => do
    let some sort := known env x <|> known env y | throw "equality needs a bound role"
    return .lit ((← b.resolve env sort x) == (← b.resolve env sort y))
  | .neg q => return .neg (← ground b env q)
  | .and p q => return .all [← ground b env p, ← ground b env q]
  | .or p q => return .any [← ground b env p, ← ground b env q]
  | .quantify all x s q => do
    let xs ← b.extend env x s
    return .fold (if all then .all else .any) (← xs.mapM fun e => ground b e q)
  | .count op n x s q => do
    let xs ← b.extend env x s
    return .count op (← amount env n) (← xs.mapM fun e => ground b e q)
  | .sum op n i rows x unit q => do
    let xs ← b.assign env [(i,rows),(x,unit)]
    let terms ← xs.mapM fun e => do
      return (← amount e (.role x),← ground b e q)
    return .total op (← amount env n) terms

private def table (b : Book) (r : Relation) : Except String Table := do
  if r.clauses.isEmpty then throw s!"no clauses for {r.name}"
  let cells ← (← b.assign [] r.roles).mapM fun env => do
    let head ← b.instantiate env ⟨r.name,r.roles.map fun (x,_) => .role x⟩
    let coverage ← r.coverage.mapM (b.instantiate env)
    let mut rules := #[]
    for c in r.clauses do
      for e in ← b.assign env c.witnesses do
        let bindings := ((e.take c.witnesses.length).reverse.map fun (k,_,v) => (k,v))
        match b.ground e c.body with
        | .error msg => throw s!"under {c.label}, {msg}"
        | .ok q => rules := rules.push ⟨⟨c.label,head,bindings⟩,q⟩
    return Definition.mk head rules.toList coverage
  return ⟨r.name,cells⟩

/-- Validate the complete input first. An omitted row only supplies a
    negative value for an explicitly closed relation. -/
def build (b : Book) : Except String Model := do
  unless (b.domains.map Prod.fst).Nodup do throw "duplicate domain"
  for (name,xs) in b.domains do
    if xs.isEmpty || !xs.Nodup then throw s!"need distinct, nonempty values for {name}"
  unless (b.inputs.map Input.name ++ b.relations.map Relation.name).Nodup do
    throw "duplicate declaration"
  unless (b.relations.flatMap fun r => r.clauses.map Clause.label).Nodup do
    throw "clause labels must be unique"
  let raw := Std.HashMap.ofList b.evidence
  unless raw.size == b.evidence.length do throw "duplicate evidence"
  for (a,_) in b.evidence do
    unless b.inputs.any (·.name == a.name) do throw s!"not an input {a.name}"
    discard <| b.instantiate [] ⟨a.name,a.args.map Term.value⟩
  let mut inputs := #[]
  for i in b.inputs do
    let roles := i.sorts.zipIdx.map fun (s,n) => (toString n,s)
    for env in ← b.assign [] roles do
      let a := Atom.mk i.name (env.reverse.map fun (_,_,v) => v)
      if let some e := raw[a]? then inputs := inputs.push (a,e)
      else if i.closed then inputs := inputs.push (a,.lit false)
  link inputs.toList (← b.relations.mapM b.table)

end Book
end Law
