import Law.Link
import Law.Decision

/-! Finite typed roles and relational clauses. Roles are local to a
    definition, clause or quantifier. A typed binding enumerates its domain,
    never the union of every value mentioned anywhere in the record. -/
namespace Law

inductive Term where
  | role (name : String)
  | value (name : String)
  deriving Repr, DecidableEq

structure Call where
  name : String
  args : List Term
  deriving Repr, DecidableEq

mutual
inductive Formula where
  | call (a : Call)
  | applies (label : String) (head : Call)
  /-- A list selects specific input findings. With no list, range over
      complete records. In either case the reports must keep their values. -/
  | across (all : Bool) (sources : Option (List Call)) (body : Formula) (reports : List Call := [])
  | equal (x y : Term)
  | neg (q : Formula)
  | and (p q : Formula)
  | or (p q : Formula)
  | quantify (all : Bool) (role domain : String) (q : Formula)
  | compare (op : Comparison) (left right : Quantity)
  deriving Repr, DecidableEq

inductive Quantity where
  | scalar (t : Term)
  | size (domain : String)
  | count (role domain : String) (q : Formula)
  | sum (index rows amount unit : String) (q : Formula)
  | mul (p q : Quantity)
  | add (p q : Quantity)
  deriving Repr, DecidableEq
end

def Quantity.scale (k : Nat) (q : Quantity) : Quantity := .mul (.scalar (.value (toString k))) q

structure Clause where
  label : String
  witnesses : Binding
  body : Formula
  deriving Repr, DecidableEq

structure Relation where
  name : String
  roles : Binding
  clauses : List Clause
  coverage : Option Call := none
  deriving Repr, DecidableEq

inductive InputMode where
  | required | closed | openRows
  deriving Repr, DecidableEq

structure Input where
  declare ::
  name : String
  roles : Binding
  mode : InputMode
  deriving Repr, DecidableEq

def Input.ofRoles (name : String) (roles : Binding) (closed : Bool) : Input :=
  .declare name roles (if closed then .closed else .required)

def Input.closed (i : Input) := i.mode == .closed

/-- A bare sort leaves its column anonymous. -/
def Input.mk (name : String) (sorts : List String) (closed : Bool) : Input :=
  .ofRoles name (sorts.map fun s => ("",s)) closed

def Input.sorts (i : Input) := i.roles.map Prod.snd

def Input.checkRoles (i : Input) : Except String Unit := do
  unless ((i.roles.map Prod.fst).filter (!·.isEmpty)).Nodup do
    throw s!"duplicate role in input {i.name}"

structure Book where
  domains : List (String × List String) := []
  inputs : List Input := []
  relations : List Relation := []
  evidence : List (Atom × Expr Parameter) := []
  assumptions : List Formula := []

namespace Book

private abbrev Env := List (String × (String × String))

private def domain (b : Book) (sort : String) : Except String (List String) := do
  let some xs := b.domains.lookup sort | throw s!"unknown domain {sort}"
  return xs

/-- Extending a domain is explicit since it changes the meaning of
    quantifiers, counts, signatures and required input tables. -/
def extendDomain (b : Book) (name : String) (extra : List String) : Except String Book := do
  let xs ← b.domain name
  if extra.isEmpty || !(xs ++ extra).Nodup then throw s!"need new, distinct values for {name}"
  return {b with domains := b.domains.map fun (k,vs) => (k,if k == name then vs ++ extra else vs)}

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

/-- A constant and a list of signed contributions. Quantities use
    mathematical integers internally, so comparisons never round. -/
private abbrev Form := Int × List (Int × Expr Atom)

/-- In one record the product of two indicator functions is their
    conjunction. No independence or intermediate result domain is needed. -/
private def multiply (x y : Form) : Form :=
  let (a,left) := x
  let (b,right) := y
  let pairs := left.flatMap fun (u,p) => right.map fun (v,q) => (u*v,Expr.all [p,q])
  (a*b, (left.map fun (u,p) => (u*b,p)) ++ (right.map fun (v,q) => (a*v,q)) ++ pairs)

