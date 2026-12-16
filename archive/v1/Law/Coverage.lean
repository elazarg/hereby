import Law.Interfaces

/-! Some providers certify a relation only on a stated set of keys.
    Track the positive evidence required for negative use through the
    checked program. Missing key coordinates cannot be guessed. -/
namespace Law.Book.Coverage
open Law.Rel

/-- The subject gives the formal slots. A guard uses a subset of them.
    None means a projection lost the key or its coverage relation. -/
structure Requirement where
  subject : Atom
  guard : Option Atom
  deriving Repr, DecidableEq

abbrev Policy := List Requirement

def declarations (deps : List Dependency) : Except String Policy := do
  let mut policy := []
  for dep in deps do
    let outputs := (dep.definitions.flatMap Definition.expand).map Definition.head
    for (target,condition) in dep.coverage do
      let some subject := outputs.find? (·.name == target)
        | throw ("unknown conditional output " ++ target)
      let some gate := outputs.find? (·.name == condition)
        | throw ("unknown coverage relation " ++ condition)
      unless gate.args.all subject.args.contains do throw ("invalid coverage key for " ++ target)
      policy := Requirement.mk subject (some gate) :: policy
  return policy

/-- The very call inserted by the clause compiler also licenses absence.
    Its entire key must survive projection to the protected result. -/
def applicability (defs : Block) (prior : List Atom := []) : Except String Policy := do
  let mut earlier := prior
  let mut policy := []
  for d in defs do
    if let some call := d.gate then
      let some sig := earlier.find? (fun (a : Atom) => a.name == call.relation)
        | throw ("applicability requires an earlier result for " ++ d.head.name)
      let gate ← call.bind sig
      unless gate.args.all d.head.args.contains do
        throw ("applicability key must be visible in " ++ d.head.name)
      policy := Requirement.mk d.head (some gate) :: policy
    earlier := d.head :: earlier
  return policy

def Requirement.instantiate (req : Requirement) (call : Atom) : Option Atom := do
  let gate ← req.guard
  let mapping := req.subject.args.zip call.args
  return {gate with args := ← gate.args.mapM (mapping.lookup ·)}

def describe (links : List Law.Across.Link) (a : Atom) :=
  match links.find? (·.name == a.name) with
  | none => signatureText a
  | some l => modality (some l.scope) ++ signatureText {a with name := l.relation}

/-- All alternative producers have to be settled to license absence.
    Retain the requirement even when a clause has its own positive guard.
    Its failure to fire on an uncovered key still proves no negative fact. -/
def check (p : Program) (initial : Policy) (links : List Law.Across.Link := []) (defs : Block := [])
    (earlier : List Atom := []) : Except String Policy := do
  let initial := initial ++ (← applicability defs earlier)
  if initial.isEmpty then return []
  let mut known := initial
  for out in p.outputs do
    let mut inherited := []
    for r in p.rules.filter (·.result.name == out.name) do
      for test in r.tests do
        let some (mode,a) := test.read? | continue
        for req in known.filter (·.subject.name == a.name) do
          if mode == .aggregate then
            let action := match test with | .aggregate (.count ..) _ => "counting" | _ => "summing"
            throw s!"Under {r.label}, {action} requires unconditional coverage of {a.name}"
          let gate := req.instantiate a
          if mode == .negative then
            let some g := gate
              | throw s!"Under {r.label}, negating {describe links a} needs the full coverage key and its guard in every reading"
            unless r.tests.contains (.ask true g) do
              throw s!"Under {r.label}, negating {describe links a} requires positive coverage by {describe links g}"
          let visible := gate.filter fun g => g.args.all out.args.contains
          inherited := Requirement.mk out visible :: inherited
    -- A step may move a guard to a different key on every iteration.
    -- No fixed set of guards on the final tuple would justify its complement.
    if p.rules.any (fun r => r.result.name == out.name && !(Induction.calls out.name r).isEmpty) &&
        (!inherited.isEmpty || known.any (·.subject.name == out.name)) then
      throw ("induction requires unconditional coverage of " ++ out.name)
    known := (known ++ inherited).eraseDups
  for req in initial do
    if let some gate := req.guard then
      if known.any (·.subject.name == gate.name) then
        throw ("coverage must itself be unconditional: " ++ gate.name)
  return known

/-- Even a negative 'some' needs every reading covered. Rebind the guard
    to the actual formal slots of its own summary, in signature order. -/
def summaries (policy : Policy) (links : List Law.Across.Link) : Policy :=
  links.flatMap fun l =>
    (policy.filter (·.subject.name == l.relation)).map fun req =>
      let gate := req.guard.bind fun g => do
        let summary ← links.find? fun link => link.relation == g.name && link.scope == .every
        return {g with name := summary.name}
      ⟨{req.subject with name := l.name},gate⟩

/-- A consumer that takes a complement without a clause guard has no
    place to check key coverage. Reject that connection conservatively. -/
def requireTotal (policy : Policy) (name purpose : String) : Except String Unit := do
  if policy.any (·.subject.name == name) then
    throw s!"{purpose} requires unconditional coverage of {name}"

end Law.Book.Coverage
