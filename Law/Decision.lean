import Law.Model
import Law.Failure

/-! Exact small-model queries. Reducing equal branches matters for evidence:
    a syntactic read can be irrelevant to the answer. -/
namespace Law

inductive Decision (X : Type) where
  | result (value : Bool)
  | split (key : X) (no yes : Decision X)
  deriving Repr, DecidableEq

namespace Decision

/-- Bound a single enumeration. Independent queries have independent budgets. -/
def maxParameters : Nat := 16
def maxSettings : Nat := 2 ^ maxParameters

def checkSize (n : Nat) (stage : Phase := .query) : Evaluation Unit := do
  if n > maxParameters then throw (Failure.limit stage "parameters" n maxParameters)

variable {X : Type}

def eval (env : X → Bool) : Decision X → Bool
  | .result b => b
  | .split x l r => if env x then eval env r else eval env l

def complement : Decision X → Decision X
  | .result b => .result (!b)
  | .split k l r => .split k l.complement r.complement

@[simp] theorem eval_complement (w : X → Bool) (d : Decision X) :
    d.complement.eval w = !(d.eval w) := by
  induction d <;> simp_all [complement, eval, apply_ite Bool.not]

def reads : Decision X → List X
  | .result _ => []
  | .split x l r => x :: (reads l ++ reads r)

variable [DecidableEq X]

def branch (x : X) (l r : Decision X) :=
  if l = r then l else split x l r

def tabulate (f : (X → Bool) → Bool) : List X → (X → Bool) → Decision X
  | [], env => .result (f env)
  | x :: xs, env =>
    branch x (tabulate f xs (fun k => if k = x then false else env k))
             (tabulate f xs (fun k => if k = x then true else env k))

theorem tabulate_correct (f : (X → Bool) → Bool) (xs : List X) (base w : X → Bool) :
    (tabulate f xs base).eval w = f (fun k => if k ∈ xs then w k else base k) := by
  induction xs generalizing base with
  | nil => simp [tabulate, eval]
  | cons x xs ih =>
    have rule (l r : Decision X) :
        (branch x l r).eval w = if w x then r.eval w else l.eval w := by
      unfold branch
      split <;> simp_all only [eval, ite_self]
    rw [tabulate, rule, ih, ih]
    split <;> congr 1 <;> funext k <;> simp <;> grind

/-- Enumerate the sets of parameters that are true. -/
def settings : List X → List (List X)
  | [] => [[]]
  | x :: xs => let rest := settings xs; rest ++ rest.map (x :: ·)

omit [DecidableEq X] in
theorem filter_mem_settings (xs : List X) (v : X → Bool) : xs.filter v ∈ settings xs := by
  induction xs with
  | nil => simp [settings]
  | cons x xs ih =>
    cases h : v x <;> simp [settings, h, ih]

def overlay (xs : List X) (v base : X → Bool) (k : X) :=
  if k ∈ xs then v k else base k

/-- Keep a condition on the free inputs. The hidden inputs can vary in
    every possible way, independently of which free values are chosen. -/
def residual (f : (X → Bool) → Bool) (kept hidden : List X) (base : X → Bool) : Decision X :=
  let choices := settings hidden
  tabulate (fun w => choices.all fun on => f (overlay hidden on.contains w)) kept base

theorem residual_correct (f : (X → Bool) → Bool) (kept hidden : List X) (base w : X → Bool) :
    (residual f kept hidden base).eval w = true ↔
      ∀ v, f (overlay hidden v (overlay kept w base)) = true := by
  rw [residual, tabulate_correct, List.all_eq_true]
  constructor
  · intro h v
    have eq : overlay hidden (hidden.filter v).contains = overlay hidden v := by
      funext b k
      unfold overlay
      by_cases hk : k ∈ hidden <;> simp [hk]
    have ok := h _ (filter_mem_settings hidden v)
    rw [eq] at ok
    exact ok
  · exact fun h on _ => h on.contains

