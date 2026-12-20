import Law.Text
import Lean.Data.Json

/-! A passage can raise several issues. An issue can have multiple readings.
    The catalogue describes them independently of the formal book. A binding
    connects them to ordinary input values or a particular implementation. -/
namespace Law.Readings

open Lean (ToJson FromJson)

structure Passage where
  id : String
  citation : String
  jurisdiction : String
  source : String
  excerpt : String
  deriving DecidableEq, FromJson, ToJson

structure Choice where
  id : String
  title : String
  byWhom : String
  status : String
  reason : String
  reference : String
  effective : Option String := none
  grounds : List String := []
  deriving DecidableEq, FromJson, ToJson

structure Issue where
  id : String
  kind : String
  passage : Passage
  question : String
  choices : List Choice
  deriving DecidableEq, FromJson, ToJson

/-- One realizable encoding before applying the book's assumptions. -/
structure Variant where
  id : String
  settings : List (String × Bool)
  deriving DecidableEq, ToJson

structure Topic where
  issue : Issue
  cells : List String
  -- Values in cell order for each choice, before any evidence is fixed.
  encoding : List (String × List Bool)
  variants : List Variant
  deriving DecidableEq, ToJson

def Topic.names (t : Topic) := (t.variants.flatMap (·.settings.map Prod.fst)).eraseDups

private def validId (id : String) :=
  !id.isEmpty && !id.toList.any (fun c => c.isWhitespace || "#,=:/?".contains c)

private def nonempty (xs : List String) : Bool := xs.all (!·.trimAscii.isEmpty)

private def validate (q : Issue) : Except String Unit := do
  unless validId q.id && validId q.passage.id do throw "missing or invalid issue or passage ID"
  unless ["interpretation","applicability"].contains q.kind do throw s!"unknown issue kind {q.kind}"
  let s := q.passage
  unless nonempty [q.question,s.citation,s.jurisdiction,s.source,s.excerpt] do
    throw s!"incomplete passage or question for {q.id}"
  unless (q.choices.map Choice.id).Nodup && q.choices.length ≥ 2 do
    throw s!"expected at least two distinct readings for {q.id}"
  for v in q.choices do
    unless validId v.id && nonempty [v.title,v.byWhom,v.status,v.reason,v.reference] do
      throw s!"incomplete attribution or rationale for {q.id}/{v.id}"
    unless v.grounds.Nodup do throw s!"duplicate ground for {q.id}/{v.id}"

-- A finding used to select a reading must not also settle a fact.
private def selector (b : Book) (lookup : Atom → Option (Expr Parameter)) (a : Atom) :
    Except String (Expr Parameter) := do
  let some e := lookup a | throw s!"missing reading input {a}"
  match e with
  | .lit _ => pure ()
  | .var (.finding n) | .neg (.var (.finding n)) =>
    if b.evidence.any (fun (k,v) => k != a && v.vars.contains (.finding n)) then
      throw s!"reading ?{n} also controls another input"
  | _ => throw s!"expected settled evidence or one named finding at {a}"
  return e

private def setting (e : Expr Parameter) (v : Bool) : Option (List (String × Bool)) :=
  match e with
  | .lit b => if b == v then some [] else none
  | .var (.finding n) => some [(n,v)]
  | .neg (.var (.finding n)) => some [(n,!v)]
  | _ => none

/-- Recognize the same single-choice field for catalogues and controls.
    The model remains responsible for enforcing every assumption. -/
def singleChoice (b : Book) (i : Input) : Bool :=
  b.assumptions.any fun q => match q with
    | .compare .eq (.count x t (.call ⟨name,[.role y]⟩)) (.scalar (.value "1")) =>
      name == i.name && x == y && i.sorts == [t]
    | _ => false

private def byCells (b : Book) (q : Issue) (cells : List Atom)
    (code : String → List Bool) : Except String Topic := do
  let es ← cells.mapM (selector b (← b.inputLookup))
  let encoding := q.choices.map fun v => (v.id,code v.id)
  let variants := encoding.filterMap fun (id,values) => do
    let settings ← (es.zip values).mapM fun (e,v) => setting e v
    return Variant.mk id settings.flatten
  return ⟨q,cells.map Atom.text,encoding,variants⟩

private def resolve (b : Book) (q : Issue) (args : List String) : Except String Topic := do
  let ids := q.choices.map Choice.id
  match args with
  | ["as",id] =>
    let some v := q.choices.find? (·.id == id) | throw s!"unknown reading {id}"
    if v.grounds.isEmpty then throw s!"a fixed implementation needs a ground for {id}"
    return ⟨q,[],[],[⟨id,[]⟩]⟩
  | ["by",cell,yes,no] =>
    unless ids.length == 2 && yes != no && ids.contains yes && ids.contains no do
      throw s!"bind the two readings of {q.id} once each, in yes/no order"
    byCells b q [← Text.atom cell] fun id => [id == yes]
  | ["by",name] =>
    -- The catalogue must not silently add an assumption. Require the
    -- existing exactly-one constraint in the assembled source.
    let some i := b.inputs.find? (·.name == name) | throw s!"unknown reading input {name}"
    let [sort] := i.sorts | throw s!"expected a unary reading input {name}"
    let domain ← b.domain sort
    unless domain.length == ids.length && ids.all domain.contains do
      throw s!"readings of {q.id} must match the members of {sort}"
    unless singleChoice b i do throw s!"expected an explicit count = 1 assumption on {name}"
    let cells := ids.map fun id => Atom.mk name [id]
    byCells b q cells fun id => ids.map (· == id)
  | _ => throw "expected readings FILE by ATOM YES_ID NO_ID, by INPUT, or as ID"

/-- Fail early on stale references, ambiguous selectors or conflicting IDs. -/
def attach (topics : List Topic) (b : Book) (q : Issue) (args : List String) :
    Except String (List Topic) := do
  validate q
  let t ← resolve b q args
  if t.variants.isEmpty then throw s!"no possible reading of {q.id}"
  for prev in topics do
    if prev.issue.id == q.id then throw s!"duplicate issue {q.id}"
    if prev.issue.passage.id == q.passage.id && prev.issue.passage != q.passage then
      throw s!"conflicting descriptions of passage {q.passage.id}"
    if t.cells.any prev.cells.contains || t.names.any prev.names.contains then
      throw s!"overlapping selectors for {prev.issue.id} and {q.id}"
  let labels := b.relations.flatMap (·.clauses.map Clause.label)
  for v in q.choices do
    if t.cells.isEmpty && !t.variants.any (·.id == v.id) then continue
    for label in v.grounds do
      unless labels.contains label do throw s!"unknown ground {label} for {q.id}/{v.id}"
  return topics ++ [t]

end Law.Readings
