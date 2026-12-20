import Law.Decision
import Law.Failure

/-! One decision, any number of permitted reports. An action succeeds
    under a signal only if it works in *all* cases with that signal. -/
namespace Law.Choice

section
variable {W A S X : Type}

/-- Every situation has an action safe at its observation exactly when a
    single response function works everywhere. Values off the realized
    observations can be arbitrary. -/
theorem uniform_iff [Inhabited A] (worlds : List W) (menu : List A)
    (good : W → A → Prop) (see : W → S) :
    (∀ w ∈ worlds, ∃ a ∈ menu, ∀ t ∈ worlds, see t = see w → good t a) ↔
      ∃ f : S → A, ∀ w ∈ worlds, f (see w) ∈ menu ∧ good w (f (see w)) := by
  classical
  constructor
  · intro h
    let works := fun s a => a ∈ menu ∧ ∀ t ∈ worlds, see t = s → good t a
    let f := fun s => if e : ∃ a, works s a then e.choose else default
    refine ⟨f, fun w hw => ?_⟩
    have e : ∃ a, works (see w) a := h w hw
    simp only [f,dite_eq_left e]
    exact ⟨e.choose_spec.1,e.choose_spec.2 w hw rfl⟩
  · rintro ⟨f,h⟩ w hw
    refine ⟨_,(h w hw).1,fun t ht eq => ?_⟩
    rw [← eq]
    exact (h t ht).2

/-- A request may depend on the initial report. The action may also use
    the reply. The test on the left works backwards from the last action.
    The two functions on the right never receive the hidden world. -/
theorem inquiry_iff {R V : Type} [Inhabited R] [Inhabited A]
    (worlds : List W) (requests : List R) (menu : List A)
    (see : W → S) (reply : W → R → V) (good : W → R → A → Prop) :
    (∀ w ∈ worlds, ∃ r ∈ requests, ∀ t ∈ worlds, see t = see w →
      ∃ a ∈ menu, ∀ u ∈ worlds, see u = see t → reply u r = reply t r → good u r a) ↔
    ∃ (ask : S → R) (act : S × V → A), ∀ w ∈ worlds,
      let r := ask (see w)
      let a := act (see w,reply w r)
      r ∈ requests ∧ a ∈ menu ∧ good w r a := by
  let ready := fun t r => ∃ a ∈ menu, ∀ u ∈ worlds,
    see u = see t → reply u r = reply t r → good u r a
  rw [uniform_iff worlds requests ready see]
  constructor
  · rintro ⟨ask,h⟩
    let later := fun w => (see w,reply w (ask (see w)))
    let works := fun w a => good w (ask (see w)) a
    have next : ∀ t ∈ worlds, ∃ a ∈ menu, ∀ u ∈ worlds, later u = later t → works u a := by
      intro t ht
      obtain ⟨a,ha,ok⟩ := (h t ht).2
      refine ⟨a,ha,fun u hu same => ?_⟩
      obtain ⟨first,second⟩ := Prod.mk.inj same
      unfold works
      rw [first] at second ⊢
      exact ok u hu first second
    obtain ⟨act,done⟩ := (uniform_iff worlds menu works later).mp next
    exact ⟨ask,act,fun w hw => ⟨(h w hw).1,done w hw⟩⟩
  · rintro ⟨ask,act,h⟩
    refine ⟨ask,fun t ht => ⟨(h t ht).1,_,(h t ht).2.1,?_⟩⟩
    intro u hu first second
    have ok := (h u hu).2.2
    rw [first,second] at ok
    exact ok

def enough (worlds : List W) (menu : List A) (good : W → A → Bool) (see : W → S) :=
  ∀ s ∈ worlds.map see, ∃ a ∈ menu, ∀ w ∈ worlds, see w = s → good w a = true

/-- Both the observation and what counts as success can depend on the
    remaining parameters. Each realized signal gets its own existential. -/
def policy (worlds : List W) (menu : List A) (same : W → W → Expr X)
    (good : W → A → Expr X) : Expr X :=
  .all (worlds.map fun w => .any (menu.map fun a =>
    .all (worlds.map fun t => .any [.neg (same t w), good t a])))

theorem eval_policy (worlds : List W) (menu : List A) (same : W → W → Expr X)
    (good : W → A → Expr X) (p : X → Bool) (see : W → S)
    (view : ∀ t w, (same t w).eval p = true ↔ see t = see w) :
    (policy worlds menu same good).eval p = true ↔
      enough worlds menu (fun t a => (good t a).eval p) see := by
  have impl (P Q : Prop) : (¬P ∨ Q) ↔ (P → Q) := by grind
  simp [policy, Expr.eval, enough, Expr.eval_any_map menu, ← Bool.not_eq_true, view, impl]
end

structure Case where
  facts : List Parameter
  reports : List Atom
  good : List Atom
  deriving DecidableEq, Hashable

structure Problem where
  parameters : List Parameter
  menu : List Atom
  cases : List Case
  available : List String := []

structure Row where
  signal : List Atom
  actions : List Atom
  obstruction : List Case := []

private def relation (m : Model) (name : String) : Except String (List Atom) := do
  let xs := m.outputs.filter (·.name == name)
  if xs.isEmpty then throw s!"unknown output relation {name}"
  return xs

/-- Reports are derived relations. They can disclose exactly the features
    that an office may use without disclosing the underlying evidence. -/
