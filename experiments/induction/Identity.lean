import Law.Hebrew
import Lean.Data.Json

/-! Test one changed input tuple at a time. Recheck the entire document so a
    duplicate key or invalid balance cannot masquerade as a negative answer. -/
open Law.Book Law.Rel Lean

private def result (d : Checked) : Except String Json := do
  let [r] := (← d.run).reports | throw "expected one reading"
  let some hits := r.results | throw "unsettled"
  return toJson ((Law.Layers.tuples hits).map fun a => a.name :: a.args)

private def change (d : Checked) (r : Law.Across.Reading) (old replacement : Atom) :
    Except String Json := do
  let update := fun (xs : List (Atom × Bool)) => xs.map fun (a,b) =>
    (if a == old then replacement else a, b)
  let base := {d.plan.base with fixed := update d.plan.base.fixed}
  let src := {d.source with evidence := ⟨base.text,[]⟩,
                            readings := [{r with facts := update r.facts}]}
  result (← src.check)

private def outcome : Except String Json → Json
  | .ok j => j
  | .error e => Json.mkObj [("rejected",toJson e)]

private def inspectPairs (d : Checked) : Except String Json := do
  unless d.source.evidence.fields.isEmpty && !d.source.readings.isEmpty &&
      d.source.register.isNone && d.source.final.isNone do throw "expected independent named cases"
  let mut pairs := #[]
  for sig in d.source.inputs do
    for (x,i) in sig.args.zipIdx do
      for (y,j) in sig.args.zipIdx do
        if i >= j || d.source.roles.lookup x != d.source.roles.lookup y then continue
        let mut same := false
        let mut witness := none
        for r in d.source.readings do
          for (a,yes) in d.plan.base.fixed ++ r.facts do
            if !yes || a.name != sig.name then continue
            let some u := a.args[i]? | throw "short tuple"
            let some v := a.args[j]? | throw "short tuple"
            if u == v then same := true
            else if witness.isNone then witness := some (r,a,u,v)
        let mut fields := [("predicate",toJson sig.name), ("roles",toJson [x,y]), ("equal",toJson same)]
        if let some (r,a,u,v) := witness then
          let test := fun left right =>
            outcome (change d r a {a with args := (a.args.set i left).set j right})
          fields := fields ++ [("case",toJson r.name), ("input",toJson a.args),
            ("original",← change d r a a), ("equalLeft",test u u),
            ("equalRight",test v v), ("swap",test v u)]
        pairs := pairs.push (Json.mkObj fields)
  return Json.arr pairs

def main (files : List String) : IO Unit := do
  for path in files do
    let text ← IO.FS.readFile path
    match Surface.read text >>= inspectPairs with
    | .ok j => IO.println j.compress
    | .error e => throw (IO.userError s!"{path}: {e}")