/-- Even when the answer is universal, a retained setting is in scope
    exactly when *some* completion belongs to the original domain. -/
def project (allowed : (X → Bool) → Bool) (kept hidden : List X) (base : X → Bool) :=
  (residual (fun w => !allowed w) kept hidden base).complement

theorem project_correct (allowed : (X → Bool) → Bool) (kept hidden : List X)
    (base w : X → Bool) :
    (project allowed kept hidden base).eval w = true ↔
      ∃ v, allowed (overlay hidden v (overlay kept w base)) = true := by
  simp only [project, eval_complement, Bool.not_eq_true', ← Bool.not_eq_true,
    residual_correct]
  simp

/-- The rows of a partial truth table are its realizable observations.
    A branch can disappear if either child already agrees on *all* rows.
    Off the table the resulting function makes no commitment. -/
abbrev Row (X : Type) := (X → Bool) × Bool

def fits (d : Decision X) (rows : List (Row X)) :=
  rows.all fun (w,b) => d.eval w == b

def fit : List X → List (Row X) → Decision X
  | [], rows => .result (rows.all Prod.snd)
  | x :: xs, rows =>
    let l := fit xs (rows.filter fun r => !r.1 x)
    let r := fit xs (rows.filter fun r => r.1 x)
    if l.fits rows then l else if r.fits rows then r else .split x l r

omit [DecidableEq X] in
theorem fit_correct (xs : List X) (rows : List (Row X))
    (consistent : ∀ r ∈ rows, ∀ t ∈ rows, (∀ x ∈ xs, r.1 x = t.1 x) → r.2 = t.2) :
    ∀ r ∈ rows, (fit xs rows).eval r.1 = r.2 := by
  induction xs generalizing rows with
  | nil =>
    intro r hr
    rw [fit, eval, Bool.eq_iff_iff, List.all_eq_true]
    exact ⟨fun h => h r hr, fun h t ht => (consistent t ht r hr (by simp)).trans h⟩
  | cons x xs ih =>
    intro r hr
    simp only [fit]
    split
    · next h => exact beq_iff_eq.mp ((List.all_eq_true.mp h) r hr)
    split
    · next h => exact beq_iff_eq.mp ((List.all_eq_true.mp h) r hr)
    have step (b : Bool) : ∀ t ∈ rows.filter (fun t => t.1 x == b),
        (fit xs (rows.filter fun t => t.1 x == b)).eval t.1 = t.2 := by
      apply ih
      simp only [List.mem_filter, beq_iff_eq]
      intro a ha c hc same
      apply consistent a ha.1 c hc.1
      simpa [ha.2, hc.2] using same
    cases h : r.1 x
    · simp only [eval, h, Bool.false_eq_true, ↓reduceIte]
      simpa using step false r (by simp [hr,h])
    · simp only [eval, h, ↓reduceIte]
      simpa using step true r (by simp [hr,h])

omit [DecidableEq X] in
private theorem fit_congr (xs : List X) (rows : List (Row X)) (v w : X → Bool)
    (h : ∀ x ∈ xs, v x = w x) : (fit xs rows).eval v = (fit xs rows).eval w := by
  induction xs generalizing rows with
  | nil => rfl
  | cons x xs ih =>
    have tail := fun y hy => h y (List.mem_cons_of_mem x hy)
    simp only [fit]
    split
    · exact ih _ tail
    split
    · exact ih _ tail
    simp only [eval, h x (by simp), ih _ tail]

private def legal (allowed : (X → Bool) → Bool) (hidden : List X)
    (choices : List (List X)) (w : X → Bool) :=
  choices.filter fun on => allowed (overlay hidden on.contains w)

private def rowsFor (allowed f : (X → Bool) → Bool) (kept hidden : List X) (base : X → Bool) :=
  let choices := settings hidden
  let free := (settings kept).map fun on => overlay kept on.contains base
  free.filterMap fun w =>
    let valid := legal allowed hidden choices w
    if valid.isEmpty then none else some (w,valid.all fun bits => f (overlay hidden bits.contains w))

