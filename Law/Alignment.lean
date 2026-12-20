import Law.Compose

/-! An amendment compares two readings of the same record. Equality of
    Boolean variables is a claim about the evidence. Keep the declarations
    available until that claim has been checked. -/
namespace Law.Review

/-- Roster members can change. A position retains its nominal sort, the
    carrier of a role and the meaning of both, including inferred units. -/
structure Positions where
  roles : Binding
  types : List (String × SortSpec)
  deriving DecidableEq

def positions (b : Book) (roles : Binding) : Positions :=
  let names := roles.flatMap fun (_,t) => [t,b.carrier t]
  ⟨roles,names.eraseDups.filterMap fun t =>
    (b.annotation t).map fun s => (t,s.normal)⟩

def Positions.declarations (p : Positions) :=
  p.types.map fun (t,s) => Text.sortText t s

def Positions.render (p : Positions) :=
  String.intercalate " · " (("(" ++ Text.rolesText p.roles ++ ")") :: p.declarations)

structure Port where
  input : Bool
  category : String
  columns : Positions
  deriving DecidableEq

def Port.render (p : Port) (name : String) :=
  (if p.input then "input " else "define ") ++ name ++ p.columns.render ++ " · " ++ p.category

def port (b : Book) (s : Signature) : Port :=
  ⟨s.mode.isSome,s.category,positions b s.roles⟩

/-- Role names in a ground key are witness names. The head's arguments
    have already been checked against the output declaration. -/
def witnessTypes (b : Book) (name : String) : List (String × Positions) :=
  let clauses := (b.relations.find? (·.name == name)).toList.flatMap Relation.clauses
  clauses.map fun c => (c.label,positions b c.witnesses)

private def checkPort (a b : Book) (name kind : String) : Except String Unit := do
  let find := fun (book : Book) => do
    let some s := book.signatures.find? (·.name == name) | throw s!"missing {kind} {name}"
    let p := port book s
    if kind == "output" && p.input then throw s!"missing output {name}"
    return p
  let left ← find a
  let right ← find b
  unless left == right do
    throw s!"incompatible {kind} signatures for {name} — before {left.render name} — after {right.render name}"

def checkOutput (a b : Compose.Assembly) (name : String) : Except String Unit := do
  Library.checkIdentities (a.instances ++ b.instances)
  checkPort a.book b.book name "output"

/-- A finding denotes one Boolean, including all aliases and complements.
    Explicit separation gives the second book its own dimension. -/
structure Policy where
  share : List String := []
  separate : List String := []

def Policy.afterName (p : Policy) (x : String) :=
  if p.separate.contains x then "after." ++ x else x

def Policy.apply (p : Policy) (a b : Book) : Except String Book := do
  unless (p.share ++ p.separate).Nodup do throw "conflicting or repeated finding choice"
  if p.separate.isEmpty then return b
  let used := (a.evidence ++ b.evidence).flatMap fun (_,e) => e.vars
  for x in p.separate do
    if used.contains (.finding (p.afterName x)) then
      throw s!"--separate {x} would collide with ?{p.afterName x}"
  let rename := fun k => Expr.var <| match k with
    | Parameter.finding x => Parameter.finding (p.afterName x)
    | other => other
  return {b with evidence := b.evidence.map fun (c,e) => (c,e.subst rename)}

structure Finding where
  name : String
  afterName : String
  explicit : Bool
  before : List String
  after : List String

def Finding.render (f : Finding) : String :=
  let kind := if f.name != f.afterName then "separate" else if f.explicit then "share" else "same finding"
  let l := String.intercalate ", " f.before
  let r := String.intercalate ", " f.after
  s!"{kind} ?{f.name} [{l}] → ?{f.afterName} [{r}]"

/-- The portable program uses the same convention for evidence aliases.
    A shared finding is checked as a whole, even when an amendment stops
    reading one of its aliases. Unused findings need no correspondence. -/
def aliases (b : Book) (x : String) : Except String (List (Atom × String)) := do
  let mut result := #[]
  for (a,e) in b.evidence do
    if e.vars.contains (.finding x) then
      match e with
      | .var _ => result := result.push (a,a.text)
      | .neg (.var _) => result := result.push (a,"not " ++ a.text)
      | _ => throw s!"unsupported evidence expression at {a} for ?{x}"
  if result.isEmpty then throw s!"missing evidence for ?{x}"
  return result.toList.mergeSort fun l r => decide (l.2 ≤ r.2)

/-- List reachable dimensions before reducing answers. Include the final
    applications of a recursive component as well as its public values. -/
structure Alignment where
  shared : List Parameter
  beforeOnly : List Parameter
  afterOnly : List Parameter
  findings : List Finding := []

def align (m n : Model) (left right : List Atom) : Alignment :=
  let keys := fun (book : Model) (targets : List Atom) =>
    let keep := Std.HashSet.ofList targets
    let hits := book.grounds.filter (fun g => keep.contains g.head)
    book.parameters (targets.map Wire.cell ++ hits.map Wire.ground)
  let xs := keys m left
  let ys := keys n right
  ⟨xs.filter ys.contains,xs.filter (!ys.contains ·),ys.filter (!xs.contains ·),[]⟩

private def checkWitnesses (a b : Book) (m n : Model) (name : String) : Except String Unit := do
  let right := Std.HashSet.ofList n.grounds
  let labels := (m.grounds.filter (fun g => g.head.name == name && right.contains g)).map Ground.label
  let l := witnessTypes a name
  let r := witnessTypes b name
  for label in labels.eraseDups do
    let some x := l.lookup label | throw s!"missing witnesses under {label}"
    let some y := r.lookup label | throw s!"missing witnesses under {label}"
    unless x == y do
      throw s!"incompatible witnesses under {label} — before {x.render} — after {y.render}"

/-- Type check the common coordinates, including parameters used solely
    for admission or support. Only an explicit choice can move the same
    named finding between different observations. -/
def checkEvidence (a b : Book) (m n : Model) (name : String) (p : Policy) :
    Except String Alignment := do
  let dims := align m n m.outputs n.outputs
  let mut cells := #[]
  let mut names := #[]
  for k in dims.shared do
    match k with
    | .pending c => cells := cells.push c.name
    | .provider key subject => cells := (cells.push key.name).push subject.name
    | .finding x => names := names.push x
    | _ => throw s!"unexpected shared parameter {k}"
  for x in p.share do
    unless names.contains x do throw s!"--share needs a finding in both queries, got ?{x}"
  for x in p.separate do
    unless dims.beforeOnly.contains (.finding x) && dims.afterOnly.contains (.finding (p.afterName x)) do
      throw s!"--separate needs a finding in both queries, got ?{x}"
  let mut findings := #[]
  for x in names.toList ++ p.separate do
    let l ← aliases a x
    let r ← aliases b (p.afterName x)
    let choice : Finding := ⟨x,p.afterName x,(p.share ++ p.separate).contains x,
      l.map Prod.snd,r.map Prod.snd⟩
    if !choice.explicit && choice.before != choice.after then
      throw s!"evidence changed for ?{x} — before {choice.before} — after {choice.after} — choose --share {x} or --separate {x}"
    if !p.separate.contains x then
      let other := r.map (·.1.name)
      for (c,_) in l do
        if other.contains c.name then cells := cells.push c.name
    findings := findings.push choice
  for cell in cells.toList.eraseDups do checkPort a b cell "evidence"
  checkWitnesses a b m n name
  return {dims with findings := findings.toList}

end Law.Review
