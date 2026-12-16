import Law.Relations.Syntax

/-! Role scope, signature checks and recovery of validated programs. -/
namespace Law.Rel
open Draft

def Guard.args : Guard → Names
  | .ask _ a => a.args
  | .aggregate (.count _ _ k) a => a.args.erase k
  | .aggregate (.total lhs _ w k) a =>
    termRoles lhs ++ (a.args.erase w).erase k
  | .literal x _ => [x]
  | .same _ x y | .before _ x y | .within _ x y => [x,y]
  | .numeric c => c.roles

/-- For unit checking, the sum of a column has the unit of one entry.
    This is not a binding of that column in the surrounding rule. -/
def Guard.quantities? : Guard → Option Comparison
  | .numeric c => some c
  | .aggregate (.total lhs op w _) _ => some ⟨lhs,op,[.role 1 w]⟩
  | _ => none

def Rule.vars (r : Rule) := (r.tests.flatMap Guard.args).eraseDups

def Rule.domainOnly (r : Rule) : Names :=
  let anchored := r.tests.flatMap fun t => match t with
    | .ask true a => a.args
    | .literal x _ => [x]
    | _ => []
  r.vars.filter (!anchored.contains ·)

def Rule.hidden (r : Rule) := r.domainOnly.filter (!r.result.args.contains ·)
def Rule.projected (r : Rule) := r.vars.filter (!r.result.args.contains ·)

def Rule.scopeReport (r : Rule) : String :=
  let showNames := fun ks => if (ks : Names).isEmpty then "none" else namesText ks
  quote r.label ++ " — domain only " ++ showNames r.domainOnly ++
    " · omitted from result " ++ showNames r.projected ++
    " · requires singleton " ++ showNames r.hidden

def unique (xs : Names) := xs.eraseDups == xs

def Program.domain (p : Program) (r : String) : Except String String :=
  needSome s!"unknown role {quote r}" (p.roles.lookup r)

/-- Constants name their unit. A comparison cannot create a witness or
    disguise a role of another sort by multiplying it by zero. -/
def Program.quantityDomain (p : Program) (c : Comparison) : Except String String := do
  if c.left.isEmpty || c.right.isEmpty then throw "empty quantity expression"
  let x :: _ := c.roles | throw "quantity comparison requires a role"
  let d ← p.domain x
  for term in c.terms do
    match term with
    | .role scale y =>
      if scale == 0 then throw "quantity scale must be positive"
      unless (← p.domain y) == d do throw "quantity comparison across domains"
    | .amount _ unit =>
      unless unit == d do throw ("quantity bound requires domain " ++ unit)
  return d

def Program.accept (p : Program) (pol : Policy) (vocab : List Atom) (a : Atom) :
    Except String Unit := do
  let some sig := vocab.find? (·.name == a.name) | throw s!"unknown relation {a.name}"
  unless sig.args.length == a.args.length do throw s!"wrong arity of {a.name}"
  (sig.args.zip a.args).forM fun (expected,actual) => do
    unless (← p.domain actual) == (← p.domain expected) do
      throw s!"{a.name} expects {expected}, got {actual} of another sort"
    if pol == .roles && expected != actual then
      throw s!"{a.name} expects role {expected}, got {actual}"

def Program.checkTest (p : Program) (policy : Policy) (g : Guard) : Except String Unit := do
  if let some c := g.quantities? then discard <| p.quantityDomain c
  match g with
  | .ask _ a => p.accept policy p.inputs a
  | .aggregate m a =>
    p.accept policy p.inputs a
    let some sig := p.inputs.find? (·.name == a.name) | throw "missing aggregate relation"
    unless unique m.columns do throw "weight and index must be distinct columns"
    for k in m.columns do
      unless sig.args.count k == 1 && a.args.count k == 1 &&
          sig.args.idxOf k == a.args.idxOf k do
        let msg := match m with
          | .count .. => "count one declared column"
          | .total .. => "sum over two declared columns"
        throw s!"{msg} of {a.name} without rebinding {k}"
  | .same _ x y =>
    unless (← p.domain x) == (← p.domain y) do throw "equality across sorts"
  | .literal x _ => discard <| p.domain x
  | .numeric _ => pure ()
  | .before _ x y | .within _ x y =>
    discard <| p.domain x
    discard <| p.domain y

def Program.checkRule (p : Program) (policy : Policy) (r : Rule) : Except String Unit := do
  if r.tests.isEmpty then throw s!"empty premise list under {r.label}"
  r.tests.forM (p.checkTest policy)
  p.accept policy p.outputs r.result
  for k in r.result.args do
    unless r.vars.contains k do throw s!"unbound result role {k} under {r.label}"

private def Program.checkHeader (p : Program) (policy : Policy) : Except String Unit := do
  if p.policy.any (· != policy) then throw "checking policy disagrees with the document"
  unless unique (p.views.map Selection.relation) do throw "duplicate view"
  for v in p.views do
    let some a := p.inputs.find? (·.name == v.relation) | throw "unknown relation in view"
    unless a.args.count v.clock == 1 && a.args.erase v.clock == v.keys do
      throw s!"{v.relation} needs one clock and all other roles as ordered keys"
  if p.rules.isEmpty then throw "no rules"
  unless unique (p.roles.map Prod.fst) && unique ((p.inputs ++ p.outputs).map Atom.name) &&
    unique (p.rules.map Rule.label) do throw "duplicate declaration or rule"
  for a in p.inputs ++ p.outputs do
    if a.args.isEmpty then throw "empty signature"
    for k in a.args do discard <| p.domain k

def Program.validate (p : Program) (policy := Policy.roles) : Except String Unit := do
  p.checkHeader policy
  p.rules.forM (p.checkRule policy)

/-- The input syntax records all role declarations, signatures, guards and
    conclusions. The edition of the parser and checking policy are fixed. -/
structure Document (policy : Policy) where
  body : Program
  valid : body.validate policy = .ok ()
  recovers : parse body.render = .ok body

def publish (policy : Policy) (p : Program) : Except String (Document policy) :=
  match hv : p.validate policy with
  | .error msg => .error msg
  | .ok () => match hr : parse p.render with
    | .error msg => .error msg
    | .ok q =>
      if eq : q = p then .ok ⟨p,hv,eq ▸ hr⟩ else .error "program recovery failed"

def load (text : String) (policy := Policy.roles) : Except String (Document policy) := do
  publish policy (← parse (text.dropSuffix "\n").toString)

theorem injective {a b : Document policy} (h : a.body.render = b.body.render) : a = b := by
  have e := a.recovers
  rw [h, b.recovers] at e
  have bodies := (Except.ok.inj e).symm
  cases a
  cases b
  congr

end Law.Rel
