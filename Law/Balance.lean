import Law.Relations

/-! A finite schedule of fixed deductions from one fund. Each listed tuple
    has one price in the declared unit. No implicit overdraft or priority. -/
namespace Law.Balance
open Law.Rel Law.Draft

structure Charge where
  onResult : Atom
  amount : Nat
  deriving Repr, DecidableEq

structure Schedule where
  label : String
  amount : Nat
  unit : String
  items : List Charge
  deriving Repr, DecidableEq

def Schedule.text (s : Schedule) := String.intercalate "\n" <|
  [s!"Under {quote s.label} from {s.amount} {quote s.unit}"] ++
  s.items.map (fun c => s!"  deduct {c.amount} once if {c.onResult.text}") ++
  ["  return the balance"]

def parse (s : String) : Except String Schedule := do
  let hd :: rest := s.splitOn "\n" | throw "missing fund"
  let ["Under ",label,raw,u,""] := hd.splitOn "\"" | throw "invalid fund declaration"
  let amount ← quantity ((raw.dropPrefix " from ").dropSuffix " ").toString
  let mut items := []
  for line in rest.dropLast do
    let cost :: rest := line.splitOn " once if " | throw "expected one fixed deduction"
    let a := String.intercalate " once if " rest
    let n ← quantity (cost.dropPrefix "  deduct ").toString
    items := items ++ [Charge.mk (← needSome "invalid charge trigger" (atom? a)) n]
  let schedule := Schedule.mk label amount u items
  unless validName label && validName u && !items.isEmpty && schedule.text == s do
    throw "invalid schedule"
  unless (items.map Charge.onResult).eraseDups == items.map Charge.onResult do
    throw "duplicate charge trigger"
  return schedule

def Schedule.validate (s : Schedule) (p : Program) (f : Frame) : Except String Unit := do
  for c in s.items do
    let some sig := p.outputs.find? (·.name == c.onResult.name) | throw "unknown charge trigger"
    unless sig.args.length == c.onResult.args.length do throw "wrong charge arity"
    for (role,x) in sig.args.zip c.onResult.args do
      let dom ← p.domain role
      unless ((f.domains.lookup dom).getD []).contains x do throw ("charge argument outside " ++ dom)

structure Statement where
  entries : List Charge
  returned : Nat
  deriving Repr, DecidableEq

def due (s : Schedule) (facts : List Atom) :=
  s.items.map fun c => if facts.contains c.onResult then c else { c with amount := 0 }

def total (entries : List Charge) := (entries.map Charge.amount).sum

def settle (s : Schedule) (facts : List Atom) : Except String Statement :=
  let items := due s facts
  if total items ≤ s.amount then .ok ⟨items, s.amount - total items⟩
  else .error "deductions exceed the fund"

theorem conserved {s : Schedule} {facts : List Atom} {out : Statement}
    (ok : settle s facts = .ok out) : total out.entries + out.returned = s.amount := by
  unfold settle at ok
  dsimp only at ok
  split at ok
  · rename_i h
    cases ok
    exact Nat.add_sub_of_le h
  · contradiction

theorem extensional (s : Schedule) (a b : List Atom)
    (same : ∀ x, x ∈ a ↔ x ∈ b) : settle s a = settle s b := by
  have e : due s a = due s b := by
    unfold due
    apply List.map_congr_left
    intro c _
    simp [same]
  simp only [settle,e]

end Law.Balance
