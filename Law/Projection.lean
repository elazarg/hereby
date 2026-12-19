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

/-- A common rule for every subject in every admissible record exists
    exactly when no two equally described cases differ in outcome.
    Subjects may coincide. This tests hidden facts as well as identity. -/
theorem common_rule_iff {W P S : Type} (allowed : W → Prop)
    (profile : W → P → S) (answer : W → P → Bool) :
    (∃ f : S → Bool, ∀ w, allowed w → ∀ p, f (profile w p) = answer w p) ↔
    ¬∃ w p v q, allowed w ∧ allowed v ∧ profile w p = profile v q ∧
      answer w p = true ∧ answer v q = false := by
  let see := fun r : W × P => profile r.1 r.2
  let result := fun r : W × P => answer r.1 r.2
  constructor
  · rintro ⟨f,h⟩ ⟨w,p,v,q,hw,hv,same,l,r⟩
    rw [← h w hw p,same,h v hv q,r] at l
    contradiction
  · intro no
    have constant : ∀ a b : W × P, allowed a.1 → allowed b.1 → see a = see b →
        result a = result b := by
      intro a b ha hb same
      cases l : result a <;> cases r : result b <;> try rfl
      · exact False.elim (no ⟨b.1,b.2,a.1,a.2,hb,ha,same.symm,r,l⟩)
      · exact False.elim (no ⟨a.1,a.2,b.1,b.2,ha,hb,same,l,r⟩)
    obtain ⟨f,h⟩ := (factors_iff (fun a : W × P => allowed a.1) see result).mpr constant
    exact ⟨f, fun w hw p => h (w,p) hw⟩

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
  let m ← b.buildRelations [result]
  let outputs := m.outputs.filter (·.name == result)
  if outputs.isEmpty then throw s!"unknown output relation {result}"
  let allRows ← b.record
  let affected := (cols.map Prod.fst).eraseDups
  let selected := fun (a : Atom) => affected.contains a.name
  -- An untouched cell exposing a finding directly also reveals that bit
  -- in the summary. If nothing else needs it, each assignment duplicates
  -- every record and every summary equally. Keep dependencies of the
  -- outputs, assumptions, projected tables and compound observations.
  let visible := fun (row : Atom × Expr Parameter) => match row.2 with
    | .var p => !selected row.1 && p.isFinding
    | _ => false
  let observed := (allRows.filter fun row => !visible row).map Prod.fst
  let needed := Std.HashSet.ofList (m.parameters ((outputs ++ observed).map Wire.cell))
  let (independent,evidence) := allRows.partition fun row =>
    visible row && !row.2.vars.any needed.contains
  let free := (independent.flatMap fun row => row.2.vars).eraseDups
  let ports := (outputs ++ evidence.map Prod.fst).map Wire.cell
  let (parameters,records) ← m.enumerate ports fun on state =>
    let rows := evidence.filterMap fun (a,_) =>
      if state (.cell a) then some (project cols a) else none
    (on,rows,outputs.filter fun a => state (.cell a))
  let keys := (evidence.reverse.map fun (a,_) => project cols a).eraseDups
  let providers := parameters.filter (· matches .provider ..)
  let mut seen : Std.HashMap (List Atom × List Parameter) (List Parameter × List Atom) := ∅
  let mut difference := none
  for (bits,rows,yes) in records do
    let live := Std.HashSet.ofList rows
    let signal := (keys.filter live.contains,providers.filter bits.contains)
    if let some (old,answer) := seen[signal]? then
      if difference.isSome then continue
      if let some a := outputs.find? (fun x => answer.contains x != yes.contains x) then
        let witness := fun (on : List Parameter) holds =>
          let env := Decision.overlay parameters on.contains (Options.base {})
          -- Complete both witnesses with the same default assignment.
          let settings := (parameters ++ free).map fun p => s!"{p}={env p}"
          let facts := evidence.reverse.filterMap fun (k,q) =>
            if selected k && q.eval env then some (toString k) else none
          Example.mk settings facts holds
        difference := some (Difference.mk (toString a) ((signal.1.filter selected).map toString)
          (witness old (answer.contains a)) (witness bits (yes.contains a)))
    else
      seen := seen.insert signal (bits,yes)
  let copies := 2 ^ free.length
  return ⟨records.length * copies,seen.size * copies,difference⟩

def Report.render (r : Report) : String :=
  let count := s!"{r.records} " ++ (if r.records == 1 then "record" else "records") ++
    s!", {r.summaries} " ++ (if r.summaries == 1 then "summary" else "summaries")
  match r.difference with
  | none => count ++ if r.records == r.summaries then ", no records merged" else ", answers preserved"
  | some d =>
    let line := fun (e other : Example) =>
      let shown := if e.settings.length ≤ Decision.maxParameters then e.settings else
        (e.settings.zip other.settings).filterMap fun (a,b) =>
          if a == b && a.endsWith "=false" then none else some a
      let note := if shown.length == e.settings.length then "" else " (remaining settings false)"
      s!"  {shown}{note}  {e.rows}  →  {e.holds}"
    String.intercalate "\n" [count ++ ", answers differ for " ++ d.question,
      s!"  same projection {d.summary}",line d.first d.second,line d.second d.first]

end Law.Projection