/-- A free setting survives exactly when at least one hidden extension
    is admissible. The result then requires all those extensions to pass. -/
def within (allowed f : (X → Bool) → Bool) (kept hidden : List X) (base : X → Bool) :
    Option (Decision X) :=
  let rows := rowsFor allowed f kept hidden base
  if rows.isEmpty then none else some (fit kept rows)

private theorem overlay_filter (xs : List X) (w base : X → Bool) :
    overlay xs (xs.filter w).contains base = overlay xs w base := by
  funext k
  by_cases hk : k ∈ xs <;> simp [overlay,hk]

private theorem mem_rows (allowed f : (X → Bool) → Bool) (kept hidden : List X)
    (base : X → Bool) (r : Row X) :
    r ∈ rowsFor allowed f kept hidden base ↔
      (∃ on ∈ settings kept, overlay kept on.contains base = r.1) ∧
      (legal allowed hidden (settings hidden) r.1).isEmpty = false ∧
      (legal allowed hidden (settings hidden) r.1).all
        (fun bits => f (overlay hidden bits.contains r.1)) = r.2 := by
  rcases r with ⟨w,b⟩
  simp only [rowsFor, List.mem_filterMap, List.mem_map]
  constructor
  · rintro ⟨v,hv,h⟩
    split at h
    · contradiction
    · simp only [Option.some.injEq, Prod.mk.injEq] at h
      rcases h with ⟨rfl,rfl⟩
      exact ⟨hv,by simp_all⟩
  · rintro ⟨hv,h,e⟩
    exact ⟨w,hv,by simp [h,e]⟩

/-- On every realizable observation, the reduced answer is universal
    over precisely its admissible completions, even for correlated inputs. -/
theorem within_correct (allowed f : (X → Bool) → Bool) (kept hidden : List X)
    (base w : X → Bool)
    (possible : ∃ v, allowed (overlay hidden v (overlay kept w base)) = true) :
    ∃ d, within allowed f kept hidden base = some d ∧
      (d.eval w = true ↔ ∀ v, allowed (overlay hidden v (overlay kept w base)) = true →
        f (overlay hidden v (overlay kept w base)) = true) := by
  let rows := rowsFor allowed f kept hidden base
  let u := overlay kept w base
  let valid := legal allowed hidden (settings hidden) u
  let b := valid.all fun on => f (overlay hidden on.contains u)
  have witness (v : X → Bool) (h : allowed (overlay hidden v u) = true) :
      hidden.filter v ∈ valid :=
    List.mem_filter.mpr ⟨filter_mem_settings hidden v, by rw [overlay_filter]; exact h⟩
  have hr : (u,b) ∈ rows := by
    apply (mem_rows ..).mpr
    obtain ⟨v,h⟩ := possible
    refine ⟨⟨_,filter_mem_settings kept w,overlay_filter ..⟩,?_,rfl⟩
    simpa [valid] using List.ne_nil_of_mem (witness v h)
  have consistent : ∀ r ∈ rows, ∀ t ∈ rows, (∀ x ∈ kept, r.1 x = t.1 x) → r.2 = t.2 := by
    intro r rmem t tmem same
    obtain ⟨⟨a,_,ha⟩,_,ra⟩ := (mem_rows ..).mp rmem
    obtain ⟨⟨c,_,hc⟩,_,tc⟩ := (mem_rows ..).mp tmem
    have e : r.1 = t.1 := by
      funext x
      by_cases hx : x ∈ kept
      · exact same x hx
      · rw [← ha,← hc]; simp [overlay,hx]
    rw [← ra,← tc,e]
  refine ⟨fit kept rows,?_,?_⟩
  · have h : rows.isEmpty = false := by simpa using List.ne_nil_of_mem hr
    simp only [within,← show rows = rowsFor allowed f kept hidden base from rfl,h]
    rfl
  · have e : (fit kept rows).eval w = b :=
      (fit_congr kept rows w u (by intro x hx; simp [u,overlay,hx])).trans
        (fit_correct kept rows consistent _ hr)
    rw [e]
    change valid.all _ = true ↔ _
    rw [List.all_eq_true]
    constructor
    · intro h v hv
      have ok := h _ (witness v hv)
      rw [overlay_filter] at ok
      exact ok
    · intro h on hon
      exact h on.contains (List.mem_filter.mp hon).2

