import Law.Alignment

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

def domainsChecked (m n : Model) : Evaluation Domains := do
  let ps := (m.domainParameters ++ n.domainParameters).eraseDups
  let common ← m.commonDomainChecked n
  let only := fun (l r : Model) => decideOnChecked ps {}
    (fun w => l.admissible.eval w && !r.admissible.eval w) (stage := .comparison)
  return ⟨← m.possibleChecked, ← n.possibleChecked, common, ← only m n, ← only n m⟩

def domains (m n : Model) := Evaluation.text (domainsChecked m n)

structure Witness where
  settings : List (Parameter × Bool)
  before : Bool
  after : Bool

/-- Complete a path with default settings for omitted dimensions. Replay on
    the two original programs, including their admissibility predicates. -/
private def replayPort (m n : Model) (k : Wire) (change : Tree) : Evaluation (Option Witness) := do
  let some path := change.witness | return none
  let ps := (m.parameters [k] ++ n.parameters [k]).eraseDups
  let w := fun p => (path.lookup p).getD (Options.base {} p)
  let left := m.run w k
  let right := n.run w k
  unless m.admissible.eval w && n.admissible.eval w && left != right do
    throw (Failure.rejected .replay s!"comparison failed replay for {repr k}")
  return some ⟨ps.map (fun p => (p,w p)), left,right⟩

def replay (m n : Model) (a : Atom) (change : Tree) :=
  Evaluation.text (replayPort m n (.cell a) change)

structure Change where
  before : Tree
  after : Tree
  disagreement : Tree
  witness : Option Witness

structure Result extends Change where
  target : Atom
  grounds : List (Ground × Change)

/-- Only the admitting side has outcomes. The other side rejects this
    setting, even if its circuit would happen to compute an answer. -/
structure ScopeWitness where
  settings : List (Parameter × Bool)
  outcomes : List (Atom × Bool)

private def recordDiff (admit reject : Model) (ps : List Parameter)
    (change : Tree) : Evaluation (Option (List (Parameter × Bool))) := do
  let some path := change.witness | return none
  let w := fun p => (path.lookup p).getD (Options.base {} p)
  unless admit.admissible.eval w && !reject.admissible.eval w do
    throw (Failure.rejected .replay "domain comparison failed replay")
  return some (ps.map (fun p => (p,w p)))

private def scopeWitness (admit reject : Model) (targets : List Atom) (ps : List Parameter)
    (change : Tree) : Evaluation (Option ScopeWitness) := do
  let some settings ← recordDiff admit reject ps change | return none
  let answers := admit.run fun p => (settings.lookup p).getD (Options.base {} p)
  return some ⟨settings, targets.map fun a => (a,answers (.cell a))⟩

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
private def compare (m n : Model) (port : Wire) (common before after : Tree) : Evaluation Change := do
  if common == .result false || before == after then return ⟨before,after,.result false,none⟩
  let keys := (common.reads ++ before.reads ++ after.reads).eraseDups
  Decision.checkSize keys.length .comparison
  let diff := Decision.separate common.eval before.eval after.eval keys (Options.base {})
  return ⟨before,after,diff,← replayPort m n port diff⟩

private def result (m n : Model) (common : Tree) (target : Atom) : Evaluation Result := do
  let outcome ← compare m n (.cell target) common (← m.askChecked target) (← n.askChecked target)
  let left ← m.whyChecked target
  let right ← n.whyChecked target
  let before := Std.HashMap.ofList left
  let after := Std.HashMap.ofList right
  let mut grounds := #[]
  for g in left.map Prod.fst ++ (right.map Prod.fst).filter (!before.contains ·) do
    let c ← compare m n (.ground g) common (before.getD g (.result false)) (after.getD g (.result false))
    if c.disagreement != .result false then grounds := grounds.push (g,c)
  return ⟨outcome,target,grounds.toList⟩

private def rosterDiff (left right : List Atom) :=
  let old := Std.HashSet.ofList left
  let new := Std.HashSet.ofList right
  (left.filter (!new.contains ·),right.filter (!old.contains ·),left.filter new.contains)

private def evaluate (m n : Model) (name : String) (binding : Alignment) : Evaluation Report := do
  let targets := fun (book : Model) => book.outputs.filter (·.name == name)
  let left := targets m
  let right := targets n
  if left.isEmpty || right.isEmpty then throw (Failure.invalid .comparison s!"expected {name} as an output of both books")
  let d ← domainsChecked m n
  let (removed,added,shared) := rosterDiff left right
  let rows ← shared.mapM fun a => (result m n d.common a).mapError (Failure.under a.text)
  let ps := binding.shared ++ binding.beforeOnly ++ binding.afterOnly
  return ⟨name,d,binding,removed,added,rows,
    ← scopeWitness m n left ps d.lost, ← scopeWitness n m right ps d.gained⟩

