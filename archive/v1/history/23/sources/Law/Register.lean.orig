import Law.Window

/-! A bounded, two-stage join with an absence test. All the roles of the
    triggering fact form the key. No derivation may feed itself. -/
namespace Law.Register
open Law.Rel Law.Fields Law.Draft Law.Window

structure Spec where
  anchor : String
  first : String
  last : String
  event : String
  clock : String
  mode : Law.Window.Mode
  effect : Atom
  deriving Repr, DecidableEq

def Spec.text (a : Spec) :=
  String.intercalate "\n" [
    "For each " ++ quote a.anchor ++ " from " ++ quote a.first ++ " through " ++ quote a.last,
    "  look for " ++ quote a.event ++ " dated by " ++ quote a.clock ++ " for that same record",
    if a.mode == .atExpiry then "  if absent at expiry" else "  if absent so far",
    "  derive " ++ a.effect.text]

def decode (s : String) : Except String Spec := do
  let [hd,watch,line,tail] := s.splitOn "\n" | throw "expected four lines"
  let ["For each ",a," from ",lo," through ",hi,""] := hd.splitOn "\"" | throw "invalid bounds"
  let ["  look for ",evt," dated by ",clock," for that same record"] := watch.splitOn "\""
    | throw "invalid event"
  let x ← needSome "expected a derived fact" (atom? (tail.dropPrefix "  derive ").toString)
  let r := Spec.mk a lo hi evt clock (if line == "  if absent so far" then .soFar else .atExpiry) x
  unless r.text == s do throw "invalid window document"
  return r

def depends (name : String) (r : Law.Rel.Rule) := r.tests.any fun g => match g with
  | .ask _ a => a.name == name
  | _ => false

structure Checked where
  spec : Spec
  round : decode spec.text = .ok spec
  source : Document .roles
  downstream : Document .roles
  key : Atom

theorem injective {a b : Checked} (h : a.spec.text = b.spec.text) : a.spec = b.spec := by
  have hx := a.round
  rw [h,b.round] at hx
  exact (Except.ok.inj hx).symm

def load (rules spec : String) : Except String Checked := do
  let doc ← Law.Rel.load rules
  let p := doc.body
  let a ← decode (spec.dropSuffix "\n").toString
  if p.views.any (fun v => v.relation == a.anchor || v.relation == a.effect.name) then
    throw "selection cannot redefine a register trigger or its derived absence"
  let some key := p.inputs.find? (·.name == a.anchor) | throw "unknown trigger"
  unless unique key.args && key.args.contains a.first && key.args.contains a.last do
    throw "bounds must be distinct roles in an unambiguous trigger"
  if a.first == a.last then throw "repeated bound"
  p.accept .roles p.inputs a.effect
  unless a.effect.name != a.anchor && a.effect.args.all key.args.contains do
    throw "derived fact must use roles from the trigger and a separate relation"
  let watches := p.rules.filter (·.result.name == a.event)
  if watches.isEmpty then throw "missing event producer"
  for r in watches do
    unless r.tests.contains (.ask true key) && r.result.args.contains a.clock do
      throw s!"{r.label} must require the trigger and report the dated event"
    if depends a.effect.name r then throw "circular use of absence"
  let consumers := p.rules.filter (depends a.effect.name)
  if consumers.isEmpty then throw "no rule uses the derived fact"
  let effects ← publish .roles {p with rules := consumers}
  match h : decode a.text with
  | .ok b =>
    if eq : b = a then return ⟨a,by rw [eq] at h; exact h,doc,effects,key⟩
    else throw "recovery failed"
  | .error msg => throw msg

structure Finding where
  trigger : Atom
  subject : Atom
  first : Nat
  last : Nat
  witnesses : List Nat
  status : Status
  deriving Repr, DecidableEq

structure Report where
  evidence : Reading
  checks : List Finding
  /-- No downstream calculation on a gap. An empty result list is different. -/
  results : Option (List Hit)
  deriving Repr, DecidableEq

/-- Only settled questions license using the absence of downstream results.
    A legacy report may still list positive results during an open period. -/
def settled (checks : List Finding) :=
  checks.all fun x => x.status == .observed || x.status == .applies

def Report.complete (r : Report) := r.results.isSome && settled r.checks

/-- One gate for decisions, including decisions based on a lack of support. -/
def blocked (rs : List Report) := rs.isEmpty || !rs.all (·.complete)

theorem blocked_by_check {rs : List Report} {r : Report} {x : Finding}
    (row : r ∈ rs) (question : x ∈ r.checks)
    (openCheck : x.status ≠ .observed ∧ x.status ≠ .applies) : blocked rs = true := by
  have missing : r.complete = false := by
    simp [Report.complete,settled]
    intro _
    exact ⟨x,question,openCheck⟩
  have h : rs.all (·.complete) = false := List.all_eq_false.mpr ⟨r,row,by simp [missing]⟩
  simp [blocked,h]

/-- Old observation reports can show provisional positive results.
    They must never derive an answer by negating a pending absence. -/
def Checked.canReport (c : Checked) (checks : List Finding) :=
  settled checks || !(c.downstream.body.rules.any fun r =>
    r.tests.any fun g => match g with
    | .ask false a => a.name == c.spec.effect.name
    | _ => false)

private def inspect (c : Checked) (f : Frame) (hits : List Hit) (now through : Nat)
    (a : Atom) : Except String Finding := do
  let env := c.key.args.zip a.args
  let p := c.source.body
  let w := c.spec
  let lo ← moment p f env w.first
  let hi ← moment p f env w.last
  if hi < lo then throw "reversed period"
  let mut times := []
  for h in hits do
    if h.conclusion.name != w.event then continue
    if (← ground h.binding c.key) != a then continue
    let t ← moment p f h.binding w.clock
    if lo ≤ t && t ≤ min now hi then times := times ++ [t]
  return ⟨a,← ground env w.effect,lo,hi,times,assess w.mode lo hi now through times⟩

def run (c : Checked) (file : File) (now through : Nat) : Except String (List Report) := do
  if through > now then throw "cannot certify future coverage"
  let p := c.source.body
  let w := c.spec
  let (r,options) ← compile p file
  unless r.closed.contains w.anchor do throw "require an enumerated trigger register"
  if r.closed.contains w.effect.name then throw "derived relation reserved for the window"
  let producers ← publish .roles {p with rules := p.rules.filter (·.result.name == w.event)}
  options.mapM fun evidence => do
    let record := {r with fixed := r.fixed ++ evidence.facts}
    if record.fixed.any (fun x => x.1.name == w.effect.name) then throw "asserted derived fact"
    let anchors := record.fixed.filterMap fun (x,b) =>
      if b && x.name == w.anchor then some x else none
    let hits ← Law.Rel.run producers r.frame (record.lookup [])
    let checks ← anchors.mapM (inspect c r.frame hits now through)
    if checks.any (·.status == .gap) || !c.canReport checks then return ⟨evidence,checks,none⟩
    let derived := checks.filterMap fun x =>
      if x.status == .applies then some x.subject else none
    let lookup := fun a : Atom =>
      if a.name == w.effect.name then pure (derived.contains a) else record.lookup [] a
    return ⟨evidence,checks,some (← Law.Rel.run c.downstream r.frame lookup)⟩

def study (rules fields spec : String) (now through : Nat) : Except String (List Report) := do
  run (← load rules spec) (← Law.Fields.load fields).file now through

end Law.Register