/-- Return one complete path to a positive leaf. -/
def witness : Decision X → Option (List (X × Bool))
  | .result b => if b then some [] else none
  | .split x l r => ((witness l).map ((x,false) :: ·)) <|> ((witness r).map ((x,true) :: ·))

def render [ToString X] : Decision X → String
  | .result b => if b then "always" else "never"
  | .split x (.result false) (.result true) => toString x
  | .split x (.result true) (.result false) => "¬" ++ toString x
  | .split x (.result false) r => s!"({x} ∧ {render r})"
  | .split x l (.result true) => s!"({x} ∨ {render l})"
  | .split x l (.result false) => s!"(¬{x} ∧ {render l})"
  | .split x (.result true) r => s!"(¬{x} ∨ {render r})"
  | .split x l r => s!"(if {x} then {render r} else {render l})"

end Decision

structure Options where
  vary : List String := []
  repeal : List String := []
  hide : List String := []
  someOf : List String := []

def Options.base (o : Options) : Parameter → Bool
  | .fixed _ value => value
  | .provision l => !o.repeal.contains l
  | _ => false

/-- The evaluator of a focused query is only defined for its selected ports. -/
structure Model.Query where
  parameters : List Parameter
  steps : Circuit

/-- Keep the slice as data. Storing a function field returning the single-field
    State allows compiled code to delay the entire run until *each* read. -/
def Model.Query.run (q : Model.Query) (w : Parameter → Bool) : State Wire Bool :=
  Program.run q.steps (fun k => (Model.input k).eval w)

/-- Edits default to the supplied value. They remain fixed when projecting
    the assumptions, just as they do in the answers those assumptions guard. -/
def Model.domainParameters (m : Model) : List Parameter :=
  (m.admissible.vars.filter fun p => !(p matches .fixed ..)).eraseDups

def Model.focus (m : Model) (ports : List Wire) (o : Options := {}) : Query :=
  let part := Program.slice m.circuit ports
  let xs := part.inputs.toList.filterMap fun k => do
    let .param p := k | none
    guard (!(p matches .fixed ..))
    if let .provision l := p then guard (o.vary.contains l)
    return p
  -- Split on the direct inputs first. A finding that only appears in
  -- an assumption need not displace a direct explanation.
  let extra := m.domainParameters.filter fun p => !xs.contains p
  let order := fun (x y : Parameter) => decide (toString x ≤ toString y)
  ⟨xs.mergeSort order ++ extra.mergeSort order, part.steps⟩

theorem Model.focus_correct (m : Model) (ports : List Wire) (o : Options)
    (w : Parameter → Bool) (k : Wire) (hk : k ∈ ports) :
    (m.focus ports o).run w k = m.run w k :=
  Program.slice_correct m.circuit ports _ _ (fun _ _ => rfl) k hk

/-- Specialization keeps the original roster even when a comparison or
    coverage test simplifies to a constant. It has no enumeration limit. -/
def Model.Query.specialize (q : Model.Query) (ports : List Wire) (o : Options) : Model.Query :=
  let free := Std.HashSet.ofList q.parameters
  let known := fun k => match k with
    | Wire.param p => if free.contains p then none else some (o.base p)
    | _ => some false
  {q with steps := Program.residual q.steps ports known}

theorem Model.Query.specialize_correct (q : Model.Query) (ports : List Wire) (o : Options)
    (w : Parameter → Bool) (fixed : ∀ p ∉ q.parameters, w p = o.base p)
    (k : Wire) (hk : k ∈ ports) : (q.specialize ports o).run w k = q.run w k := by
  apply Program.residual_correct _ _ _ _ _ k hk
  intro x b h
  cases x with
  | param p =>
    by_cases hp : p ∈ q.parameters
    · simp [hp] at h
    · simpa [Model.input, Expr.eval, fixed p hp] using (by simpa [hp] using h : o.base p = b)
  | _ => simpa [Model.input,Expr.eval] using h

