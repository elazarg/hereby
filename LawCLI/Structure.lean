import LawCLI.Load

/-! A printer input for open rule fragments. Reading syntax needs neither
    a roster nor a record. No claims about linking or evaluation are made. -/
namespace Law.CLI.Structure
open Lean (Json toJson)

private def node (tag : String) (xs : List Json) : Json :=
  .arr ((toJson tag :: xs).toArray)

private def term : Term → Json
  | .role x => node "role" [toJson x]
  | .value x => node "value" [toJson x]

private def call (a : Call) : Json := node "call" [toJson a.name, toJson (a.args.map term)]

private def comparison : Comparison → String
  | .lt => "<"
  | .le => "≤"
  | .eq => "="
  | .ge => "≥"
  | .gt => ">"

mutual
private partial def formula : Formula → Json
  | .call a => call a
  | .applies label a => node "applies" [toJson label, call a]
  | .across all sources body reports => node "across"
      [toJson all, toJson (sources.map (·.map call)), formula body,
       toJson (reports.map fun (a,b) => (call a, call b))]
  | .equal x y => node "equal" [term x, term y]
  | .neg q => node "not" [formula q]
  | .and p q => node "and" [formula p, formula q]
  | .or p q => node "or" [formula p, formula q]
  | .quantify all x s q => node (if all then "every" else "some") [toJson x, toJson s, formula q]
  | .compare op p q => node "compare" [toJson (comparison op), quantity p, quantity q]

private partial def quantity : Quantity → Json
  | .scalar t => term t
  | .size s => node "size" [toJson s]
  | .count x s q => node "count" [toJson x, toJson s, formula q]
  | .sumOver xs x s q => node "sum" [toJson xs, toJson (x,s), formula q]
  | .mul p q => node "mul" [quantity p, quantity q]
  | .sub p q => node "sub" [quantity p, quantity q]
  | .measured n s => node "measured" [toJson (toString n), toJson s]
  | .add p q => node "add" [quantity p, quantity q]
end

private def input (i : Input) : Json :=
  let mode := match i.mode with
    | .closed => "closed"
    | .openRows => "open"
    | .required => "required"
  Json.mkObj [("name", toJson i.name), ("roles", toJson i.roles), ("mode", toJson mode)]

private def relation (r : Relation) : Json :=
  let clauses := r.clauses.map fun c => Json.mkObj [
    ("label",toJson c.label), ("witnesses",toJson c.witnesses), ("body",formula c.body)]
  Json.mkObj [("name",toJson r.name), ("roles",toJson r.roles),
    ("coverage",toJson (r.coverage.map call)), ("clauses",toJson clauses)]

-- These are the author's declarations. A fragment may mention a carrier
-- or a relation supplied elsewhere. Keep order, do not infer defaults,
-- and never need a checked model to explain a declared role.
private def sortSpec : SortSpec → Json
  | .kind k => node "kind" [toJson k]
  | .role carrier => node "role" [toJson carrier]
  | .point axis => node "point" [toJson axis]
  | .unit u => node "unit" [toJson u.numerator, toJson u.denominator]

private def types (b : Book) : Json := Json.mkObj [
  ("domains",toJson b.domains),
  ("sorts",toJson (b.sorts.map fun (name,spec) => (name,sortSpec spec))),
  ("categories",toJson b.categories)]

-- Keep origin metadata identical for a parsed fragment and an inspection.
-- The line keys belong to the canonical source, not the files it came from.
def origins (assembly : Compose.Assembly) : Except String (List (String × Json)) := do
  let source ← Text.sourceLines assembly.book
  let concepts := assembly.instances.map fun i =>
    let tests := (i.contract.getD {}).relations.filter (!·.clauses.isEmpty)
    Json.mkObj <| [("identity",toJson i.template.identity),
      ("name",toJson i.mapping.aliasName),("sorts",toJson i.mapping.sorts),
      ("inputs",toJson i.mapping.inputs),("context",toJson i.context),
      ("exports",toJson (i.rules.relations.map Relation.name)),
      ("properties",toJson (tests.map Relation.name))] ++
      if i.mapping.fields.isEmpty then [] else [("fields", toJson i.mapping.fields)]
  return [("concepts",toJson concepts),("source",toJson source),("origins",toJson assembly.origins)]

def document (b : Book) (extra : List (String × Json) := []) : Except String Json := do
  let declarations ← Text.write {b with relations := [], assumptions := [], inputs := []}
  return Json.mkObj ([("format",toJson "hereby.structure/1"),
    ("declarations",toJson declarations), ("types",types b), ("inputs",toJson (b.inputs.map input)),
    ("assumptions",toJson (b.assumptions.map formula)), ("relations",toJson (b.relations.map relation))] ++ extra)

end Law.CLI.Structure
