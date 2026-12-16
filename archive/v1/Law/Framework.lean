import Law.Handoff

/-! One reversible envelope for the rules, a finite choice of findings
    and a register. The sections use the same parsers as the individual
    tools. No executable action or custom host callback is stored. -/
namespace Law.Framework
open Law.Rel Law.Fields Law.Draft

structure Decision where
  label : String
  target : Atom
  allYes : String
  mixed : String
  allNo : String
  deriving Repr, DecidableEq

def Decision.text (d : Decision) := String.intercalate "\n" [
  "Across readings under " ++ quote d.label,
  "  test " ++ d.target.text,
  "  if all " ++ quote d.allYes,
  "  if some but not all " ++ quote d.mixed,
  "  if none " ++ quote d.allNo]

def decision? (s : String) : Except String Decision := do
  let [head,t,a,m,n] := s.splitOn "\n" | throw "expected one test and three dispositions"
  let extract := fun (line pre : String) => do
    let [x,v,""] := line.splitOn "\"" | throw ("expected " ++ pre)
    unless x == pre && validName v do throw ("invalid " ++ pre)
    pure v
  let d := Decision.mk (← extract head "Across readings under ")
    (← needSome "invalid result tuple" (atom? (t.dropPrefix "  test ").toString))
    (← extract a "  if all ") (← extract m "  if some but not all ") (← extract n "  if none ")
  unless unique [d.allYes,d.mixed,d.allNo] && d.text == s do throw "expected distinct dispositions"
  return d

inductive Outcome where
  | unanimous | divided | absent | unresolved
  deriving Repr, DecidableEq

def supported (a : Atom) (r : Law.Register.Report) :=
  (r.results.getD []).any (·.conclusion == a)

/-- An empty family or even one missing evaluation blocks the decision.
    A complete record producing no support is different from either. -/
def classify (a : Atom) (rs : List Law.Register.Report) : Outcome :=
  if Law.Register.blocked rs then .unresolved
  else if rs.all (supported a) then .unanimous
  else if rs.any (supported a) then .divided else .absent

theorem unanimous_iff (a : Atom) (rs : List Law.Register.Report) :
    classify a rs = .unanimous ↔ rs ≠ [] ∧
      (∀ r ∈ rs, r.complete = true) ∧
      ∀ r ∈ rs, ∃ h ∈ r.results.getD [], h.conclusion = a := by
  have eq : classify a rs = .unanimous ↔
      (Law.Register.blocked rs) = false ∧ rs.all (supported a) = true := by
    unfold classify
    split <;> rename_i h
    · simp [h]
    · simp only [Bool.not_eq_true] at h
      rw [h]
      split <;> rename_i e
      · simp [e]
      · simp only [Bool.not_eq_true] at e
        rw [e]
        split <;> simp
  rw [eq]
  simp [Law.Register.blocked,supported,List.all_eq_true,List.any_eq_true,and_assoc]

def Decision.answer (d : Decision) (rs : List Law.Register.Report) : Option String :=
  match classify d.target rs with
  | .unanimous => some d.allYes
  | .divided => some d.mixed
  | .absent => some d.allNo
  | .unresolved => none

structure Source where
  rules : Program
  evidence : File
  window : Law.Handoff.Interface
  decision : Option Decision
  deriving Repr, DecidableEq

def Source.text (s : Source) :=
  s.rules.render ++ "\n\nEvidence\n" ++ s.evidence.text ++
    "\n\nRegister\n" ++ s.window.text ++
      (s.decision.map (fun d => "\n\n" ++ d.text)).getD ""

def decode (input : String) : Except String Source := do
  let [rules,other] := input.splitOn "\n\nEvidence\n" | throw "expected an Evidence section"
  let [fields,spec] := other.splitOn "\n\nRegister\n" | throw "expected a Register section"
  let p ← Law.Rel.parse rules
  unless p.policy == some .roles do throw "a register requires Check roles by name"
  let (raw,decision) ← match spec.splitOn "\n\n" with
    | [w] => pure (w,none)
    | [w,t] => do pure (w,some (← decision? t))
    | _ => throw "unexpected register section"
  return ⟨p,← Law.Fields.decode fields,← Law.Handoff.parse raw,decision⟩

structure Checked where
  source : Source
  port : Law.Handoff.Checked
  recovery : decode source.text = .ok source
  sameProgram : port.core.source.body = source.rules
  sameWindow : Law.Handoff.Interface.mk port.mode port.core.spec = source.window

def load (input : String) : Except String Checked := do
  let src := (input.dropSuffix "\n").toString
  let s ← decode src
  unless s.text == src do throw "noncanonical sections"
  let port ← Law.Handoff.load s.rules.render s.window.text
  let (record,readings) ← Law.Fields.compile s.rules s.evidence
  if let some d := s.decision then
    if s.rules.rules.any (·.label == d.label) then throw "duplicate clause name"
    let p := port.core.downstream.body
    let some rule := p.rules.find? (·.result.name == d.target.name) | throw "expected downstream result"
    unless rule.result.args.length == d.target.args.length do throw "wrong decision arity"
    for (role,x) in rule.result.args.zip d.target.args do
      let domain ← p.domain role
      unless ((record.frame.domains.lookup domain).getD []).contains x do throw s!"unknown value in {domain}"
  unless record.closed.contains s.window.window.anchor do throw "incomplete trigger register"
  let derived := s.window.window.effect.name
  if record.closed.contains derived || (record.fixed ++ (readings.head?.map Reading.facts).getD []).any
      (fun x => x.1.name == derived) then throw "reserved derived relation"
  unless s.rules.scoped record.frame do throw "an omitted role has multiple candidates"
  match h : decode s.text with
  | .error msg => throw msg
  | .ok other =>
    if e : other = s ∧ port.core.source.body = s.rules ∧
        Law.Handoff.Interface.mk port.mode port.core.spec = s.window then
      return ⟨s,port,by rw [e.1] at h; exact h,e.2.1,e.2.2⟩
    else throw "framework recovery failed"

def pack (rules fields window : String) : Except String Checked := do
  let p := (rules.dropSuffix "\n").toString
  let header := Policy.roles.text
  let r := if p.startsWith header then p else header ++ "\n" ++ p
  load (r ++ "\n\nEvidence\n" ++ (fields.dropSuffix "\n").toString ++ "\n\nRegister\n" ++ window)

def Checked.run (d : Checked) (now through : Nat) :=
  Law.Handoff.run d.port d.source.evidence now through

theorem injective {a b : Checked} (same : a.source.text = b.source.text) :
    a.source = b.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

end Law.Framework