/-- A low-level comparison of models that already use the same coordinates.
    Use `prepare` or `ofBooks` for distinct source books. -/
def review (m n : Model) (name : String) : Except String Report :=
  let targets := fun (book : Model) => book.outputs.filter (·.name == name)
  Evaluation.text (evaluate m n name (align m n (targets m) (targets n)))

/-- Preserve the checked correspondence for text, JSON and replay. -/
structure Pair where
  private mk ::
  name : String
  left : Model
  right : Model
  afterBook : Book
  binding : Alignment

/-- The two presentations of a single-tuple comparison use the same
    disagreement, domain and replayed witness. -/
def Pair.distinguish (pair : Pair) (a : Atom) : Except String (Tree × Domains × Option Witness) := do
  let change ← pair.left.distinguish pair.right a
  return (change,← domains pair.left pair.right,← replay pair.left pair.right a change)

def Pair.reportChecked (pair : Pair) : Evaluation Report :=
  evaluate pair.left pair.right pair.name pair.binding

def Pair.report (pair : Pair) := Evaluation.text pair.reportChecked

private def prepareUsing (a b : Compose.Assembly) (name : String) (policy : Policy)
    (load : Book → Evaluation Model) : Evaluation Pair := do
  Evaluation.validate .comparison (checkOutput a b name)
  let after ← Evaluation.validate .comparison (policy.apply a.book b.book)
  let m ← (load a.book).mapError (Failure.under "before")
  let n ← (load after).mapError (Failure.under "after")
  let binding ← Evaluation.validate .comparison (checkEvidence a.book after m n name policy)
  return ⟨name,m,n,after,binding⟩

def prepareChecked (a b : Compose.Assembly) (name : String) (policy : Policy := {})
    (target : Option Atom := none) : Evaluation Pair :=
  prepareUsing a b name policy fun book => do
    if let some t := target then
      unless t.name == name do throw (Failure.invalid .comparison s!"expected {name}, got {t}")
      book.buildForChecked [t]
    else book.buildRelationsChecked [name]

/-- Ordered carriers of the output roles. The nullary product has one tuple. -/
structure Roster where
  columns : List (List String)

private def roster (b : Book) (name : String) : Except String Roster := do
  let some r := b.relations.find? (·.name == name) | throw s!"missing output {name}"
  return ⟨← r.roles.mapM (fun (_,t) => b.domain t)⟩

def Roster.tuples (r : Roster) (name : String) : List Atom :=
  let rows := r.columns.foldr (fun col rest => col.flatMap fun v => rest.map (v :: ·)) [[]]
  rows.map (Atom.mk name)

/-- A distinct request. No field can be mistaken for outcome or support agreement. -/
structure DomainReport where
  relation : String
  domains : Domains
  alignment : Alignment
  beforeRoster : Roster
  afterRoster : Roster
  removed : List Atom
  added : List Atom
  commonTuples : List Atom
  lostWitness : Option (List (Parameter × Bool))
  gainedWitness : Option (List (Parameter × Bool))

/-- Validate both books, retaining only admission as a computation root.
    Extract the roster from the declarations even when no output is linked. -/
def admissionChecked (a b : Compose.Assembly) (name : String) (policy : Policy := {}) :
    Evaluation (Pair × DomainReport) := do
  let pair ← prepareUsing a b name policy (·.buildForChecked [])
  let l ← Evaluation.validate .comparison (roster a.book name)
  let r ← Evaluation.validate .comparison (roster pair.afterBook name)
  let (removed,added,shared) := rosterDiff (l.tuples name) (r.tuples name)
  let d ← domainsChecked pair.left pair.right
  let binding := pair.binding
  let ps := binding.shared ++ binding.beforeOnly ++ binding.afterOnly
  return (pair,⟨name,d,binding,l,r,removed,added,shared,
    ← recordDiff pair.left pair.right ps d.lost, ← recordDiff pair.right pair.left ps d.gained⟩)

def prepare (a b : Compose.Assembly) (name : String) (policy : Policy := {})
    (target : Option Atom := none) :=
  Evaluation.text (prepareChecked a b name policy target)

def forTarget (a b : Compose.Assembly) (target : Atom) : Except String (Model × Model) := do
  let pair ← prepare a b target.name {} (some target)
  return (pair.left,pair.right)

def models (a b : Compose.Assembly) (name : String) : Except String (Model × Model) := do
  let pair ← prepare a b name
  return (pair.left,pair.right)

def ofBooks (a b : Compose.Assembly) (name : String) (policy : Policy := {}) : Except String Report := do
  (← prepare a b name policy).report

end Law.Review