def prepare (m : Model) (action : String) (reports : List String) : Except String Problem := do
  let menu ← relation m action
  let signals := (← reports.eraseDups.mapM (relation m)).flatten
  let (ps,cases) ← m.enumerate ((menu ++ signals).map Wire.cell) fun on state =>
    let holds := fun a => state (.cell a)
    Case.mk on (signals.filter holds) (menu.filter holds)
  return ⟨ps,menu,cases,reports.eraseDups⟩

private def groups (p : Problem) (useReport : String → Bool) :=
  p.cases.foldl (fun (acc : Std.HashMap (List Atom) (List Case)) c =>
    let s := c.reports.filter fun a => useReport a.name
    acc.insert s (c :: acc.getD s [])) ∅

private def safe (menu : List Atom) (cs : List Case) :=
  menu.filter fun a => cs.all (·.good.contains a)

/-- Start with an impossible observation class. An earlier essential case
    remains essential after later deletions, since safety is downward closed. -/
private def obstruction (menu : List Atom) (cs : List Case) := Id.run do
  let candidates := (menu.filterMap fun a => cs.find? fun c => !c.good.contains a).eraseDups
  let mut core := candidates
  for c in candidates do
    let small := core.erase c
    if (safe menu small).isEmpty then core := small
  return core

def Problem.plan (p : Problem) : List Row :=
  let rows := (groups p (fun _ => true)).toList.map fun (s,cs) =>
    let actions := safe p.menu cs
    Row.mk s actions (if actions.isEmpty then obstruction p.menu cs else [])
  rows.mergeSort fun a b => toString a.signal ≤ toString b.signal

/-- A condition on the supplied menu of disclosures, including redundant
    and alternative ways to reveal a sufficient distinction. -/
def Problem.disclosures (p : Problem) (names : List String) : Except String (Decision String) := do
  let names := names.eraseDups
  if names.length + p.parameters.length > Decision.maxParameters then throw s!"report and case enumeration limit is {Decision.maxParameters} bits"
  return Decision.tabulate (fun selected =>
    (groups p selected).toList.all fun (_,cs) => !(safe p.menu cs).isEmpty) names (fun _ => false)

/-- A report returns the complete list of its true tuples. An empty
    reply is information. A leaf offers all actions safe on that path. -/
inductive Inquiry where
  | act (actions : List Atom)
  | ask (report : String) (branches : List (List Atom × Inquiry))

/-- The interpreter receives only the answers it requests. The checking
    budget also rules out a request after the claimed maximum depth. -/
def Inquiry.run (permitted : List String) (reply : String → List Atom) :
    Nat → Inquiry → Option (List Atom)
  | _, .act actions => some actions
  | 0, .ask .. => none
  | n+1, .ask name branches => do
    guard (permitted.contains name)
    let next ← branches.lookup (reply name)
    run permitted reply n next

def Problem.valid (p : Problem) (budget : Nat) (tree : Inquiry) : Bool :=
  p.cases.all fun c =>
    let reply := fun name => c.reports.filter (·.name == name)
    match tree.run p.available reply budget with
    | none => false
    | some actions => !actions.isEmpty && actions.all (fun a => p.menu.contains a && c.good.contains a)

/-- A history matters only through the remaining cases and report depth.
    Querying a report already answered can never split those cases. -/
private structure SearchState where
  failed : Std.HashSet (Nat × List Case) := ∅
  states : Nat := 0

private def search (p : Problem) (limit depth : Nat) :
    StateT SearchState Evaluation (Option Inquiry) := do
  let requested := (← get).states + 1
  if requested > limit then throw (.limit .search "inquiry states" requested limit)
  modify fun s => {s with states := requested}
  match depth with
  | 0 =>
    let actions := safe p.menu p.cases
    return if actions.isEmpty then none else some (.act actions)
  | n+1 =>
    let key := (n,p.cases)
    if (← get).failed.contains key then return none
    let actions := safe p.menu p.cases
    unless actions.isEmpty do return some (.act actions)
    for name in p.available do
      let parts := groups p (· == name)
      if parts.size < 2 then continue
      let mut branches := #[]
      for (signal,cs) in parts do
        let some branch ← search {p with cases := cs.reverse} limit n | break
        branches := branches.push (signal,branch)
      if branches.size == parts.size then
        let ordered := branches.toList.mergeSort fun a b => toString a.1 ≤ toString b.1
        return some (.ask name ordered)
    modify fun s => {s with failed := s.failed.insert key}
    return none

def defaultInquiryStates : Nat := 100_000

structure InquiryResult where
  answer : Option (Nat × Inquiry)
  states : Nat

/-- Minimize the worst-case number of reports, assuming unit cost and
    no change to the record when reading a report. Ties follow menu order.
    The full-menu feasibility test can prove impossibility before search.
    Charge every search visit, including leaves and cache hits, across
    all depth attempts. Stop before processing the first excess visit. -/
def Problem.inquireWith (p : Problem) (limit : Nat := defaultInquiryStates) :
    Evaluation InquiryResult := do
  if (groups p p.available.contains).toList.any (fun (_,cs) => (safe p.menu cs).isEmpty) then
    return ⟨none,0⟩
  let mut states := 0
  for depth in [:p.available.length + 1] do
    let (answer,used) ← ((search p limit depth).run {states}).mapError
      (Failure.under s!"inquiry depth {depth}")
    states := used.states
    if let some tree := answer then
      unless p.valid depth tree do throw (.rejected .replay "inquiry failed replay")
      return ⟨some (depth,tree),states⟩
  throw (.incomplete .search "no inquiry found despite a feasible fixed plan")

def Problem.inquire (p : Problem) : Except String (Option (Nat × Inquiry)) :=
  Evaluation.text (p.inquireWith.map InquiryResult.answer)

end Law.Choice
