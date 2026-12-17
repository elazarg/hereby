import Law.Book
import Lean.Data.Json

/-! Forget selected columns of the input record by relational projection.
    A summary suffices for an answer iff the answer is constant among
    records with the same summary. -/
namespace Law.Projection

theorem factors_iff {W S A : Type} [Inhabited A] (allowed : W → Prop)
    (see : W → S) (answer : W → A) :
    (∃ f : S → A, ∀ w, allowed w → f (see w) = answer w) ↔
    ∀ w v, allowed w → allowed v → see w = see v → answer w = answer v := by
  classical
  constructor
  · rintro ⟨f,h⟩ w v hw hv e
    rw [← h w hw, ← h v hv, e]
  · intro h
    let fits := fun s w => allowed w ∧ see w = s
    refine ⟨fun s => if t : ∃ w, fits s w then answer t.choose else default, ?_⟩
    intro w hw
    have t : ∃ v, fits (see w) v := ⟨w,hw,rfl⟩
    simp only [dite_eq_left t]
    exact h _ _ t.choose_spec.1 hw t.choose_spec.2

structure Example where
  settings : List String
  rows : List String
  holds : Bool
  deriving Lean.ToJson

structure Difference where
  question : String
  summary : List String
  first : Example
  second : Example
  deriving Lean.ToJson

structure Report where
  records : Nat
  summaries : Nat
  difference : Option Difference
  deriving Lean.ToJson

private def columns (b : Book) (remove : List String) :
    Except String (List (String × Nat)) := do
  if remove.isEmpty then throw "specify at least one input.role"
  let cols ← remove.mapM fun ref => do
    let candidates := b.inputs.flatMap fun i => i.roles.zipIdx.filterMap fun ((name,_),j) =>
      let path := i.name ++ "."
      if ref == path ++ toString (j+1) || (!name.isEmpty && ref == path ++ name)
      then some (i.name,j) else none
    match candidates with
    | [c] => pure c
    | [] => throw s!"unknown input role {ref}"
    | _ => throw s!"ambiguous input role {ref}"
  unless cols.Nodup do throw "repeated column"
  return cols

private def project (cols : List (String × Nat)) (a : Atom) : Atom :=
  {a with args := a.args.zipIdx.filterMap fun (x,j) =>
    if cols.contains (a.name,j) then none else some x}

/-- Compare entire answer relations. Keep all other input rows and all
    provider choices fixed. A positive projected row has at least one
    positive preimage. Sorting by a common list of keys makes source order
    and duplicate witnesses unobservable. -/
def check (b : Book) (result : String) (remove : List String) : Except String Report := do
  let cols ← columns b remove
  let m ← b.build
  let outputs := m.outputs.filter (·.name == result)
  if outputs.isEmpty then throw s!"unknown output relation {result}"
  let evidence ← b.record
  let query := m.focus (outputs.map Wire.cell)
  let parameters := (query.parameters ++
    evidence.flatMap (·.2.vars)).eraseDups.filter fun p => !(p matches .provision _)
  if parameters.length > 16 then throw s!"projection needs {parameters.length} parameters, limit is 16"
  let affected := (cols.map Prod.fst).eraseDups
  let selected := fun (a : Atom) => affected.contains a.name
  let keys := (evidence.reverse.map fun (a,_) => project cols a).eraseDups
  let providers := parameters.filter (· matches .provider ..)
  let mut seen : Std.HashMap (List Atom × List Parameter) (List Parameter × List Atom) := ∅
  let mut records := 0
  let mut difference := none
  for bits in Decision.settings parameters do
    let w := fun p => Options.base {} p || bits.contains p
    unless m.admissible.eval w do continue
    records := records + 1
    let rows := evidence.filterMap fun (a,q) => if q.eval w then some (project cols a) else none
    let live := Std.HashSet.ofList rows
    let signal := (keys.filter live.contains,providers.filter w)
    if difference.isSome && seen.contains signal then continue
    let run := query.run w
    let yes := outputs.filter fun a => run (.cell a)
    if let some (old,answer) := seen[signal]? then
      if let some a := outputs.find? (fun x => answer.contains x != yes.contains x) then
        let witness := fun (on : List Parameter) holds =>
          let env := fun p => Options.base {} p || on.contains p
          let settings := parameters.map fun p => s!"{p}={env p}"
          let facts := evidence.reverse.filterMap fun (k,q) =>
            if selected k && q.eval env then some (toString k) else none
          Example.mk settings facts holds
        difference := some (Difference.mk (toString a) ((signal.1.filter selected).map toString)
          (witness old (answer.contains a)) (witness bits (yes.contains a)))
    else
      seen := seen.insert signal (bits,yes)
  return ⟨records,seen.size,difference⟩

def Report.render (r : Report) : String :=
  let count := s!"{r.records} " ++ (if r.records == 1 then "record" else "records") ++
    s!", {r.summaries} " ++ (if r.summaries == 1 then "summary" else "summaries")
  match r.difference with
  | none => count ++ if r.records == r.summaries then ", no records merged" else ", answers preserved"
  | some d =>
    let line := fun (e : Example) => s!"  {e.settings}  {e.rows}  →  {e.holds}"
    String.intercalate "\n" [count ++ ", answers differ for " ++ d.question,
      s!"  same projection {d.summary}",line d.first,line d.second]

end Law.Projection
