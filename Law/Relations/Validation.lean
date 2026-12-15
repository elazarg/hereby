import Law.Relations.Syntax

/-! Role scope, signature checks and recovery of validated programs. -/
namespace Law.Rel
open Draft

def Guard.args : Guard → Names
  | .ask _ a => a.args
  | .exactly _ k a => a.args.erase k
  | .literal x _ | .bound _ x .. => [x]
  | .same _ x y | .before _ x y | .less x y | .within _ x y => [x,y]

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

def Program.accept (p : Program) (pol : Policy) (vocab : List Atom) (a : Atom) :
    Except String Unit := do
  let some sig := vocab.find? (·.name == a.name) | throw s!"unknown relation {a.name}"
  unless sig.args.length == a.args.length do throw s!"wrong arity of {a.name}"
  for (expected,actual) in sig.args.zip a.args do
    unless (← p.domain actual) == (← p.domain expected) do
      throw s!"{a.name} expects {expected}, got {actual} of another sort"
    if pol == .roles && expected != actual then
      throw s!"{a.name} expects role {expected}, got {actual}"

def Program.validate (p : Program) (policy := Policy.roles) : Except String Unit := do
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
  for r in p.rules do
    if r.tests.isEmpty then throw s!"empty premise list under {r.label}"
    for g in r.tests do
      match g with
      | .ask _ a => p.accept policy p.inputs a
      | .exactly _ k a =>
        p.accept policy p.inputs a
        let some sig := p.inputs.find? (·.name == a.name) | throw "missing count relation"
        unless sig.args.count k == 1 && a.args.count k == 1 &&
            sig.args.idxOf k == a.args.idxOf k do
          throw s!"count one declared column of {a.name} without rebinding {k}"
      | .same _ x y =>
        unless (← p.domain x) == (← p.domain y) do throw "equality across sorts"
      | .literal x _ => discard <| p.domain x
      | .bound _ x _ d =>
        unless (← p.domain x) == d do throw ("quantity bound requires domain " ++ d)
      | .less x y =>
        unless (← p.domain x) == (← p.domain y) do throw "quantity comparison across domains"
      | .before _ x y | .within _ x y =>
        discard <| p.domain x
        discard <| p.domain y
    p.accept policy p.outputs r.result
    for k in r.result.args do
      unless r.vars.contains k do throw s!"unbound result role {k} under {r.label}"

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
