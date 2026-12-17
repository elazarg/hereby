import Law.Decision

/-! One decision, any number of permitted reports. An action succeeds
    under a signal only if it works in *all* cases with that signal. -/
namespace Law.Choice

section
variable {W A S X : Type}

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
  deriving DecidableEq

structure Problem where
  parameters : List Parameter
  menu : List Atom
  cases : List Case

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
  let query := m.focus ((menu ++ signals).map Wire.cell)
  let ps := query.parameters
  if ps.length > 16 then throw s!"policy needs {ps.length} parameters, enumeration limit is 16"
  let cases := (Decision.settings ps).filterMap fun w => do
    let env := fun p => Options.base {} p || w.contains p
    guard (m.admissible.eval env)
    let run := query.run env
    let holds := fun a => run (.cell a)
    return Case.mk w (signals.filter holds) (menu.filter holds)
  if cases.isEmpty then throw "no admissible world"
  return ⟨ps,menu,cases⟩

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
  if names.length + p.parameters.length > 16 then throw "report and case enumeration limit is 16 bits"
  return Decision.tabulate (fun selected =>
    (groups p selected).toList.all fun (_,cs) => !(safe p.menu cs).isEmpty) names (fun _ => false)

end Law.Choice
