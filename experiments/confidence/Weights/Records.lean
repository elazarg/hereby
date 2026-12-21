import Law
import Weights.Merge

/-! Events of a book, read together in every admissible record. The
    kernel lists the records and attaches no weight to any of them. This
    file merges the records that answer every listed event alike, and
    proves that the merged question is the question about the records. -/
namespace Weights
open Law

/-- What `Model.enumerate` lists when it answers. -/
def records {α : Type} (m : Model) (ports : List Wire)
    (project : List Parameter → State Wire Bool → α) (o : Options) : List α :=
  let query := m.prepare ports o
  (Decision.settings query.parameters).filterMap fun on => do
    let w := Decision.overlay query.parameters on.contains o.base
    guard (m.admissible.eval w)
    return project on (query.run w)

/-- An enumeration that answers lists exactly the settings of its
    parameters that the assumptions admit, in the order of the settings. -/
theorem enumerate_ok {α : Type} {m : Model} {ports : List Wire}
    {project : List Parameter → State Wire Bool → α} {o : Options}
    {ps : List Parameter} {rows : List α}
    (h : m.enumerate ports project o = .ok (ps,rows)) :
    ps = (m.prepare ports o).parameters ∧ rows = records m ports project o := by
  exact Model.enumerate_ok h

private theorem guarded {α : Type} (c : Prop) [Decidable c] (x a : α) :
    (do guard c; return x : Option α) = some a ↔ c ∧ x = a := by
  by_cases h : c
  · simp [h,guard]
  · simp only [h,false_and,iff_false]
    intro e
    simp only [guard,ite_false] at e
    have e' : (none : Option α) = some a := e
    cases e'

theorem mem_records {α : Type} (m : Model) (ports : List Wire)
    (project : List Parameter → State Wire Bool → α) (o : Options) (a : α) :
    a ∈ records m ports project o ↔
      ∃ on ∈ Decision.settings (m.prepare ports o).parameters,
        m.admissible.eval (Decision.overlay (m.prepare ports o).parameters on.contains o.base) = true ∧
        project on ((m.prepare ports o).run
          (Decision.overlay (m.prepare ports o).parameters on.contains o.base)) = a := by
  simp only [records,List.mem_filterMap,guarded]

/-- A bare model cannot tell which finding selects a legal reading.
    Require an explicit account of which names range over facts.
    Unrecorded and outside answers remain uncertain, without odds. -/
def factual (names : List String) : Parameter → Bool
  | .finding name => names.contains name
  | .pending _ | .provider .. => true
  | .fixed .. | .provision _ => false

/-- The listed events answered in every admissible record, and the
    distinct patterns of answers. A pattern stands for the records that
    answer every event the same way. -/
structure Table where
  private mk ::
  profile : Readings.Profile
  repeal : List String
  facts : List String
  parameters : List Parameter
  allowed : parameters.all (factual facts) = true
  events : List Wire
  rows : List (List Parameter × List Bool)
  patterns : List (List Bool)
  covered : ∀ r ∈ rows, r.2 ∈ patterns
  reached : ∀ p ∈ patterns, p ∈ rows.map Prod.snd
  distinct : patterns.Nodup

private def Table.collect (profile : Readings.Profile) (repeal facts : List String)
    (ps : List Parameter) (events : List Wire) (rows : List (List Parameter × List Bool)) :
    Except String Table :=
  if allowed : ps.all (factual facts) = true then
    if distinct : ((rows.map Prod.snd).eraseDups).Nodup then
      .ok ⟨profile,repeal,facts,ps,allowed,events,rows,(rows.map Prod.snd).eraseDups,
        fun r mem => List.mem_eraseDups.mpr (List.mem_map.mpr ⟨r,mem,rfl⟩),
        fun _ mem => List.mem_eraseDups.mp mem,distinct⟩
    else .error "a pattern of answers is listed twice"
  else
    let other := ps.filter fun p => !factual facts p
    let reason := if other.any (· matches .provision _) then "fix the reading before weighing records"
      else "fix the reading or declare a factual finding"
    .error s!"{String.intercalate ", " (other.map toString)} — {reason}"

