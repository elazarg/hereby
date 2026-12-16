import Law.Layers
import Law.Balance
import Law.Columns

/-! A finite list of separate readings. First project to the tuples of interest
    within each reading. The next program has the summaries plus the shared domains and dates. -/
namespace Law.Across
open Law.Rel Law.Draft Law.Register

inductive Scope where
  | every | some | majority
  deriving Repr, DecidableEq

structure Link where
  relation : String
  scope : Scope
  name : String
  deriving Repr, DecidableEq

def Scope.wording : Scope → String
  | .every => " in every reading as "
  | .some => " in at least one reading as "
  | .majority => " in more than half of the listed readings as "

def Link.text (l : Link) :=
  "Keep " ++ quote l.relation ++
  l.scope.wording ++ quote l.name

def parseLink (s : String) : Except String Link := do
  let ["Keep ",rel,how,name,""] := s.splitOn "\"" | throw "missing source or destination"
  let some scope := [Scope.every,.some,.majority].find? (·.wording == how) | throw "invalid scope"
  let l := Link.mk rel scope name
  unless validName rel && validName name && l.text == s do throw "invalid scope"
  return l

/-- Count the supplied rows. The number of proofs within a row is irrelevant. -/
def votes (a : Atom) (rs : List Report) := rs.countP (Law.Framework.supported a)

def accepts (s : Scope) (a : Atom) (rs : List Report) : Bool :=
  if s == .majority then
    !blocked rs && decide (rs.length < 2 * votes a rs)
  else match Law.Framework.classify a rs with
  | .unanimous => true
  | .divided => s == .some
  | _ => false

theorem every_iff (a : Atom) (rs : List Report) :
    accepts .every a rs = true ↔ rs ≠ [] ∧
      (∀ r ∈ rs, r.complete = true) ∧
      ∀ r ∈ rs, ∃ h ∈ r.results.getD [], h.conclusion = a := by
  rw [← Law.Framework.unanimous_iff]
  simp only [accepts, show (Scope.every == Scope.majority) = false by decide, Bool.false_eq_true, ↓reduceIte]
  cases Law.Framework.classify a rs <;> decide

theorem majority_iff (a : Atom) (rs : List Report) :
    accepts .majority a rs = true ↔ rs ≠ [] ∧
      (∀ r ∈ rs, r.complete = true) ∧
      rs.length < 2 * (rs.filter (Law.Framework.supported a)).length := by
  simp [accepts, blocked, votes, List.countP_eq_length_filter, List.all_eq_true, and_assoc]

theorem duplicate_witnesses (a : Atom) (r : Report) (hs : List Hit) (rs : List Report) :
    votes a ({r with results := some (hs ++ hs)} :: rs) =
      votes a ({r with results := some hs} :: rs) := by
  simp [votes,List.countP_cons,Law.Framework.supported]

/-- At the narrowest strict majority, listing one more adverse account
    ties the count. This says nothing about the probability of that account. -/
theorem one_more_no (a : Atom) (rs : List Report) (r : Report)
    (margin : 2 * votes a rs = rs.length + 1)
    (no : Law.Framework.supported a r = false) :
    accepts .majority a (r :: rs) = false := by
  have same : votes a (r :: rs) = votes a rs := by simp [votes,no]
  simp [accepts,same,margin]

/-- Fail closed before evaluating *any* consumer, including negative guards.
    Lower an empty set of successful derivations to false only after this check. -/
def carry (links : List Link) (rs : List Report) : Except String (List Atom) := do
  if Law.Register.blocked rs then throw "incomplete family of readings"
  let candidates := Law.Layers.tuples (rs.flatMap (·.results.getD []))
  return links.flatMap fun l => candidates.filterMap fun a =>
    if a.name == l.relation && accepts l.scope a rs then some {a with name := l.name} else none

structure Reading where
  name : String
  facts : List (Atom × Bool)
  deriving Repr, DecidableEq

def Reading.text (r : Reading) :=
  "Reading " ++ quote r.name ++
    (if r.facts.isEmpty then "" else "\n" ++ ({fixed := r.facts} : Record).text)

def parseReading (s : String) : Except String Reading := do
  let hd :: lines := s.splitOn "\n" | throw "missing reading"
  let ["Reading ",name,""] := hd.splitOn "\"" | throw "expected a reading name"
  let facts ← if lines.isEmpty then pure [] else do
    let r ← readRecord (String.intercalate "\n" lines)
    pure r.fixed
  let r := Reading.mk name facts
  unless validName name && r.text == s do throw "a reading can only add Yes or No entries"
  return r

def header := "Across readings, using the shared domains and dates"

structure Post where
  links : List Link
  finalRules : Program
  schedule : Option Law.Balance.Schedule
  deriving Repr, DecidableEq

def Post.text (s : Post) :=
  header ++ "\n" ++ String.intercalate "\n" (s.links.map Link.text) ++
  "\n" ++ s.finalRules.render ++ (s.schedule.map (fun a => "\n\n" ++ a.text)).getD ""

