import Law.Register

/-! The register's public interface. A producer passes ordinary result tuples.
    An absence may then be kept separate for every trigger or deliberately
    aggregated by existential projection. -/
namespace Law.Handoff
open Law.Rel Law.Register Law.Fields Law.Window

/-- Which shortened keys are safe for *every* possible subset of defaults?
    Q includes every binding a consumer might test, including negative uses. -/
theorem projection_iff {α β : Type} (A Q : α → Prop) (key : α → β) :
    (∀ D : α → Prop, (∀ a, D a → A a) → ∀ q, Q q →
      ((∃ a, D a ∧ key a = key q) ↔ D q)) ↔
    ∀ q, Q q → ∀ a, A a → key a = key q → a = q := by
  constructor
  · intro safe q hq a ha same
    exact (safe (fun x => a = x) (by rintro _ rfl; exact ha) q hq).mp ⟨a,rfl,same⟩
  · intro separate D sub q hq
    constructor
    · rintro ⟨a,h,e⟩
      rwa [← separate q hq a (sub a h) e]
    · exact fun h => ⟨q,h,rfl⟩

inductive Mode where
  | separate | anyTrigger
  deriving DecidableEq, Repr

def Mode.text : Mode → String
  | .separate => "Keep each trigger separate"
  | .anyTrigger => "Derive for the group if any trigger qualifies"

structure Interface where
  mode : Mode
  window : Spec
  deriving DecidableEq, Repr

def Interface.text (i : Interface) := i.mode.text ++ "\n" ++ i.window.text

def parse (s : String) : Except String Interface := do
  let head :: tail := s.splitOn "\n" | throw "missing grouping policy"
  let some m := [Mode.separate,.anyTrigger].find? (·.text == head) | throw "unknown grouping policy"
  return ⟨m,← Law.Register.decode (String.intercalate "\n" tail)⟩

structure Checked where
  core : Law.Register.Checked
  mode : Mode
  round : parse (Interface.text ⟨mode,core.spec⟩) = .ok ⟨mode,core.spec⟩

theorem injective {a b : Checked}
    (same : Interface.text ⟨a.mode,a.core.spec⟩ = Interface.text ⟨b.mode,b.core.spec⟩) :
    Interface.mk a.mode a.core.spec = Interface.mk b.mode b.core.spec := by
  have h := a.round
  rw [same,b.round] at h
  exact (Except.ok.inj h).symm

def load (rules window : String) : Except String Checked := do
  let i ← parse (window.dropSuffix "\n").toString
  let c ← Law.Register.load rules i.window.text
  let some event := c.source.body.outputs.find? (·.name == c.spec.event) | throw "no producer"
  unless event.args == c.key.args ++ [c.spec.clock] do throw "export trigger roles, then event clock"
  if i.mode == .separate && c.key.args != c.spec.effect.args then
    throw "keep all trigger roles in the derived fact"
  let doc := Interface.mk i.mode c.spec
  match h : parse doc.text with
  | .ok x =>
    if eq : x = doc then return ⟨c,i.mode,by rw [eq] at h; exact h⟩
    else throw "changed interface"
  | .error msg => throw msg

/-- Everything used in this phase is available to a separate reader. The
    body, label and variable assignment of the producing rule are absent. -/
def inspect (w : Spec) (key : Atom) (roles : List (String × String)) (f : Frame)
    (events : List Atom) (now through : Nat) (a : Atom) : Except String Law.Register.Finding := do
  let env := key.args.zip a.args
  let time := fun role id => do
    let d ← needSome "missing clock domain" (roles.lookup role)
    needSome "missing time" (f.times.lookup (d,id))
  let lo ← time w.first (← value env w.first)
  let hi ← time w.last (← value env w.last)
  if hi < lo then throw "reversed period"
  let mut times := []
  for e in events do
    if e.name != w.event || e.args.dropLast != a.args then continue
    let id ← needSome "missing occurrence" e.args.getLast?
    let t ← time w.clock id
    if lo ≤ t && t ≤ min now hi then times := times ++ [t]
  return ⟨a,← ground env w.effect,lo,hi,times,assess w.mode lo hi now through times⟩

/-- Inspect a single complete account. Both entry points use the same
    trigger, date and coverage logic. A gap blocks the entire continuation. -/
def scan (w : Spec) (key : Atom) (roles : List (String × String)) (record : Record)
    (events : List Atom) (now through : Nat) : Except String (List Law.Register.Finding × Option (List Atom)) := do
  if through > now then throw "cannot certify future coverage"
  unless record.closed.contains w.anchor do throw "require an enumerated trigger register"
  if record.closed.contains w.effect.name || record.fixed.any (fun x => x.1.name == w.effect.name) then
    throw "derived relation is reserved"
  let anchors := record.fixed.filterMap fun (x,b) =>
    if b && x.name == w.anchor then some x else none
  let checks ← anchors.mapM (inspect w key roles record.frame events now through)
  if checks.any (·.status == .gap) then return (checks,none)
  return (checks,some (checks.filterMap fun x => if x.status == .applies then some x.subject else none))

def run (port : Checked) (file : File) (now through : Nat) : Except String (List Report) := do
  if through > now then throw "cannot certify future coverage"
  let c := port.core
  let w := c.spec
  let p := c.source.body
  let (r,options) ← compile p file
  unless r.closed.contains w.anchor do throw "require an enumerated trigger register"
  if r.closed.contains w.effect.name then throw "derived relation is reserved"
  let producers ← publish .roles {p with rules := p.rules.filter (·.result.name == w.event)}
  options.mapM fun evidence => do
    let record := {r with fixed := r.fixed ++ evidence.facts}
    if record.fixed.any (fun x => x.1.name == w.effect.name) then throw "asserted derived fact"
    let events := ((← Law.Rel.run producers r.frame (record.lookup [])).map Hit.conclusion).eraseDups
    let (checks,derived) ← scan w c.key p.roles record events now through
    let some derived := derived | return ⟨evidence,checks,none⟩
    if !c.canReport checks then return ⟨evidence,checks,none⟩
    let lookup := fun a : Atom =>
      if a.name == w.effect.name then pure (derived.contains a) else record.lookup [] a
    return ⟨evidence,checks,some (← Law.Rel.run c.downstream r.frame lookup)⟩

/-- Backwards compatible single-trigger examples. Reject implicit merging
    or use of a dropped role without a positive trigger guard. -/
def legacy (rules fields spec : String) (now through : Nat) : Except String (List Report) := do
  let c ← Law.Register.load rules spec
  for r in c.downstream.body.rules do
    if r.vars.any (fun x => c.key.args.contains x && !c.spec.effect.args.contains x) &&
        !r.tests.contains (.ask true c.key) then throw "unbound trigger role after projection"
  let rs ← Law.Register.run c (← Law.Fields.load fields).file now through
  for row in rs do
    let subjects := row.checks.map Law.Register.Finding.subject
    if subjects.eraseDups != subjects then throw "ambiguous projected key, declare a grouping policy"
  return rs

def study (rules fields spec : String) (now through : Nat) : Except String (List Report) := do
  if spec.startsWith "For each " then return ← legacy rules fields spec now through
  run (← load rules spec) (← Law.Fields.load fields).file now through

end Law.Handoff
