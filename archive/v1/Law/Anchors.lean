import Law.Layers

/-! Keep alternative sources of evidence until the caller has bound the
    arguments. Two different formal roles can supply the same witness. -/
namespace Law.Layers
open Law.Rel Law.Draft

/-- Each alternative lists the slots supplied by one kind of derivation.
    No derivation ([]) differs from a derivation without evidence ([[]]). -/
abbrev Alternatives := List Names
abbrev Anchors := List (String × Alternatives)

def inputs (sigs : List Atom) : Anchors := sigs.map fun a => (a.name,[a.args])

/-- Keep the minimal sets. A superset can never invalidate a guarantee
    that the smaller set meets, even after substitution or projection. -/
private def includeMinimal (sets : Alternatives) (xs : Names) : Alternatives :=
  if sets.any (·.all xs.contains) then sets
  else xs :: sets.filter fun ys => !xs.all ys.contains

private def sources (sigs : List Atom) (known : Anchors) : Guard → Alternatives
  | .literal k _ => [[k]]
  | .ask true a =>
    let slots := (sigs.find? (·.name == a.name)).map Atom.args |>.getD []
    let mapping := slots.zip a.args
    ((known.lookup a.name).getD [[]]).map fun supplied =>
      mapping.filterMap fun (formal,actual) =>
        if supplied.contains formal then some actual else none
  | _ => [[]]

/-- Conjunction combines evidence. Project only after checking every
    hidden witness on every alternative of this clause. -/
private def clause (p : Program) (f : Frame) (known : Anchors) (r : Rel.Rule) :
    Except String Alternatives := do
  let mut paths : Alternatives := [[]]
  for test in r.tests do
    let choices := sources (p.inputs ++ p.outputs) known test
    let mut next := []
    for path in paths do
      for xs in choices do
        next := includeMinimal next (path ++ xs)
    paths := next
  for k in r.projected do
    unless paths.all (·.contains k) || p.singleton f k do
      throw s!"Under {quote r.label}, witness {quote k} needs a singleton domain or positive evidence in every alternative"
  return paths.map fun xs => r.result.args.filter xs.contains

/-- Iterate from the base clauses. Each strict pass adds a previously
    unseen subset of the output slots. A removed superset stays subsumed.
    One final pass checks the steps on the last discovered alternatives. -/
def anchors (f : Frame) (p : Program) (initial : Anchors) : Except String Anchors := do
  let mut known := initial
  for out in p.outputs do
    let rs := p.rules.filter (·.result.name == out.name)
    let recursive := rs.any fun r => !(Induction.calls out.name r).isEmpty
    let mut sets := []
    for _ in [:(if recursive then 2 ^ out.args.length + 1 else 1)] do
      let before := sets
      for r in rs do
        let paths ← clause p f ((out.name,before) :: known) r
        sets := paths.foldl includeMinimal sets
      if before == sets then break
    known := (out.name,sets) :: known
  return known

end Law.Layers