structure Source where
  varying : Names
  singles : List Law.Columns.Single
  localRules : Program
  post : Post
  base : Record
  rows : List Reading
  deriving Repr, DecidableEq

def Source.text (s : Source) := String.intercalate "\n\n" <|
  [String.intercalate "\n" (["For each reading, derive results in declaration order",
    "Only these findings may vary between readings " ++ namesText s.varying] ++
    s.singles.map Law.Columns.Single.text ++ [s.localRules.render]),
   s.post.text] ++
  ["Shared evidence\n" ++ s.base.text] ++ s.rows.map Reading.text

def parsePost (s : String) : Except String Post := do
  let post :: tail := s.splitOn "\n\n" | throw "expected final rules"
  let schedule ← match tail with
    | [] => pure none
    | [item] => some <$> Law.Balance.parse item
    | _ => throw "expected at most one fund"
  let lines := (post.dropPrefix (header ++ "\n")).toString.splitOn "\n"
  let links ← (lines.takeWhile (·.startsWith "Keep ")).mapM parseLink
  let b ← Law.Rel.parse (String.intercalate "\n" (lines.drop links.length))
  unless b.policy.isNone && b.roles.isEmpty && b.inputs.isEmpty && b.views.isEmpty do
    throw "the final rules can only read declared summaries"
  let body := Post.mk links b schedule
  unless body.text == s do throw "noncanonical summary rules"
  return body

def decode (s : String) : Except String Source := do
  let [program,record] := s.splitOn "\n\nShared evidence\n" | throw "expected shared evidence"
  let base :: rest := record.splitOn "\n\n" | throw "expected readings"
  let part :: post := program.splitOn "\n\n" | throw "expected two programs"
  let _ :: line :: front := part.splitOn "\n" | throw "expected a variation policy"
  let varying ← needSome "expected a variation policy"
    (names? (line.dropPrefix "Only these findings may vary between readings ").toString)
  let singles ← (front.takeWhile (·.startsWith "Require ")).mapM Law.Columns.parse
  let a ← Law.Rel.parse (String.intercalate "\n" (front.drop singles.length))
  let body ← parsePost (String.intercalate "\n\n" post)
  let src := Source.mk varying singles a body (← readRecord base) (← rest.mapM parseReading)
  unless src.text == s do throw "noncanonical text"
  return src

/-- The second program has only public, typed inputs. Relation names may
    change, while the entire ordered list of roles crosses the boundary. -/
def downstream (p : Program) (links : List Link) (q : Program) : Except String Program := do
  unless !links.isEmpty && unique (links.map Link.name) do throw "need distinct summary names"
  let inputs ← links.mapM fun l => do
    let some a := p.outputs.find? (·.name == l.relation) | throw ("unknown result " ++ l.relation)
    return { a with name := l.name }
  unless unique ((p.inputs ++ p.outputs ++ inputs ++ q.outputs).map Atom.name) do
    throw "a summary or result shadows another relation"
  return { q with policy := some .roles, roles := p.roles, inputs }

def Post.plan (post : Post) (p : Program) (frame : Frame) : Except String Law.Layers.Plan := do
  let q ← downstream p post.links post.finalRules
  let last ← Law.Layers.compile q
  unless unique (p.rules.map Rule.label ++ q.rules.map Rule.label ++
      post.schedule.toList.map Law.Balance.Schedule.label) do throw "duplicate clause name"
  if let some fund := post.schedule then fund.validate q frame
  return last

structure Plans where
  first : Law.Layers.Plan
  last : Law.Layers.Plan

def compile (s : Source) : Except String Plans := do
  if s.rows.isEmpty || !unique (s.rows.map Reading.name) then throw "require distinct, nonempty readings"
  if !s.base.disputed.isEmpty || !s.base.limits.isEmpty then throw "enumerate complete readings"
  unless unique s.varying && s.varying.all (fun name => s.localRules.inputs.any (·.name == name)) do
    throw "list distinct input names for variation"
  unless s.singles.eraseDups == s.singles do throw "duplicate requirement"
  let first ← Law.Layers.compile s.localRules
  let last ← s.post.plan s.localRules s.base.frame
  for r in s.rows do
    let record := {s.base with fixed := s.base.fixed ++ r.facts}
    unless r.facts.all (fun (a,_) => s.varying.contains a.name) do
      throw ("Reading " ++ quote r.name ++ " — cannot change a shared finding")
    match record.check s.localRules with
    | .error msg => throw ("Reading " ++ quote r.name ++ " — " ++ msg)
    | .ok _ => pure ()
    for q in s.singles do
      match q.check s.localRules record with
      | .ok _ => pure ()
      | .error msg => throw ("Reading " ++ quote r.name ++ " — " ++ msg)
  return ⟨first,last⟩

structure Checked where
  source : Source
  plans : Plans
  recovery : decode source.text = .ok source
  compiled : compile source = .ok plans