private abbrev Grounding := StateT (Array Question) (Except String)

private def ask (q : Question) : Grounding (Expr Atom) := do
  let n ← modifyGet fun qs => (qs.size, qs.push q)
  return .var (Question.key n)

mutual
private def ground (b : Book) (env : Env) : Formula → Grounding (Expr Atom)
  | .call a => return .var (← b.instantiate env a)
  | .applies label head => do
    ask (.applies label (← b.instantiate env head))
  | .across all sources body reports => do
    let calls := fun (xs : List Call) => xs.mapM (b.instantiate env)
    let cells ← sources.mapM (m := Except String) calls
    ask (.across all cells (← ground b env body) (← calls reports))
  | .equal x y => do
    let some sort := known env x <|> known env y | throw "equality needs a bound role"
    return .lit ((← b.resolve env sort x) == (← b.resolve env sort y))
  | .neg q => return .neg (← ground b env q)
  | .and p q => return .all [← ground b env p, ← ground b env q]
  | .or p q => return .any [← ground b env p, ← ground b env q]
  | .quantify all x s q => do
    let xs ← b.extend env x s
    return .fold (if all then .all else .any) (← xs.mapM fun e => ground b e q)
  | .compare op lhs rhs => do
    let (a,left) ← expand b env 1 lhs
    let (z,right) ← expand b env (-1) rhs
    if left.isEmpty && right.isEmpty then return .lit (op.test a (-z))
    return .linear op (-(a+z)) (left ++ right)

private def expand (b : Book) (env : Env) (scale : Int) : Quantity → Grounding Form
  | .scalar t => return (scale * (← amount env t),[])
  | .size s => return (scale * (← b.domain s).length,[])
  | .mul x y => do
    let lhs ← expand b env scale x
    if lhs.2.isEmpty then return ← expand b env lhs.1 y
    return multiply lhs (← expand b env 1 y)
  | .add x y => do
    let (a,left) ← expand b env scale x
    let (z,right) ← expand b env scale y
    return (a+z,left ++ right)
  | .count x s q => do
    let xs ← b.extend env x s
    return (0,← xs.mapM fun e => do return (scale,← ground b e q))
  | .sum i rows x unit q => do
    let xs ← b.assign env [(i,rows),(x,unit)]
    return (0,← xs.mapM fun e => do
      return (scale * (← amount e (.role x)),← ground b e q))
end

private def table (b : Book) (r : Relation) : Grounding Table := do
  if r.clauses.isEmpty then throw s!"no clauses for {r.name}"
  let cells ← (← b.assign [] r.roles).mapM fun env => do
    let head ← b.instantiate env ⟨r.name,r.roles.map fun (x,_) => .role x⟩
    let coverage ← r.coverage.mapM (fun a => do return ← b.instantiate env a)
    let mut rules := #[]
    for c in r.clauses do
      for e in ← b.assign env c.witnesses do
        let bindings := ((e.take c.witnesses.length).reverse.map fun (k,_,v) => (k,v))
        let q ← try b.ground e c.body catch msg => throw s!"under {c.label}, {msg}"
        rules := rules.push ⟨⟨c.label,head,bindings⟩,q⟩
    return Definition.mk head rules.toList coverage
  return ⟨r.name,cells⟩

/-- Conditions on input rows constrain the possible records. Restrict
    their vocabulary before grounding. Switching a clause cannot remove
    a world from consideration. -/
private def constraint (b : Book) (inputs : List (Atom × Expr Parameter)) :
    Except String (Expr Parameter) := do
  if b.assumptions.isEmpty then return .lit true
  let facts := Std.HashMap.ofList inputs
  let record := {b with relations := []}
  let (qs,questions) ← (b.assumptions.mapM (record.ground [])).run #[]
  unless questions.isEmpty do throw "assumptions cannot ask about alternatives or clause applications"
  let q := Expr.all qs
  for a in q.vars do
    unless facts.contains a do throw s!"missing {a}"
  let allowed := q.subst (fun a => facts.getD a (.lit false))
  let ps := allowed.vars.eraseDups
  for p in ps do
    unless p.isFinding do throw "assumptions can depend only on findings"
  let d ← decideOn ps {} (fun w => allowed.eval w)
  if d == .result false then throw "no admissible world"
  return if d == .result true then .lit true else allowed

