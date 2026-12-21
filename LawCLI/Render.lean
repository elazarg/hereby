import Law.Choice
import Law.Contrast
import Law.Output

/-! Human-readable reports and the corresponding JSON encodings. -/
namespace Law.CLI.Render

private def binding (xs : List (String × String)) :=
  String.intercalate ", " (xs.map fun (k,v) => k ++ "=" ++ v)

private partial def inquiryText (indent : String) : Choice.Inquiry → List String
  | .act actions => [s!"{indent}choose from {actions}"]
  | .ask name branches =>
    [s!"{indent}ask {name}"] ++ branches.flatMap fun (signal,child) =>
      s!"{indent}  true tuples {signal}" :: inquiryText (indent ++ "    ") child

private partial def inquiryJson : Choice.Inquiry → Lean.Json
  | .act actions => Lean.Json.mkObj [("actions", Lean.toJson (actions.map Atom.text))]
  | .ask name branches =>
    let replies := branches.map fun (signal,child) =>
      Lean.Json.mkObj [("signal", Lean.toJson (signal.map Atom.text)),("then",inquiryJson child)]
    Lean.Json.mkObj [("ask",Lean.toJson name),("branches",Lean.toJson replies)]

def grounds (answer : Answer) (hits : List (Ground × Decision Parameter)) (json : Bool) :
    Except String (List String) := do
  if json then return [← Serialization.text (Output.answerJson answer (some hits))]
  let rows := hits.filterMap fun (g,d) =>
    if d == .result false then none else
      let extra := if g.witnesses.isEmpty then "" else " [" ++ binding g.witnesses ++ "]"
      some s!"  {g.label}{extra}  {d.render}"
  return s!"{answer.target}  {answer.condition.render}" :: rows

def contrast (r : Contrast.Report) (json : Bool) : Except String (List String) := do
  let values := fun (row : Contrast.Row) => r.parameters.map row.on.contains
  if json then
    let rows := r.examples.map fun row => Lean.Json.mkObj
      [("answers",Lean.toJson row.answers),("values",Lean.toJson (values row))]
    return [← Serialization.text (Lean.Json.mkObj [
      ("questions",Lean.toJson (r.questions.map Atom.text)),
      ("parameters",Lean.toJson (r.parameters.map fun p => Lean.Json.mkObj [Output.parameter p])),
      ("vary",Lean.toJson r.options.vary),("without",Lean.toJson r.options.repeal),
      ("examples",Lean.toJson rows)])]
  let columns := String.intercalate " · " (r.questions.map Atom.text)
  let rows := r.examples.map fun row =>
    let answers := String.intercalate " · " (row.answers.map fun b => if b then "yes" else "no")
    let settings := binding ((r.parameters.zip (values row)).map fun (k,v) => (toString k,toString v))
    if settings.isEmpty then answers else answers ++ "  e.g. [" ++ settings ++ "]"
  return ("Possible together · " ++ columns) :: rows

def plan (p : Choice.Problem) (reports : List String) : List String := Id.run do
  let rows := p.plan
  let ok := rows.all (!·.actions.isEmpty)
  let header := if ok then "policy exists" else "no policy"
  let fields := if reports.isEmpty then "no reports" else String.intercalate ", " reports
  let body := rows.flatMap fun row =>
    let signal := if reports.isEmpty then "all cases" else s!"true tuples {row.signal}"
    if row.actions.isEmpty then
      s!"  {signal} → blocked" :: row.obstruction.map fun c =>
        let facts := binding (p.parameters.map fun k => (toString k,toString (c.facts.contains k)))
        s!"    [{facts}] allows {c.good}"
    else [s!"  {signal} → {row.actions}"]
  return s!"{header} ({fields})" :: body

def inquiry (result : Option (Nat × Choice.Inquiry)) (json : Bool) :
    Except String (List String) := do
  let some (depth,tree) := result | return [if json then "null" else "no policy"]
  if json then
    return [← Serialization.text (Lean.Json.mkObj [("maxRequests",Lean.toJson depth),("tree",inquiryJson tree)])]
  let unit := if depth == 1 then "request" else "requests"
  return s!"minimum worst case {depth} {unit}" :: inquiryText "" tree

def comparison (pair : Review.Pair) (a : Atom) : Except String (List String) := do
  let (d,record,example?) ← pair.distinguish a
  let scope := if record.lost == .result false && record.gained == .result false then [] else
    [s!"shared records only · lost {record.lost.render} · gained {record.gained.render}"]
  let scope := pair.binding.findings.map Review.Finding.render ++ scope
  let some w := example? | return scope ++ ["agree on " ++ toString a]
  let setup := binding (w.settings.map fun (k,v) => (toString k, toString v))
  return scope ++ [s!"disagree when {d.render}", s!"[{setup}] gives {w.before} vs {w.after}"]

end Law.CLI.Render