/-- Skip the extra pass for one or two runs and for queries exceeding
    the enumeration budget. Symbolic clients can specialize directly. -/
def Model.prepare (m : Model) (ports : List Wire) (o : Options := {}) : Query :=
  let q := m.focus ports o
  if q.parameters.length < 2 || q.parameters.length > Decision.maxParameters then q else
    q.specialize ports o

theorem Model.prepare_parameters (m : Model) (ports : List Wire) (o : Options) :
    (m.prepare ports o).parameters = (m.focus ports o).parameters := by
  simp only [prepare]
  split <;> rfl

theorem Model.prepare_correct (m : Model) (ports : List Wire) (o : Options)
    (w : Parameter → Bool) (fixed : ∀ p ∉ (m.focus ports o).parameters, w p = o.base p)
    (k : Wire) (hk : k ∈ ports) : (m.prepare ports o).run w k = m.run w k := by
  rw [← m.focus_correct ports o w k hk]
  simp only [prepare]
  split
  · rfl
  · exact Query.specialize_correct _ ports o w fixed k hk

def Model.parameters (m : Model) (ports : List Wire) (o : Options := {}) :=
  (m.focus ports o).parameters

def Model.checkOptions (m : Model) (o : Options) : Except String Unit := do
  for name in o.vary ++ o.repeal do
    unless m.provisions.contains name || m.grounds.any (·.label == name) do throw s!"unknown clause {name}"
    if o.vary.contains name && o.repeal.contains name then throw s!"both varied and disabled {name}"
  for name in o.hide ++ o.someOf do
    unless m.circuit.any (fun step => step.value.vars.contains (.param (.finding name))) do
      throw s!"unknown finding {name}"

/-- Check the public registers before a backend can search them.
    The evaluator's initial false value cannot stand in for an unknown port. -/
def Model.checkPorts (m : Model) (ports : List Wire) : Except String Unit := do
  let writes := Std.HashSet.ofList (m.circuit.map Assignment.target)
  for port in ports do
    match port with
    | .param p =>
      unless m.admissible.vars.contains p || m.circuit.any (·.value.vars.contains port) do
        throw s!"unknown parameter {p}"
    | .cell a => unless writes.contains port do throw s!"missing {a}"
    | .ground g => unless writes.contains port do throw s!"missing ground {g.label} for {g.head}"
    | .copy .. => throw "private replay port"

/-- Read several questions together in the original model. Include a
    parameter port explicitly to retain a finding used only by the caller.
    Each row receives the true subset of the returned parameter list and
    the state at the requested ports. No mass or ordering of merit is
    attached to an assignment. Project before storing rows so that a large
    circuit's intermediate wires can be released after each evaluation. -/
def Model.enumerateChecked (m : Model) (ports : List Wire)
    (project : List Parameter → State Wire Bool → α) (o : Options := {}) :
    Evaluation (List Parameter × List α) := do
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw (Failure.invalid .query "enumeration needs unquantified records, use across in a rule")
  Evaluation.validate .query (m.checkOptions o)
  Evaluation.validate .query (m.checkPorts ports)
  let query := m.prepare ports o
  let ps := query.parameters
  Decision.checkSize ps.length
  let rows := (Decision.settings ps).filterMap fun on => do
    let w := Decision.overlay ps on.contains o.base
    guard (m.admissible.eval w)
    return project on (query.run w)
  if rows.isEmpty then throw Failure.inconsistent
  return (ps,rows)

def Model.enumerate (m : Model) (ports : List Wire)
    (project : List Parameter → State Wire Bool → α) (o : Options := {}) :=
  Evaluation.text (m.enumerateChecked ports project o)

