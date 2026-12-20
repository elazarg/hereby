import LawSearch.Diagram

/-! A scope can be evaluated before choosing a search procedure. Retain
    every ordinary assignment. Only the private questions are replaced
    by shared conditions on the record, under the given provision pins. -/
namespace Law.Diagram
open Law

/-- Emit each reachable decision once. Private registers can never collide
    with a source cell. Explicit replay only copies assignment targets,
    never the read-only parameter ports used to name these registers. -/
private def residual (d : Result) : Except String (Circuit × List (Expr Wire)) := do
  let live := d.reachable d.outputs
  let mut ports : Std.HashMap Nat Wire := ∅
  let mut steps := #[]
  let edge := fun (map : Std.HashMap Nat Wire) k => do
    if k < 2 then return Expr.lit (k == 1)
    let some w := map[k / 2]? | throw "invalid diagram edge"
    return if k % 2 == 0 then Expr.var w else .neg (.var w)
  for (n,i) in d.store.nodes.zipIdx do
    unless live.contains (i+1) do continue
    if n.level < d.offset then throw "unbound report"
    let some p := d.levels[n.level-d.offset]? | throw "missing record parameter"
    let w := Wire.copy i [] (.param p)
    let bit := Expr.var (Wire.param p)
    let value := Expr.any [.all [bit,← edge ports n.high],.all [.neg bit,← edge ports n.low]]
    steps := steps.push (Assignment.mk w value)
    ports := ports.insert (i+1) w
  return (steps.toList,← d.outputs.mapM (edge ports))

/-- Evaluate through the final scope only. Replay of a search result runs
    the original ordinary writes plus these conditions. Use the same
    provision options for compilation and for every subsequent search. -/
def reduceChecked (s : Schedule) (o : Law.Options := {}) (budget : Nat := 100000) :
    Evaluation Model := do
  unless o.hide.isEmpty && o.someOf.isEmpty do throw (Failure.invalid .scope "scope compilation needs unquantified ports")
  let scopes := s.stages.filterMap fun
    | .scope a _ => some (Wire.cell a)
    | _ => none
  if scopes.isEmpty then return ← s.expandChecked
  let tail := s.stages.reverse.dropWhile (· matches .writes ..)
  let d ← interpretChecked {s with stages := tail.reverse} scopes o budget
  let (defs,answers) ← (residual d).mapError (Failure.rejected .diagram)
  unless answers.length == scopes.length do throw (Failure.incomplete .scope "missing scope result")
  let bound := Std.HashMap.ofList (scopes.zip answers)
  let mut code := defs.toArray
  for stage in s.stages do
    match stage with
    | .writes steps => code := code ++ steps.toArray
    | .scope a _ =>
      let some e := bound[Wire.cell a]? | throw (Failure.incomplete .scope "missing scope result")
      code := code.push ⟨.cell a,e⟩
  return ⟨code.toList,s.outputs,s.grounds,s.admissible,s.provisions⟩

def reduce (s : Schedule) (o : Law.Options := {}) (budget : Nat := 100000) :
    Except String Model :=
  text (reduceChecked s o budget)

end Law.Diagram
