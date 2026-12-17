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
      complete records. Each pair aligns a current and an alternative report. -/
  | across (all : Bool) (sources : Option (List Call)) (body : Formula) (reports : List (Call × Call) := [])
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
  /-- Each satisfying tuple of indices and amount contributes its amount
      once. There may be no indices, for example when summing one column. -/
  | sumOver (indices : Binding) (amount unit : String) (q : Formula)
  | mul (p q : Quantity)
  | sub (p q : Quantity)
  | measured (value : Nat) (sort : String)
  | add (p q : Quantity)
  deriving Repr, DecidableEq
end

def Quantity.scale (k : Nat) (q : Quantity) : Quantity := .mul (.scalar (.value (toString k))) q

def Quantity.sum (index rows amount unit : String) : Formula → Quantity :=
  .sumOver [(index,rows)] amount unit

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

/-- A unit is a product divided by a product. Names are exact, with
    no implicit exchange rates, calendar policy or conversions. -/
structure UnitExpr where
  numerator : List String
  denominator : List String := []
  deriving Repr, DecidableEq

inductive SortSpec where
  | kind (category : String)
  | role (carrier : String)
  | unit (units : UnitExpr)
  | point (axis : String)
  deriving Repr, DecidableEq

structure Book where
  domains : List (String × List String) := []
  inputs : List Input := []
  relations : List Relation := []
  evidence : List (Atom × Expr Parameter) := []
  assumptions : List Formula := []
  sorts : List (String × SortSpec) := []
  categories : List (String × String) := []

end Law
