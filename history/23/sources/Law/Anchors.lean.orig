import Law.Layers

/-! Positive evidence for a role survives extraction of a helper only if
    every alternative supplies it. The analysis follows declared argument
    positions through explicit role substitutions. -/
namespace Law.Layers
open Law.Rel Law.Draft

/-- A subset of the formal roles of each previously checked relation. -/
abbrev Anchors := List (String × Names)

def inputs (sigs : List Atom) : Anchors := sigs.map fun a => (a.name,a.args)

private def sources (sigs : List Atom) (known : Anchors) : Guard → Names
  | .literal k _ => [k]
  | .ask true a =>
    let slots := (sigs.find? (·.name == a.name)).map Atom.args |>.getD []
    let guaranteed := (known.lookup a.name).getD []
    (slots.zip a.args).filterMap fun (formal,actual) =>
      if guaranteed.contains formal then some actual else none
  | _ => []

/-- Call after checking the acyclic declarations. Comparisons and negative
    calls can constrain a witness, but cannot supply its origin. -/
def anchors (f : Frame) (p : Program) (initial : Anchors) : Except String Anchors := do
  let mut known := initial
  for out in p.outputs do
    let mut guaranteed := out.args
    for r in p.rules.filter (·.result.name == out.name) do
      let found := r.tests.flatMap (sources (p.inputs ++ p.outputs) known)
      for k in r.projected do
        unless found.contains k || p.singleton f k do
          throw s!"Under {quote r.label}, witness {quote k} needs a singleton domain or positive evidence in every alternative"
      guaranteed := guaranteed.filter found.contains
    known := (out.name,guaranteed) :: known
  return known

end Law.Layers
