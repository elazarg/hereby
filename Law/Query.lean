import Law.BookRun

/-! A ground question about a declared result. Use the same coverage key
    substitution as a negative premise in the book itself. -/
namespace Law.Book
open Law.Rel

inductive Answer where
  | supported (grounds : List Hit)
  | absent
  | uncovered (missing : List (Option Atom))
  | pending
  deriving Repr, DecidableEq

def Coverage.required (policy : Coverage.Policy) (target : Atom) :=
  (policy.filter (·.subject.name == target.name)).map (·.instantiate target)

def Answer.classify (policy : Coverage.Policy) (target : Atom)
    (hits : List Hit) (shared : List Atom := []) : Answer :=
  let grounds := hits.filter (·.conclusion == target)
  if !grounds.isEmpty then .supported grounds else
  let available := shared ++ hits.map Hit.conclusion
  let required := Coverage.required policy target
  let missing := required.filter (fun gate => !(gate.any available.contains))
  if missing.isEmpty then .absent else .uncovered missing

/-- A settled negative answer requires a concrete, supported guard at
    every required key. A lost key cannot meet this condition. -/
theorem Answer.absent_requires_coverage {policy : Coverage.Policy} {target : Atom}
    {hits : List Hit} {shared : List Atom}
    (answer : classify policy target hits shared = .absent)
    (r : Coverage.Requirement) (hr : r ∈ policy) (same : r.subject.name = target.name) :
    ∃ g, r.instantiate target = some g ∧ g ∈ shared ++ hits.map Hit.conclusion := by
  simp only [classify] at answer
  split at answer
  · contradiction
  split at answer
  next h =>
    unfold Coverage.required at h
    have ok := List.filter_eq_nil_iff.mp (List.isEmpty_iff.mp h) (r.instantiate target)
      (List.mem_map.mpr ⟨r,List.mem_filter.mpr ⟨hr,beq_iff_eq.mpr same⟩,rfl⟩)
    cases e : r.instantiate target <;> simp [e] at ok ⊢
    grind
  next => contradiction

/-- A witness settles existence even when another candidate is open.
    Keep all grounds and deduplicate missing keys, never the grounds. -/
def Answer.either : Answer → Answer → Answer
  | .supported xs, .supported ys => .supported (xs ++ ys)
  | .supported xs, _ | _, .supported xs => .supported xs
  | .pending, _ | _, .pending => .pending
  | .uncovered xs, .uncovered ys => .uncovered (xs ++ ys).eraseDups
  | .uncovered xs, _ | _, .uncovered xs => .uncovered xs
  | .absent, .absent => .absent

structure Candidate where
  member : Atom
  membership : List Hit
  target : Atom
  required : List (Option Atom)
  answer : Answer
  deriving Repr, DecidableEq

def Candidate.any (xs : List Candidate) : Answer :=
  xs.foldr (fun x rest => x.answer.either rest) .absent

theorem Candidate.any_absent (xs : List Candidate) :
    Candidate.any xs = .absent ↔ ∀ x ∈ xs, x.answer = .absent := by
  have step (a b : Answer) : a.either b = .absent ↔ a = .absent ∧ b = .absent := by
    cases a <;> cases b <;> simp [Answer.either]
  induction xs with
  | nil => simp [Candidate.any]
  | cons x xs ih =>
    change x.answer.either (Candidate.any xs) = .absent ↔ _
    simp [step,ih]

theorem Candidate.any_supported (xs : List Candidate) :
    (∃ hs, Candidate.any xs = .supported hs) ↔
      ∃ x ∈ xs, ∃ hs, x.answer = .supported hs := by
  have step (a b : Answer) : (∃ hs, a.either b = .supported hs) ↔
      (∃ hs, a = .supported hs) ∨ (∃ hs, b = .supported hs) := by
    cases a <;> cases b <;> simp [Answer.either]
  induction xs with
  | nil => simp [Candidate.any]
  | cons x xs ih =>
    change (∃ hs, x.answer.either (Candidate.any xs) = .supported hs) ↔ _
    simp only [step,ih]
    simp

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
  if let some sig := (p.program.outputs ++ p.step.toList.flatMap Calculation.outputs).find? (·.name == name) then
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

/-- The row number is one-based. A final answer has no row number. -/
def Certified.query {catalog} (d : Certified catalog) (target : Atom) (cut : Option Cutoff := none) :
    Except String (List (Option Nat × Answer)) := do
  let (stage,sig) ← d.plan.result target.name
  d.plan.checkTarget sig target
  let policy := d.plan.policy stage
  return (← d.evidence stage cut).map fun row =>
    (row.index,(row.hits.map (Answer.classify policy target · row.shared)).getD .pending)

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
        (Layers.tuples hits).filterMap fun item => do
          guard (item.name == q.roster && q.fixed.all (scope.args.zip item.args).contains)
          let test := {item with name := q.test}
          return Candidate.mk item (hits.filter (·.conclusion == item)) test
            (Coverage.required policy test) (Answer.classify policy test hits row.shared)
      ⟨q,row.index,policy,h,members⟩

/-- Compatibility entry point for existential questions. -/
abbrev Certified.anyOn {catalog} (d : Certified catalog) (q : Search) (cut : Option Cutoff := none) :=
  d.roster q cut

end Law.Book