/-- The public enumeration lists exactly the rows admitted by the assumptions.
    The typed error channel and its rendering agree on every successful result. -/
theorem Model.enumerate_ok {m : Model} {ports : List Wire}
    {project : List Parameter → State Wire Bool → α} {o : Options}
    {ps : List Parameter} {rows : List α}
    (h : m.enumerate ports project o = .ok (ps,rows)) :
    let query := m.prepare ports o
    ps = query.parameters ∧ rows = (Decision.settings query.parameters).filterMap fun on => do
      let w := Decision.overlay query.parameters on.contains o.base
      guard (m.admissible.eval w)
      return project on (query.run w) := by
  rw [Model.enumerate, Evaluation.text_ok, Model.enumerateChecked] at h
  simp only [bind,Except.bind,pure,Except.pure,throw,throwThe,MonadExceptOf.throw] at h
  repeat' split at h
  all_goals first
    | contradiction
    | (injection h with h; injection h with h1 h2; exact ⟨h1.symm,h2.symm⟩)

def Options.partition (names : List String) (xs : List Parameter) :=
  xs.partition fun x => match x with | .finding n => names.contains n | _ => false

/-- The evaluator reports a resource limit separately from a verdict. -/
def decideOnChecked (xs : List Parameter) (o : Options) (f : (Parameter → Bool) → Bool)
    (allowed : Expr Parameter := .lit true) (stage : Phase := .query) :
    Evaluation (Decision Parameter) := do
  Decision.checkSize xs.length stage
  let solve := fun (names : List String) (test : (Parameter → Bool) → Bool) => do
    let (hidden,kept) := Options.partition names xs
    if let .lit true := allowed then return Decision.residual test kept hidden o.base
    let some d := Decision.within (fun w => allowed.eval w) test kept hidden o.base
      | throw Failure.inconsistent
    return d
  if !o.hide.isEmpty && !o.someOf.isEmpty then
    throw (Failure.invalid stage "use nested across in a rule to specify the order of every and some")
  if !o.someOf.isEmpty then
    return (← solve o.someOf (fun w => !f w)).complement
  solve o.hide f

def decideOn (xs : List Parameter) (o : Options) (f : (Parameter → Bool) → Bool)
    (allowed : Expr Parameter := .lit true) :=
  Evaluation.text (decideOnChecked xs o f allowed)

/-- The domain on which a conditional answer or ground is meaningful. -/
def Model.possibleChecked (m : Model) :=
  decideOnChecked (m.parameters []) {} (fun w => m.admissible.eval w) (stage := .admission)

def Model.possible (m : Model) := Evaluation.text m.possibleChecked

/-- Apply the quantifier theorem to any ground result or application.
    The sets of free and hidden parameters are explicit in this statement. -/
theorem Model.residual_correct (m : Model) (port : Wire) (kept hidden : List Parameter)
    (base w : Parameter → Bool) :
    (Decision.residual (fun v => m.run v port) kept hidden base).eval w = true ↔
      ∀ v, (m.compile port).eval
        (Decision.overlay hidden v (Decision.overlay kept w base)) = true := by
  simp only [Decision.residual_correct, Model.correct]

def Model.checkTarget (m : Model) (a : Atom) : Except String Unit := do
  unless m.outputs.contains a do throw s!"unknown result {a}"

private def Model.decidePort (m : Model) (port : Wire) (o : Options) :
    Evaluation (List Parameter × Decision Parameter) := do
  let q := m.prepare [port] o
  let d ← decideOnChecked q.parameters o (fun w => q.run w port) m.admissible
  return (q.parameters,d)

private def Model.question (m : Model) (a : Atom) (o : Options) : Evaluation Unit :=
  Evaluation.validate .query do m.checkTarget a; m.checkOptions o

def Model.askChecked (m : Model) (a : Atom) (o : Options := {}) : Evaluation (Decision Parameter) := do
  m.question a o
  return (← m.decidePort (.cell a) o).2

