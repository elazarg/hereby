import Law

/-! Does a named collection of *derived* tables determine the answers to
    the promised questions? Both search methods share these ports and the
    same replay check. No extra assumptions or evidence belong to the test. -/
namespace Law.Observations
open Law

structure Task where
  model : Model
  summary : List Wire
  questions : List Wire
  evidence : List Atom

def Task.ports (t : Task) : List Wire := (t.summary ++ t.questions).eraseDups

def Task.parameters (t : Task) : List Parameter := t.model.parameters t.ports

/-- Use a model exporting all tuples of each requested relation, including
    false rows. The optional evidence names are only for the explanation. -/
def prepareOn (m : Model) (summary questions : List String) (grounds : Bool := false)
    (evidence : List Atom := []) : Except String Task := do
  if questions.isEmpty then throw "specify a promised relation"
  unless summary.Nodup && questions.Nodup do throw "repeated relation in the same list"
  for name in summary ++ questions do
    unless m.outputs.any (·.name == name) do throw s!"missing output relation {name}"
  if !evidence.isEmpty then
    let writes := Std.HashSet.ofList (m.circuit.map Assignment.target)
    for fact in evidence do
      unless writes.contains (.cell fact) do throw s!"missing evidence port {fact}"
  let cells := fun (names : List String) =>
    (m.outputs.filter fun a => names.contains a.name).map Wire.cell
  let origins := if grounds then
    (m.grounds.filter fun g => questions.contains g.head.name).map Wire.ground
    else []
  return ⟨m, cells summary, cells questions ++ origins, evidence⟩

def prepare (b : Book) (summary questions : List String) (grounds : Bool := false) :
    Except String Task := do
  let m ← b.buildRelations (summary ++ questions).eraseDups
  prepareOn m summary questions grounds (b.evidence.map Prod.fst)

/-- Positive rows in a fixed order encode the entire table. -/
structure Record where
  on : List Parameter
  signal : List Wire
  answers : List Wire
  facts : List Atom
  admitted : Bool

def Task.record (t : Task) (on : List Parameter) : Record :=
  let ps := t.parameters
  let env := Decision.overlay ps on.contains (Law.Options.base {})
  let state := t.model.run env
  ⟨on, t.summary.filter state.read, t.questions.filter state.read,
    t.evidence.filter (fun a => state (.cell a)),
    on.Nodup && on.all ps.contains && t.model.admissible.eval env⟩

structure Difference where
  first : Record
  second : Record
  question : Wire

/-- Rerun each assignment on the original model, without rebuilding under
    settled evidence. Ground ports include the label, head and bindings. -/
def Task.replay (t : Task) (first second : List Parameter) : Except String Difference :=
  let a := t.record first
  let b := t.record second
  if a.admitted && b.admitted && a.signal == b.signal && a.answers != b.answers then
    match t.questions.find? (fun k => a.answers.contains k != b.answers.contains k) with
    | some k => .ok ⟨a,b,k⟩
    | none => .error "expected a differing tuple or ground"
  else .error "the proposed records do not witness information loss"

/-- A pair accepted by replay rules out every decoder of the summary.
    The result is relative to the supplied model and named ports. -/
theorem Task.replay_sound (t : Task) (first second : List Parameter) (d : Difference)
    (h : t.replay first second = .ok d) :
    ¬∃ f : List Wire → List Wire, ∀ on, (t.record on).admitted →
      f (t.record on).signal = (t.record on).answers := by
  intro f
  have same := (Projection.factors_iff (fun on => (t.record on).admitted)
    (fun on => (t.record on).signal) (fun on => (t.record on).answers)).mp f first second
  simp only [Task.replay] at h
  split at h
  · rename_i witness
    simp only [Bool.and_eq_true, beq_iff_eq, bne_iff_ne] at witness
    obtain ⟨⟨⟨x,y⟩,signal⟩,different⟩ := witness
    exact different (same x y signal)
  · contradiction

def describe : Wire → String
  | .cell a => toString a
  | .ground g =>
    let bindings := g.witnesses.map fun (k,v) => s!"{k}={v}"
    s!"{g.head} under {g.label}" ++ if bindings.isEmpty then "" else s!" {bindings}"
  | .param p => toString p
  | .copy .. => "private register"

def Difference.render (d : Difference) : String :=
  let line := fun (name : String) (r : Record) =>
    s!"  {name} {r.on} → {r.answers.contains d.question}"
  let changes := fun (r other : Record) (values : String) =>
    (r.facts.filter (!other.facts.contains ·)).map fun a => s!"  {a} · {values}"
  String.intercalate "\n" <| [s!"answers differ for {describe d.question}",
    s!"  same summary {d.first.signal.map describe}",
    "  open parameters set to true (remaining open parameters false)", line "A" d.first, line "B" d.second] ++
    changes d.first d.second "A=true B=false" ++ changes d.second d.first "A=false B=true"

def load (path : String) : IO Book := do
  if path.endsWith ".parts" then return (← Compose.load path).book
  IO.ofExcept (Text.read (← IO.FS.readFile path))

structure Request where
  path : String
  summary : List String
  questions : List String
  grounds : Bool := false

def Request.load (r : Request) : IO Task := do
  IO.ofExcept (prepare (← Observations.load r.path) r.summary r.questions r.grounds)

def usage := "BOOK QUESTION ... --from REPORT ... [--grounds]   (use --from - for no reports)"

def parse (args : List String) : Except String Request := do
  let path :: rest := args | throw usage
  let questions := rest.takeWhile (· != "--from")
  let "--from" :: reports := rest.drop questions.length | throw usage
  let grounds := reports.getLast? == some "--grounds"
  let names := if grounds then reports.dropLast else reports
  let valid := fun (s : String) => !s.isEmpty && s != "-" && !s.startsWith "--"
  unless !questions.isEmpty && questions.all valid && !names.isEmpty &&
      (names == ["-"] || names.all valid) do throw usage
  return ⟨path, if names == ["-"] then [] else names, questions, grounds⟩

end Law.Observations