theorem Table.declared (t : Table) (name : String) (h : .finding name ∈ t.parameters) :
    name ∈ t.facts := by
  simpa [factual] using List.all_eq_true.mp t.allowed _ h

theorem Table.no_provision (t : Table) (label : String) : .provision label ∉ t.parameters := by
  intro h
  have := List.all_eq_true.mp t.allowed _ h
  simp [factual] at this

/-- Standalone model, with the factual findings declared by the caller.
    Use byReading on an assembly with a reading catalogue. Events must
    be read together to preserve their dependence. -/
def Table.read (m : Model) (facts : List String) (events : List Wire) (o : Options := {}) :
    Except String Table :=
  match m.enumerate events (fun on state => (on,events.map state)) o with
  | .error e => .error e
  | .ok (ps,rows) => collect [] o.repeal facts ps events rows

/-- Evaluate once, then separate records by the declared reading before
    merging answer patterns. Fixing a selector in the source instead
    would change what a rule over alternatives can see. A profile with
    no admissible record is reported explicitly, without a table. -/
def Table.byReading (a : Compose.Assembly) (facts : List String) (events : List Wire)
    (o : Options := {}) : Except String (List (Readings.Profile × Option Table)) := do
  let names := a.readings.flatMap Readings.Topic.names
  for name in names do
    if facts.contains name then throw s!"?{name} selects a reading and cannot be a factual finding"
  let profiles ← Readings.profiles a.readings
  let selectors := names.map Parameter.finding
  let m ← a.book.build
  let ports := events ++ selectors.map Wire.param
  let (ps,rows) ← m.enumerate ports (fun on state => (on,events.map state)) o
  let keep := fun p => !selectors.contains p
  let mut groups : Std.HashMap (List Bool) (Array (List Parameter × List Bool)) := ∅
  for (on,values) in rows do
    let key := selectors.map on.contains
    groups := groups.insert key ((groups.getD key #[]).push (on.filter keep,values))
  let mut result := #[]
  let parameters := ps.filter keep
  for (profile,pins) in profiles do
    let key ← names.mapM fun name => do
      let some b := pins.lookup name | throw s!"reading does not set ?{name}"
      pure b
    let table ← groups[key]?.mapM (fun rs =>
      collect profile o.repeal facts parameters events rs.toList)
    groups := groups.erase key
    result := result.push (profile,table)
  unless groups.isEmpty do throw "an admissible record has no matching reading"
  return result.toList

theorem Table.read_ok {m : Model} {facts : List String} {events : List Wire} {o : Options} {t : Table}
    (h : Table.read m facts events o = .ok t) :
    m.enumerate events (fun on state => (on,events.map state)) o = .ok (t.parameters,t.rows) ∧
      t.events = events := by
  unfold Table.read at h
  split at h
  · contradiction
  · next ps rows found =>
    unfold collect at h
    split at h <;> try contradiction
    split at h
    · injection h with h
      subst h
      exact ⟨found,rfl⟩
    · contradiction

private theorem overlay_filter (xs : List Parameter) (v base : Parameter → Bool) :
    Decision.overlay xs (xs.filter v).contains base = Decision.overlay xs v base := by
  funext k
  by_cases hk : k ∈ xs <;> simp [Decision.overlay,hk]

/-- Preparation preserves the requested events under the evaluation
    settings. Intermediate wires outside the request need not survive. -/
private theorem answers (m : Model) (events : List Wire) (o : Options) (v : Parameter → Bool) :
    let w := Decision.overlay (m.prepare events o).parameters v o.base
    events.map ((m.prepare events o).run w) = events.map (m.run w) := by
  intro w
  apply List.map_congr_left
  intro k hk
  apply Model.prepare_correct m events o w _ k hk
  intro p hp
  simp [w, Model.prepare_parameters, Decision.overlay, hp]

/-- Every assignment the assumptions admit is a row, with the events
    answered as the whole model answers them there. -/
theorem Table.complete {m : Model} {facts : List String} {events : List Wire} {o : Options} {t : Table}
    (h : Table.read m facts events o = .ok t) (v : Parameter → Bool)
    (ok : m.admissible.eval (Decision.overlay t.parameters v o.base) = true) :
    (t.parameters.filter v,events.map (m.run (Decision.overlay t.parameters v o.base))) ∈ t.rows := by
  obtain ⟨ps,rows⟩ := enumerate_ok (Table.read_ok h).1
  rw [rows,mem_records]
  rw [ps] at ok ⊢
  refine ⟨_,Decision.filter_mem_settings _ v,?_,?_⟩
  · rw [overlay_filter]; exact ok
  · rw [overlay_filter,answers]

/-- Every row is an assignment the assumptions admit, answered likewise. -/
theorem Table.sound {m : Model} {facts : List String} {events : List Wire} {o : Options} {t : Table}
    (h : Table.read m facts events o = .ok t) :
    ∀ r ∈ t.rows, ∃ on ∈ Decision.settings t.parameters,
      m.admissible.eval (Decision.overlay t.parameters on.contains o.base) = true ∧
      r = (on,events.map (m.run (Decision.overlay t.parameters on.contains o.base))) := by
  obtain ⟨ps,rows⟩ := enumerate_ok (Table.read_ok h).1
  intro r mem
  rw [rows,mem_records] at mem
  obtain ⟨on,listed,ok,eq⟩ := mem
  rw [ps]
  refine ⟨on,listed,ok,?_⟩
  rw [← eq,answers]

def Table.n (t : Table) : Nat := t.patterns.length

/-- The pattern of the record in row `k`. -/
def Table.place (t : Table) (k : Nat) : Nat := t.patterns.idxOf (t.rows.getD k ([],[])).2

/-- One record with the pattern `i`. -/
def Table.pick (t : Table) (i : Nat) : Nat := (t.rows.map Prod.snd).idxOf (t.patterns.getD i [])

theorem Table.placed (t : Table) : ∀ k, k < t.rows.length → t.place k < t.n := by
  intro k lt
  have row : t.rows.getD k ([],[]) = t.rows[k] := by simp [List.getD_eq_getElem?_getD,lt]
  exact List.idxOf_lt_length_of_mem (t.covered _ (by rw [row]; exact List.getElem_mem lt))

theorem Table.picked (t : Table) :
    ∀ i, i < t.n → t.pick i < t.rows.length ∧ t.place (t.pick i) = i := by
  intro i lt
  have lt' : i < t.patterns.length := lt
  have pattern : t.patterns.getD i [] = t.patterns[i] := by simp [List.getD_eq_getElem?_getD,lt']
  have found : (t.rows.map Prod.snd).idxOf t.patterns[i] < (t.rows.map Prod.snd).length :=
    List.idxOf_lt_length_of_mem (t.reached _ (List.getElem_mem lt'))
  have spot : t.pick i = (t.rows.map Prod.snd).idxOf t.patterns[i] := by rw [Table.pick,pattern]
  have inside : t.pick i < t.rows.length := by
    rw [spot]
    rw [List.length_map] at found
    exact found
  refine ⟨inside,?_⟩
  have row : t.rows.getD (t.pick i) ([],[]) = t.rows[t.pick i] := by
    simp [List.getD_eq_getElem?_getD,inside]
  have same : (t.rows[t.pick i]).2 = t.patterns[i] := by
    have here := List.getElem_idxOf found
    rw [List.getElem_map] at here
    simp only [spot]
    exact here
  simp only [Table.place,row,same]
  exact t.distinct.idxOf_getElem i lt'

/-- An answer found on the patterns is the answer for the admissible
    records taken one by one. `always` and `never` quantify over every
    weighting of the records, however many records share a pattern. -/
theorem Table.faithful (t : Table) (q : Question) (size : q.n = t.n) :
    ((∀ w, q.admits w → q.passes w) ↔
      ∀ μ, (q.spread t.place t.rows.length).admits μ → (q.spread t.place t.rows.length).passes μ) ∧
    ((∀ w, q.admits w → ¬ q.passes w) ↔
      ∀ μ, (q.spread t.place t.rows.length).admits μ → ¬ (q.spread t.place t.rows.length).passes μ) :=
  q.merged t.place t.pick t.rows.length (by rw [size]; exact t.placed) (by rw [size]; exact t.picked)

def cell (name : String) (args : List String := []) : Wire := .cell ⟨name,args⟩

def finding (name : String) : Wire := .param (.finding name)

/-- One clause applying to a conclusion, apart from its other grounds. -/
def ground (label name : String) (args : List String := []) : Wire := .ground ⟨label,⟨name,args⟩,[]⟩

private def describe : Wire → String
  | .cell a => a.text
  | .param p => toString p
  | .ground g => s!"{g.label} for {g.head}"
  | .copy .. => "a private question"

/-- Indices belong to one enumeration, even when another has the same
    number of patterns. Arithmetic uses the underlying natural numbers. -/
structure Index (t : Table) where
  val : Nat
  deriving DecidableEq, Repr

abbrev Event (t : Table) := Index t → Bool

def Table.indices (t : Table) : List (Index t) := (List.range t.n).map Index.mk

def column {t : Table} (e : Event t) : Nat → Bool := fun r => e ⟨r⟩

/-- The patterns in which a listed event holds. An event that was not
    read with the others has no answer in these records. -/
def Table.event (t : Table) (w : Wire) : Except String (Event t) := do
  let some j := t.events.idxOf? w | throw s!"{describe w} was not read with the other events"
  return fun r => (t.patterns.getD r.val []).getD j false

/-- The weight for and against one finding of fact. -/
structure Odds where
  finding : String
  yes : Nat
  no : Nat
  source : String
  deriving Repr, DecidableEq

/-- Findings weighed one at a time, and the reason they may be multiplied. -/
structure Separate where
  odds : List Odds
  apart : String := ""
  deriving Repr, DecidableEq

/-- Weights for this enumeration in its own pattern order. -/
structure Mass (t : Table) where
  values : List Nat
  size : values.length = t.n

/-- The weight of each pattern when every dimension of the table is a
    finding with stated odds and the findings are stated to be unrelated.
    Nothing is assumed. A dimension without a weight, a multiplication
    nobody vouched for, and assumptions that tie the findings together are
    each refused. -/
def Table.weigh (t : Table) (s : Separate) : Except String (Mass t) := do
  for x in s.odds do
    if x.source.isEmpty then throw s!"{x.finding} — a weight needs a source"
    if x.yes + x.no == 0 then throw s!"{x.finding} — a weight needs a positive total"
    unless t.parameters.contains (.finding x.finding) do
      throw s!"{x.finding} — none of these events depends on it"
  unless (s.odds.map (·.finding)).eraseDups.length == s.odds.length do
    throw "a finding is weighed twice"
  for p in t.parameters do
    match p with
    | .finding name =>
      unless s.odds.any (·.finding == name) do throw s!"{name} — no weight was stated"
    | other => throw s!"{other} — only a named finding takes a weight, state a judgment about this"
  if s.odds.length > 1 && s.apart.isEmpty then
    throw "multiplying weights needs a source for treating the findings as unrelated"
  unless t.parameters.eraseDups.length == t.parameters.length &&
      t.rows.length == 2 ^ t.parameters.length do
    throw "the assumptions exclude some combinations, so separate weights would not keep their stated shares"
  let mass := fun (on : List Parameter) => t.parameters.foldl (fun total p =>
    match p with
    | .finding name => match s.odds.find? (·.finding == name) with
      | some x => total * (if on.contains p then x.yes else x.no)
      | none => 0
    | _ => 0) 1
  let values := (List.range t.n).map fun i =>
    ((t.rows.filter fun r => t.patterns.idxOf r.2 == i).map fun r => mass r.1).sum
  return ⟨values,by simp [values]⟩

end Weights