def Model.ask (m : Model) (a : Atom) (o : Options := {}) := Evaluation.text (m.askChecked a o)

/-- A condition travels with its domain. The decision may have arbitrary
    values outside the projected domain. -/
structure Answer where
  target : Atom
  free : List Parameter
  options : Options
  domain : Decision Parameter
  condition : Decision Parameter

def Model.answerChecked (m : Model) (a : Atom) (o : Options := {}) : Evaluation Answer := do
  m.question a o
  let (ps,condition) ← m.decidePort (.cell a) o
  let names := o.hide ++ o.someOf
  let free := (Options.partition names ps).2
  -- Only the parameters of the original assumption can affect its projection.
  let (hidden,kept) := Options.partition names m.domainParameters
  let domain := Decision.project (fun w => m.admissible.eval w) kept hidden o.base
  return ⟨a,free,o,domain,condition⟩

def Model.answer (m : Model) (a : Atom) (o : Options := {}) := Evaluation.text (m.answerChecked a o)

def Model.whyChecked (m : Model) (a : Atom) (o : Options := {}) :
    Evaluation (List (Ground × Decision Parameter)) := do
  m.question a o
  let gs := m.grounds.filter (·.head == a)
  -- Every definition of a book has a ground for each of its tuples.
  if gs.isEmpty then throw (.invalid .query s!"the grounds of {a} were not requested")
  -- On a settled record every witness can read the same final state.
  -- Otherwise keep each witness's own support, ordering and size bound.
  if gs.length > 1 && o.hide.isEmpty && o.someOf.isEmpty then
    let q := m.focus (gs.map Wire.ground) o
    if q.parameters.isEmpty && m.admissible.eval o.base then
      let state := q.run o.base
      return gs.map fun g => (g, .result (state (.ground g)))
  gs.mapM fun g => do
    return (g, (← m.decidePort (.ground g) o).2)

def Model.why (m : Model) (a : Atom) (o : Options := {}) := Evaluation.text (m.whyChecked a o)

/-- Compare two Boolean functions only on their common domain. Keeping the
    guard inside the tree ensures *every* completion of a witness is valid. -/
def Decision.separate {X : Type} [DecidableEq X] (domain left right : (X → Bool) → Bool)
    (ps : List X) (base : X → Bool) : Decision X :=
  Decision.tabulate (fun w => domain w && left w != right w) ps base

theorem Decision.separate_correct {X : Type} [DecidableEq X]
    (domain left right : (X → Bool) → Bool) (ps : List X) (base w : X → Bool) :
    let v := Decision.overlay ps w base
    (Decision.separate domain left right ps base).eval w = true ↔
      domain v = true ∧ left v ≠ right v := by
  simp [Decision.separate, Decision.tabulate_correct]
  rfl

def Model.commonDomainChecked (m n : Model) :=
  decideOnChecked (m.domainParameters ++ n.domainParameters).eraseDups {}
    (fun w => m.admissible.eval w && n.admissible.eval w) (stage := .comparison)

def Model.commonDomain (m n : Model) := Evaluation.text (m.commonDomainChecked n)

/-- An absent clause application contributes false. Only use this on
    previously checked public tuples or on the union of their grounds. -/
def Model.separatePort (m n : Model) (q : Wire) : Except String (Decision Parameter) := do
  let left := m.focus [q]
  let right := n.focus [q]
  let ps := (left.parameters ++ right.parameters).eraseDups
  Evaluation.text (Decision.checkSize ps.length)
  return Decision.separate (fun w => m.admissible.eval w && n.admissible.eval w)
    (fun w => left.run w q) (fun w => right.run w q) ps (Options.base {})

/-- Two books share equally named parameters. A path to a true leaf
    witnesses a disagreement on the nominated result. -/
def Model.distinguish (m n : Model) (a : Atom) : Except String (Decision Parameter) := do
  m.checkTarget a
  n.checkTarget a
  if (← m.commonDomain n) == .result false then throw "no common admissible world"
  m.separatePort n (.cell a)

end Law
