import Law.Book.Syntax

/-! Bind clause arguments and lower book definitions to relational rules. -/
namespace Law.Book
open Law.Rel Law.Draft Law.Across

/-- One substitution does not affect any other substitution in the same call. -/
def Call.bind (c : Call) (sig : Atom) : Except String Atom := do
  if let some a := c.action then
    unless a.atom.args.length == sig.args.length && c.changes.isEmpty do
      throw "incompatible action roles"
    return {sig with args := a.atom.args}
  if (Action.ofAtom? sig).isSome then throw "use the structured action form"
  unless unique (c.changes.map Prod.fst) do throw "repeated formal role"
  for (formal,actual) in c.changes do
    unless sig.args.contains formal do throw (c.relation ++ " has no role " ++ quote formal)
    if formal == actual then throw "omit identity substitutions"
  return {sig with args := sig.args.map fun x => (c.changes.lookup x).getD x}

/-- Resolve calls only from signatures. There is no search for a convenient
    type-compatible argument, and no invented role when a witness is omitted. -/
abbrev Resolve := Call → Except String Atom

def Clause.lower (c : Clause) (head : Atom) (resolve : Resolve) : Except String Rel.Rule := do
  let tests ← c.tests.mapM fun t => do
    match t with
    | .test b call =>
      let ask := Guard.ask b (← resolve call)
      if let some limit := call.alreadyBy then
        let some time := call.action.bind (·.time) | throw "missing event time"
        return [ask,Guard.before true time limit]
      return [ask]
    | .aggregate m call =>
      let a ← resolve call
      if a.name == head.name then throw "cannot aggregate a relation while defining it"
      return [.aggregate m a]
    | .compare g => return [g]
  let r := Rel.Rule.mk c.label tests.flatten head
  unless unique (head.args ++ c.witnesses) do throw "repeated or shadowed role"
  unless r.projected.all c.witnesses.contains && c.witnesses.all r.projected.contains do
    let expected := if r.projected.isEmpty then "none" else namesText r.projected
    throw ("expected witnesses " ++ expected)
  return r

def lower (roles : Env) (inputs : List Atom) (defs : Block)
    (views : List Selection := []) (aliases : List Link := []) : Except String Program := do
  let mut known := inputs
  let mut rules := []
  for d in defs do
    if d.performance.isSome then throw "fulfillment requires a per-reading duty"
    let resolve : Resolve := fun c => do
      let ref ← match c.scope with
        | none => do
          if aliases.any (·.name == c.relation) then throw "missing reading scope"
          pure c.relation
        | some m => do
          let some l := aliases.find? (fun l => l.relation == c.relation && l.scope == m)
            | throw ("invalid reading scope on " ++ quote c.relation)
          pure l.name
      let some sig := (known ++ [d.head]).find? (·.name == ref) | throw ("unknown or unavailable " ++ quote c.relation)
      let bound ← c.bind sig
      for role in bound.args do
        unless (roles.lookup role).isSome do
          throw ("undeclared role " ++ quote role ++ " in " ++ quote c.relation)
      return bound
    let gate := d.gate.toList.map (Condition.test true)
    for clause in d.clauses do
      let guarded := {clause with tests := gate ++ clause.tests}
      match guarded.lower d.head resolve with
      | .ok r => rules := rules ++ [r]
      | .error msg => throw ("Under " ++ quote clause.label ++ " — " ++ msg)
    known := known ++ [d.head]
  return ⟨roles,inputs,defs.map Definition.head,rules,views,some .sorts⟩

end Law.Book