private def rows (b : Book) (i : Input) : Except String (List Atom) := do
  let roles := i.sorts.zipIdx.map fun (s,n) => (toString n,s)
  return (← b.assign [] roles).map fun env => Atom.mk i.name (env.reverse.map fun (_,_,v) => v)

/-- Projection and evaluation use the same completed record. -/
def record (b : Book) : Except String (List (Atom × Expr Parameter)) := do
  let raw := Std.HashMap.ofList b.evidence
  unless raw.size == b.evidence.length do throw "duplicate evidence"
  for (a,_) in b.evidence do
    unless b.inputs.any (·.name == a.name) do throw s!"not an input {a.name}"
    discard <| b.instantiate [] ⟨a.name,a.args.map Term.value⟩
  let mut inputs := b.evidence.toArray
  for i in b.inputs do
    i.checkRoles
    for a in ← b.rows i do
      if raw.contains a then continue
      match i.mode with
      | .required => continue
      | .closed => inputs := inputs.push (a,.lit false)
      | .openRows => inputs := inputs.push (a,.var (.pending a))
  return inputs.toList

/-- Validate the complete input first. An omitted row only supplies a
    negative value for an explicitly closed relation. -/
private def buildWith (b : Book) (query : Grounding α) : Except String (Model × α) := do
  unless (b.domains.map Prod.fst).Nodup do throw "duplicate domain"
  for (name,xs) in b.domains do
    if xs.isEmpty || !xs.Nodup then throw s!"need distinct, nonempty values for {name}"
  if b.inputs.any (·.name.isEmpty) || b.relations.any (·.name.isEmpty) then
    throw "empty relation name"
  unless (b.inputs.map Input.name ++ b.relations.map Relation.name).Nodup do
    throw "duplicate declaration"
  unless (b.relations.flatMap fun r => r.clauses.map Clause.label).Nodup do
    throw "clause labels must be unique"
  let inputs ← b.record
  let (tables,questions) ← (b.relations.mapM b.table).run #[]
  let admissible ← (b.constraint inputs).mapError fun msg => s!"assumptions — {msg}"
  let (result,questions) ← query.run questions
  return (← link inputs tables questions admissible,result)

def build (b : Book) : Except String Model := do
  return (← b.buildWith (pure ())).1

/-- Calculate the range on admissible records. A result needs no domain of
    candidate numbers. Only the rows counted or summed need finite types. -/
def value (b : Book) (q : Quantity) (o : Options := {}) :
    Except String (List (Int × Decision Parameter)) := do
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw "value returns a condition per amount, use across inside the quantity"
  let (m,offset,terms) ← b.buildWith (b.expand [] 1 q)
  m.checkOptions o
  let cells := Std.HashSet.ofList (terms.flatMap fun (_,p) => p.vars)
  let ports := cells.toList.map Wire.cell
  let writes := Std.HashSet.ofList (m.circuit.map Assignment.target)
  for a in cells do
    unless writes.contains (.cell a) do throw s!"missing {a} in quantity"
  let query := m.focus ports o
  let ps := query.parameters
  if ps.length > 16 then throw s!"query needs {ps.length} Boolean parameters, enumeration limit is 16"
  let rows := (Decision.settings ps).filterMap fun on => do
    let w := Decision.overlay ps on.contains o.base
    guard (m.admissible.eval w)
    let state := query.run w
    let n := terms.foldl (fun total (k,p) =>
      if p.eval (fun a => state (.cell a)) then total + k else total) offset
    return (w,n)
  let values := (Std.HashSet.ofList (rows.map Prod.snd)).toList.mergeSort
  return values.map fun n =>
    (n,Decision.fit ps (rows.map fun (w,v) => (w,v == n)))

end Book
end Law
