import Law.BookRun

/-! A ground question about a declared result. Use the same coverage key
    substitution as a negative premise in the book itself. -/
namespace Law.Book
open Law.Rel

/-- A roster query quantifies only over the named relation. The coverage
    proof concerns this relation, not the real-world adequacy of the roster. -/
structure Search where
  roster : String
  test : String
  fixed : Env := []
  deriving Repr, DecidableEq

def Search.body (s : String) : Except String Search := do
  unless (s.splitOn "\"").length % 2 == 1 do throw "unclosed name in roster"
  let head :: bindings := split s " holding "
    | throw "missing roster"
  let [test,roster] := split head " over " | throw "expected a test over a roster"
  let fixed ← bindings.mapM fun b => do
    let [role,x] := split b " = " | throw "expected a fixed role and value"
    return (← name role, ← name x)
  return ⟨← name roster,← name test,fixed⟩

def Search.parse (s : String) : Except String Search := do
  unless s.startsWith "any " do throw "expected any over a roster"
  body (s.dropPrefix "any ").toString

structure SearchResult where
  question : Search
  index : Option Nat
  policy : Coverage.Policy
  total : Coverage.requireTotal policy question.roster "opportunity roster" = .ok ()
  /-- None is a blocked stage. Some [] certifies an empty enumeration. -/
  members : Option (List Candidate)

def SearchResult.answer (r : SearchResult) : Answer :=
  (r.members.map Candidate.any).getD .pending

theorem SearchResult.absent (r : SearchResult) (h : r.answer = .absent) :
    Coverage.requireTotal r.policy r.question.roster "opportunity roster" = .ok () ∧
    ∃ xs, r.members = some xs ∧ ∀ x ∈ xs, x.answer = .absent := by
  refine ⟨r.total, ?_⟩
  cases e : r.members <;> simp [answer,e,Candidate.any_absent] at h ⊢
  exact h

private inductive Stage where
  | initial | register | final
  deriving DecidableEq

private def Plan.result (p : Plan) (name : String) : Except String (Stage × Atom) := do
  if let some sig := (p.program.outputs ++ p.boundaries.flatMap (·.calculation.outputs)).find? (·.name == name) then
    return (.initial,sig)
  if let some sig := (p.middle.toList.flatMap (·.program.outputs)).find? (·.name == name) then
    return (.register,sig)
  if let some sig := (p.last.toList.flatMap (·.program.outputs)).find? (·.name == name) then
    return (.final,sig)
  throw ("unknown result " ++ name)

private def Plan.policy (p : Plan) : Stage → Coverage.Policy
  | .initial => p.coverage
  | .register => p.middle.toList.flatMap Window.coverage
  | .final => p.last.toList.flatMap Final.coverage

private def Plan.checkValues (p : Plan) (sig : Atom) (fixed : Env) : Except String Unit := do
  unless unique (fixed.map Prod.fst) do throw "duplicate fixed role"
  for (role,x) in fixed do
    unless sig.args.contains role do throw ("unknown fixed role " ++ role)
    let domain ← p.program.domain role
    unless ((p.base.frame.domains.lookup domain).getD []).contains x do
      throw s!"{x} outside {domain}"

def Plan.checkTarget (p : Plan) (sig target : Atom) : Except String Unit := do
  unless target.name == sig.name && target.args.length == sig.args.length do
    throw ("wrong arity for " ++ target.name)
  p.checkValues sig (sig.args.zip target.args)

private structure EvidenceRow where
  index : Option Nat
  hits : Option (List Hit)
  shared : List Atom := []

/-- Both kinds of question observe exactly the same stage and reading.
    A register cannot retroactively block a question about its inputs. -/
private def Certified.evidence {catalog} (d : Certified catalog) (stage : Stage)
    (cut : Option Cutoff) : Except String (List EvidenceRow) := do
  let p := d.plan
  if p.middle.isSome && stage == .initial then
    return ← p.rows.zipIdx.mapM fun (row,i) => do
      match p.initial {p.base with fixed := p.base.fixed ++ row.facts} with
      | .error msg => throw s!"Reading {i+1} — {msg}"
      | .ok (hits,_) => return ⟨some (i+1),some hits,[]⟩
  let reports ← p.reports cut
  if stage == .final then
    let (shared,outcomes) ← p.conclusions reports
    return [⟨none,outcomes,shared⟩]
  return reports.zipIdx.map fun (row,i) => ⟨some (i+1),row.results,[]⟩

/-- Per-reading questions for the initial stage share the same checks,
    numbering and answer classification across execution strategies. -/
def Plan.initialAnswers (p : Plan) (target : Atom) (scope : Option Layers.Selection) :
    Except String (List (Option Nat × Answer)) :=
  p.rows.zipIdx.mapM fun (row,i) => do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    match p.initialWith r scope with
    | .error msg => throw s!"Reading {i+1} — {msg}"
    | .ok (hits,_) => return (some (i+1), Answer.classify p.coverage target hits)

/-- The row number is one-based. A final answer has no row number. -/
def Certified.query {catalog} (d : Certified catalog) (target : Atom) (cut : Option Cutoff := none) :
    Except String (List (Option Nat × Answer)) := do
  let (stage,sig) ← d.plan.result target.name
  d.plan.checkTarget sig target
  if stage == .initial then
    if d.plan.middle.isNone && cut.isSome then throw "this document has no register"
    return ← d.plan.initialAnswers target none
  let policy := d.plan.policy stage
  return (← d.evidence stage cut).map fun row =>
    (row.index,(row.hits.map (Answer.classify policy target · row.shared)).getD .pending)

theorem Certified.query_initial {catalog} (d : Certified catalog) {target sig : Atom}
    (found : (d.plan.program.outputs ++ d.plan.boundaries.flatMap (·.calculation.outputs)).find?
      (·.name == target.name) = some sig)
    (checked : d.plan.checkTarget sig target = .ok ()) :
    d.query target = d.plan.initialAnswers target none := by
  simp [query,Plan.result,found,checked,Bind.bind,Except.bind,pure,Except.pure]

def Certified.roster {catalog} (d : Certified catalog) (q : Search) (cut : Option Cutoff := none) :
    Except String (List SearchResult) := do
  let (stage,scope) ← d.plan.result q.roster
  let (testStage,target) ← d.plan.result q.test
  unless stage == testStage do throw "roster and test must be in the same stage"
  unless scope.args == target.args do throw "roster and test need identical ordered roles"
  d.plan.checkValues scope q.fixed
  let policy := d.plan.policy stage
  match h : Coverage.requireTotal policy q.roster "opportunity roster" with
  | .error msg => throw msg
  | .ok () =>
    return (← d.evidence stage cut).map fun row =>
      let members := row.hits.map fun hits =>
        Candidate.collect policy scope q.test q.fixed hits row.shared
      ⟨q,row.index,policy,h,members⟩

/-- Compatibility entry point for existential questions. -/
abbrev Certified.anyOn {catalog} (d : Certified catalog) (q : Search) (cut : Option Cutoff := none) :=
  d.roster q cut

end Law.Book
