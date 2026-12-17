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
def replay (m n : Model) (a : Atom) (change : Tree) : Except String (Option Witness) := do
  let some path := change.witness | return none
  let k := Wire.cell a
  let ps := (m.parameters [k] ++ n.parameters [k]).eraseDups
  let w := fun p => (path.lookup p).getD (Options.base {} p)
  let left := m.run w k
  let right := n.run w k
  unless m.admissible.eval w && n.admissible.eval w && left != right do
    throw s!"comparison failed replay for {a}"
  return some ⟨ps.map (fun p => (p,w p)), left,right⟩

structure Change where
  before : Tree
  after : Tree
  disagreement : Tree

structure Result extends Change where
  target : Atom
  witness : Option Witness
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

structure Report where
  relation : String
  domains : Domains
  alignment : Alignment
  removed : List Atom
  added : List Atom
  results : List Result

/-- Use the two reduced conditions only on the overlap. A ground need
    not exist in both books. Absence there contributes no support. -/
private def compare (common before after : Tree) : Except String Change := do
  if common == .result false || before == after then return ⟨before,after,.result false⟩
  let keys := (common.reads ++ before.reads ++ after.reads).eraseDups
  if keys.length > 16 then throw s!"comparison needs {keys.length} parameters, enumeration limit is 16"
  let diff := Decision.separate common.eval before.eval after.eval keys (Options.base {})
  return ⟨before,after,diff⟩

private def result (m n : Model) (common : Tree) (target : Atom) : Except String Result := do
  let outcome ← compare common (← m.ask target) (← n.ask target)
  let witness ← replay m n target outcome.disagreement
  let left ← m.why target
  let right ← n.why target
  let before := Std.HashMap.ofList left
  let after := Std.HashMap.ofList right
  let mut grounds := #[]
  for g in left.map Prod.fst ++ (right.map Prod.fst).filter (!before.contains ·) do
    let c ← compare common (before.getD g (.result false)) (after.getD g (.result false))
    if c.disagreement != .result false then grounds := grounds.push (g,c)
  return ⟨outcome,target,witness,grounds.toList⟩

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
  return ⟨name,d,align m n left right,left.filter (!new.contains ·),right.filter (!old.contains ·),rows⟩

/-- An amendment compares like-typed positions. Changing the roster is
    allowed. A role keeps its carrier and a quantity keeps its unit. -/
def ofBooks (a b : Compose.Assembly) (name : String) : Except String Report := do
  Library.checkIdentities (a.instances ++ b.instances)
  let signature := fun (book : Book) => do
    let some r := book.relations.find? (·.name == name) | throw s!"missing output {name}"
    let sort := fun t => (book.annotation t).map SortSpec.normal
    return (book.category name, r.roles.map fun (x,t) =>
      (x,t,sort t,sort (book.carrier t)))
  unless (← signature a.book) == (← signature b.book) do
    throw s!"incompatible output signatures for {name}"
  review (← a.book.buildRelations [name]) (← b.book.buildRelations [name]) name

end Law.Review
