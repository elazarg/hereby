import Law.Probes
open Law.Probes

def main : IO Unit := do
  let .ok ts := initial.mapM (fun d => evaluate d [[d.who]])
    | throw (IO.userError "program failed")
  let qs := List.range 6
  let counts := (List.range 7).map (static ts qs)
  let p := problem (qs.erase 3)
  let some opt := p.minimum ts | throw (IO.userError "no strategy")
  unless opt.cost == 3 && counts[3]? == some 5 && counts[4]? == some 7 && counts[5]? == some 8 do
    throw (IO.userError s!"mismatch {counts}")
  for t in ts do
    let steps := if t.answers.head? == some true then [0,1,2] else [0,4,5]
    let found := steps.foldl (fun rs q => p.branch rs q (p.ask q t)) ts
    unless found.map Translation.draft == [t.draft] do throw (IO.userError "adaptive failure")
  IO.println s!"Adaptive {opt.cost} without Noa at 4. Fixed 0–6 distinguish {counts}."
  IO.println (String.intercalate "\n---\n" (ts.map publish))
