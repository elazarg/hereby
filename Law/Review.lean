import Law.Compose

/-! Audit an amendment across two finite books. Ground application identity
    includes the label, head and named witnesses. The shared domain is kept
    distinct from records gained or lost and from changes to the roster. -/
namespace Law.Review

abbrev Tree := Decision Parameter

structure Domains where
  before : Tree
  after : Tree
  common : Tree
  lost : Tree
  gained : Tree

def domains (m n : Model) : Except String Domains := do
  let ps := (m.domainParameters ++ n.domainParameters).eraseDups
  let common ← m.commonDomain n
  let only := fun (l r : Model) => decideOn ps {} fun w =>
    l.admissible.eval w && !r.admissible.eval w
  return ⟨← m.possible, ← n.possible, common, ← only m n, ← only n m⟩

structure Witness where
  settings : List (Parameter × Bool)
  before : Bool
  after : Bool

/-- Complete a path with default settings for omitted dimensions. Replay on
    the two original programs, including their admissibility predicates. -/
private def replayPort (m n : Model) (k : Wire) (change : Tree) : Except String (Option Witness) := do
  let some path := change.witness | return none
  let ps := (m.parameters [k] ++ n.parameters [k]).eraseDups
  let w := fun p => (path.lookup p).getD (Options.base {} p)
  let left := m.run w k
  let right := n.run w k
  unless m.admissible.eval w && n.admissible.eval w && left != right do
    throw s!"comparison failed replay for {repr k}"
  return some ⟨ps.map (fun p => (p,w p)), left,right⟩

def replay (m n : Model) (a : Atom) (change : Tree) :=
  replayPort m n (.cell a) change

structure Change where
  before : Tree
  after : Tree
  disagreement : Tree
  witness : Option Witness

structure Result extends Change where
  target : Atom
  grounds : List (Ground × Change)

/-- List the reachable record dimensions before reducing the answers.
    Equal identities align across books. One-sided dimensions vary freely
    in the other book. -/
structure Alignment where
  shared : List Parameter
  beforeOnly : List Parameter
  afterOnly : List Parameter

def align (m n : Model) (left right : List Atom) : Alignment :=
  let xs := m.parameters (left.map Wire.cell)
  let ys := n.parameters (right.map Wire.cell)
  ⟨xs.filter ys.contains, xs.filter (!ys.contains ·), ys.filter (!xs.contains ·)⟩

/-- Only the admitting side has outcomes. The other side rejects this
    setting, even if its circuit would happen to compute an answer. -/
structure ScopeWitness where
  settings : List (Parameter × Bool)
  outcomes : List (Atom × Bool)

private def scopeWitness (admit reject : Model) (targets : List Atom) (ps : List Parameter)
    (change : Tree) : Except String (Option ScopeWitness) := do
  let some path := change.witness | return none
  let w := fun p => (path.lookup p).getD (Options.base {} p)
  unless admit.admissible.eval w && !reject.admissible.eval w do
    throw "domain comparison failed replay"
  let answers := admit.run w
  return some ⟨ps.map (fun p => (p,w p)), targets.map fun a => (a,answers (.cell a))⟩

structure Report where
  relation : String
  domains : Domains
  alignment : Alignment
  removed : List Atom
  added : List Atom
  results : List Result
  lostWitness : Option ScopeWitness
  gainedWitness : Option ScopeWitness

/-- Use the two reduced conditions only on the overlap. A ground need
    not exist in both books. Absence there contributes no support. -/
private def compare (m n : Model) (port : Wire) (common before after : Tree) : Except String Change := do
  if common == .result false || before == after then return ⟨before,after,.result false,none⟩
  let keys := (common.reads ++ before.reads ++ after.reads).eraseDups
  if keys.length > Decision.maxParameters then throw s!"comparison needs {keys.length} parameters, enumeration limit is {Decision.maxParameters}"
  let diff := Decision.separate common.eval before.eval after.eval keys (Options.base {})
  return ⟨before,after,diff,← replayPort m n port diff⟩

private def result (m n : Model) (common : Tree) (target : Atom) : Except String Result := do
  let outcome ← compare m n (.cell target) common (← m.ask target) (← n.ask target)
  let left ← m.why target
  let right ← n.why target
  let before := Std.HashMap.ofList left
  let after := Std.HashMap.ofList right
  let mut grounds := #[]
  for g in left.map Prod.fst ++ (right.map Prod.fst).filter (!before.contains ·) do
    let c ← compare m n (.ground g) common (before.getD g (.result false)) (after.getD g (.result false))
    if c.disagreement != .result false then grounds := grounds.push (g,c)
  return ⟨outcome,target,grounds.toList⟩

def review (m n : Model) (name : String) : Except String Report := do
  let targets := fun (book : Model) => book.outputs.filter (·.name == name)
  let left := targets m
  let right := targets n
  if left.isEmpty || right.isEmpty then throw s!"expected {name} as an output of both books"
  let d ← domains m n
  let old := Std.HashSet.ofList left
  let new := Std.HashSet.ofList right
  let shared := left.filter new.contains
  let rows ← shared.mapM fun a => (result m n d.common a).mapError (fun e => s!"{a} — {e}")
  let binding := align m n left right
  let ps := binding.shared ++ binding.beforeOnly ++ binding.afterOnly
  return ⟨name,d,binding,left.filter (!new.contains ·),right.filter (!old.contains ·),rows,
    ← scopeWitness m n left ps d.lost, ← scopeWitness n m right ps d.gained⟩

/-- An amendment compares like-typed positions. Changing the roster is
    allowed. A role keeps its carrier and a quantity keeps its unit. -/
private def checkAlignment (a b : Compose.Assembly) (name : String) : Except String Unit := do
  Library.checkIdentities (a.instances ++ b.instances)
  let signature := fun (book : Book) => do
    let some r := book.relations.find? (·.name == name) | throw s!"missing output {name}"
    let sort := fun t => (book.annotation t).map SortSpec.normal
    return (book.category name, r.roles.map fun (x,t) =>
      (x,t,sort t,sort (book.carrier t)))
  unless (← signature a.book) == (← signature b.book) do
    throw s!"incompatible output signatures for {name}"

/-- A single-tuple comparison has the same interface requirements as a
    review. Keep the focused programs and the one-tuple roster check. -/
def forTarget (a b : Compose.Assembly) (target : Atom) : Except String (Model × Model) := do
  checkAlignment a b target.name
  return (← a.book.buildFor [target], ← b.book.buildFor [target])

def models (a b : Compose.Assembly) (name : String) : Except String (Model × Model) := do
  checkAlignment a b name
  return (← a.book.buildRelations [name], ← b.book.buildRelations [name])

def ofBooks (a b : Compose.Assembly) (name : String) : Except String Report := do
  let (m,n) ← models a b name
  review m n name

end Law.Review