def load (input : String) : Except String Checked := do
  let s ← decode (input.dropSuffix "\n").toString
  match h : decode s.text with
  | .error e => throw e
  | .ok other =>
    if eq : other = s then
      match c : compile s with
      | .error e => throw e
      | .ok plans => return ⟨s,plans,by rw [eq] at h; exact h,c⟩
    else throw "recovery failed"

theorem injective {a b : Checked} (same : a.source.text = b.source.text) :
    a.source = b.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

structure Trace where
  reports : List Report
  shared : List Atom
  finalHits : List Hit
  statement : Option Law.Balance.Statement
  deriving Repr, DecidableEq

def decideFrom (plan : Law.Layers.Plan) (frame : Frame)
    (fund : Option Law.Balance.Schedule) (shared : List Atom) :
    Except String (List Hit × Option Law.Balance.Statement) := do
  let hits ← plan.run frame fun a => pure (shared.contains a)
  let out ← fund.mapM (Law.Balance.settle · (Law.Layers.tuples hits))
  return (hits,out)

/-- The trace can distinguish different witnesses. The operative output
    depends only on tuple membership for a fixed public frame and plan. -/
theorem summary_suffices (plan : Law.Layers.Plan) (frame : Frame)
    (fund : Option Law.Balance.Schedule) (xs ys : List Atom)
    (h : ∀ a, a ∈ xs ↔ a ∈ ys) :
    decideFrom plan frame fund xs = decideFrom plan frame fund ys := by
  have same : (fun a => (pure (xs.contains a) : Except String Bool)) =
      (fun a => (pure (ys.contains a) : Except String Bool)) := by
    funext a
    have e : xs.contains a = ys.contains a := by
      apply Bool.eq_iff_iff.mpr
      simpa using h a
    rw [e]
  unfold decideFrom
  rw [same]

def finish (plan : Law.Layers.Plan) (links : List Link) (frame : Frame)
    (fund : Option Law.Balance.Schedule) (reports : List Report) : Except String Trace := do
  let shared ← carry links reports
  let (hits,out) ← decideFrom plan frame fund shared
  return ⟨reports,shared,hits,out⟩

def Checked.run (doc : Checked) : Except String Trace := do
  let s := doc.source
  let rs ← s.rows.mapM fun r => do
    let record := {s.base with fixed := s.base.fixed ++ r.facts}
    let hits ← match doc.plans.first.run record.frame (record.lookup []) with
      | .ok hs => pure hs
      | .error msg => throw ("Reading " ++ quote r.name ++ " — " ++ msg)
    return Report.mk ⟨[(r.name,[])],r.facts⟩ [] (some hits)
  finish doc.plans.last s.post.links s.base.frame s.post.schedule rs

/-- Alternative first stage. Keep the register language, including the
    field generator and coverage checks, then reuse the same second stage. -/
def attachedText (base : Law.Framework.Source) (post : Post) :=
  base.text ++ "\n\n" ++ post.text

def splitAttached (src : String) : Except String (String × Post) := do
  let [first,rest] := src.splitOn ("\n\n" ++ header ++ "\n") | throw "expected a register and final rules"
  return (first,← parsePost (header ++ "\n" ++ rest))

def recoverAttached (s : String) : Except String (Law.Framework.Source × Post) := do
  let (fst,post) ← splitAttached s
  return (← Law.Framework.decode fst,post)

structure Attached where
  base : Law.Framework.Checked
  post : Post
  recovery : recoverAttached (attachedText base.source post) = .ok (base.source,post)

theorem attached_injective {x y : Attached}
    (same : attachedText x.base.source x.post = attachedText y.base.source y.post) :
    (x.base.source,x.post) = (y.base.source,y.post) := by
  have h := x.recovery
  rw [same,y.recovery] at h
  exact (Except.ok.inj h).symm

def Attached.prepare (base : Law.Framework.Checked) (post : Post) :
    Except String (Frame × Law.Layers.Plan) := do
  if post.links.any (·.scope == .majority) then
    throw "list the counted readings explicitly instead of using generated field assignments"
  if base.source.decision.isSome then throw "replace the terminal decision with summary rules"
  let frame := (← readRecord base.source.evidence.base).frame
  let results := base.port.core.downstream.body.rules.map (·.result.name)
  unless post.links.all (results.contains ·.relation) do throw "expected downstream result"
  return (frame,← post.plan base.source.rules frame)

def attach (input : String) : Except String Attached := do
  let src := (input.dropSuffix "\n").toString
  let (first,post) ← splitAttached src
  let base ← Law.Framework.load first
  discard <| Attached.prepare base post
  unless attachedText base.source post == src do throw "noncanonical attached rules"
  match h : recoverAttached (attachedText base.source post) with
  | .ok p =>
    if e : p = (base.source,post) then return ⟨base,post,by rw [e] at h; exact h⟩
    else throw "recovery failed"
  | .error e => throw e

def Attached.run (d : Attached) (now through : Nat) : Except String Trace := do
  let (frame,plan) ← prepare d.base d.post
  finish plan d.post.links frame d.post.schedule (← d.base.run now through)

end Law.Across
