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

/-- An argument is guaranteed if every base clause supplies it and every
    step preserves that guarantee. Start with all slots and delete unsupported
    ones. Each strict pass removes a slot. Check witnesses only after settling
    this invariant, including when a step permutes the arguments. -/
def anchors (f : Frame) (p : Program) (initial : Anchors) : Except String Anchors := do
  let mut known := initial
  for out in p.outputs do
    let mut guaranteed := out.args
    let rs := p.rules.filter (·.result.name == out.name)
    let evidence := fun slots (r : Rel.Rule) =>
      r.tests.flatMap (sources (p.inputs ++ p.outputs) ((out.name,slots) :: known))
    if rs.any (fun r => !(Induction.calls out.name r).isEmpty) then
      for _ in [:out.args.length] do
        let next := guaranteed.filter fun k => rs.all fun r => (evidence guaranteed r).contains k
        if next == guaranteed then break
        guaranteed := next
    for r in rs do
      let found := evidence guaranteed r
      for k in r.projected do
        unless found.contains k || p.singleton f k do
          throw s!"Under {quote r.label}, witness {quote k} needs a singleton domain or positive evidence in every alternative"
      guaranteed := guaranteed.filter found.contains
    known := (out.name,guaranteed) :: known
  return known

end Law.Layers
