import Law.Review
import Lean.Data.Json

/-! Distinguish possible uses of an incomplete table from a demonstrated
    change in an answer. Inspection works on drafts. Reopening a row must
    run both books and replay any disagreement. -/
namespace Law.Evidence

structure Inventory where
  name : String
  signature : String
  policy : String
  yes : Nat
  no : Nat
  varying : Nat
  omitted : Nat
  examples : List String
  deriving Lean.ToJson

structure Roster where
  name : String
  carrier : String
  values : List String
  deriving Lean.ToJson

structure Boundary where
  under : String
  kind : String
  expression : String
  sorts : List String := []
  inputs : List String := []
  deriving Lean.ToJson

structure Audit where
  tables : List Inventory
  rosters : List Roster
  boundaries : List Boundary
  deriving Lean.ToJson

private def table (b : Book) (facts : Std.HashMap Atom (Expr Parameter)) (i : Input) :
    Except String Inventory := do
  let mut yes := 0
  let mut no := 0
  let mut varying := 0
  let mut omitted := 0
  let mut examples := #[]
  for a in ← b.inputRows i do
    match facts[a]? with
    | some (.lit true) => yes := yes + 1
    | some (.lit false) => no := no + 1
    | some _ => varying := varying + 1
    | none =>
      omitted := omitted + 1
      if examples.size < 3 then examples := examples.push a.text
  let policy := match i.mode with
    | .required => "required"
    | .closed => "closed"
    | .openRows => "open"
  return ⟨i.name, Text.inputText i,policy,yes,no,varying,omitted,examples.toList⟩

/-- Syntactic dependencies include every clause, also inactive ones. -/
private def closure (graph : Std.HashMap String (List String)) (start : List String) :
    Std.HashSet String := Id.run do
  let mut todo := start
  let mut seen := ∅
  repeat
    let k :: rest := todo | break
    todo := rest
    if seen.contains k then continue
    seen := seen.insert k
    todo := graph.getD k [] ++ todo
  return seen

private def rangeUse (label kind : String) (xs : Binding) : Boundary :=
  {under := label,kind,expression := Text.rolesText xs,sorts := xs.map Prod.snd}

mutual
private def scan (label : String) : Formula → List Boundary
  | .neg q =>
    {under := label,kind := "negation",expression := Text.formulaText (.neg q),
     inputs := q.references} :: scan label q
  | .and x y | .or x y => scan label x ++ scan label y
  | .quantify all x s q =>
    rangeUse label (if all then "every" else "some") [(x,s)] :: scan label q
  | .compare _ x y => amounts label x ++ amounts label y
  | .across all xs q reports =>
    let calls := (xs.map Text.callsText).getD "record"
    let view := if reports.isEmpty then "" else " matching " ++ Text.alignmentText reports
    {under := label,kind := if all then "across every" else "across some",
     expression := calls ++ view,inputs := (Formula.across all xs q reports).references} :: scan label q
  | _ => []

private def amounts (label : String) : Quantity → List Boundary
  | .count x s q => rangeUse label "count" [(x,s)] :: scan label q
  | .size s => [{under := label,kind := "size",expression := s,sorts := [s]}]
  | .sumOver xs x s q =>
    {rangeUse label "sum (empty = 0)" (xs ++ [(x,s)]) with inputs := q.references} :: scan label q
  | .add x y | .sub x y | .mul x y => amounts label x ++ amounts label y
  | _ => []
end

/-- Count facts before default completion. Keep all assumptions, even if
    they restrict inputs outside the dependencies of the chosen result. -/
def audit (b : Book) (root : Option String := none) : Except String Audit := do
  discard <| b.elaborate
  let facts := Std.HashMap.ofList b.evidence
  unless facts.size == b.evidence.length do throw "duplicate evidence"
  let graph := Std.HashMap.ofList (b.relations.map fun r => (r.name,r.references))
  for name in root do discard <| b.signature name
  let names := b.inputs.map Input.name ++ b.relations.map Relation.name
  let used := closure graph ((root.map (fun n => [n])).getD names ++
    b.assumptions.flatMap Formula.references)
  let inputs := b.inputs.filter (used.contains ·.name)
  Evaluation.text (Estimate.checkInputs b inputs)
  let tables ← inputs.mapM (table b facts)
  let rs := b.relations.filter (used.contains ·.name)
  let mut notices := #[]
  for (p,i) in b.assumptions.zipIdx do
    let label := s!"assumption {i+1}"
    notices := notices.push {under := label,kind := "requires",expression := Text.formulaText p,
                              inputs := p.references}
    notices := notices ++ (scan label p).toArray
  for r in rs do
    for gate in r.coverage do
      notices := notices.push {under := r.name,kind := "coverage",expression := Text.callText gate,
                                inputs := [gate.name]}
    for c in r.clauses do
      unless c.witnesses.isEmpty do notices := notices.push (rangeUse c.label "witness" c.witnesses)
      notices := notices ++ (scan c.label c.body).toArray
  let boundaries := notices.toList.map fun (site : Boundary) =>
    let deps := closure graph site.inputs
    {site with inputs := (tables.map Inventory.name).filter deps.contains}
  let sorts := (b.inputs.filter (used.contains ·.name)).flatMap Input.sorts ++
    rs.flatMap (·.roles.map Prod.snd) ++ boundaries.flatMap Boundary.sorts
  let rosters ← sorts.eraseDups.mapM fun t => do return Roster.mk t (b.carrier t) (← b.domain t)
  return ⟨tables,rosters,boundaries⟩

def Audit.render (a : Audit) : String := Id.run do
  let mut lines := #["Input tables · before applying defaults"]
  for i in a.tables do
    let policy := match i.policy with
      | "closed" => "default to no"
      | "open" => "await a finding"
      | _ => "required if read"
    let tail := if i.omitted == 0 then "" else
      s!" · {i.omitted} unlisted ({policy}) · e.g. {i.examples.headD ""}"
    lines := lines.push s!"  {i.signature} {i.policy} · {i.yes} yes, {i.no} no, {i.varying} varying{tail}"
  for s in a.rosters do
    let name := if s.name == s.carrier then s.name else s.name ++ " on " ++ s.carrier
    lines := lines.push s!"  {name} [{s.values.length}]  {String.intercalate ", " s.values}"
  unless a.boundaries.isEmpty do
    lines := lines.push "Structural uses · includes inactive branches"
  for s in a.boundaries do
    let atRisk := a.tables.filter fun t =>
      s.inputs.contains t.name && t.omitted != 0 && t.policy == "closed"
    let note := if atRisk.isEmpty then "" else
      " · defaults in " ++ String.intercalate ", " (atRisk.map Inventory.name)
    lines := lines.push s!"  {s.under} · {s.kind}  {s.expression}{note}"
  return String.intercalate "\n" lines.toList

/-- Reconsider settled cells together. A pending key is distinct from every
    named finding, and all reads of the same input use that one key.
    Never split an existing correlation or complete a missing required row. -/
def reopen (b : Book) (target : Atom) (cells : List Atom) : Except String Review.Report := do
  if cells.isEmpty || !cells.Nodup then throw "select distinct input cells"
  let original ← b.buildFor [target]
  let rows := Std.HashMap.ofList (← b.record)
  for a in cells do
    let some e := rows[a]? | throw s!"no input value for {a}"
    unless e matches .lit _ do throw s!"{a} is already unsettled or computed"
  let remaining := b.evidence.filter (!cells.contains ·.1)
  let opened := cells.map fun a => (a,Expr.var (Parameter.pending a))
  let proposed ← {b with evidence := opened ++ remaining}.buildFor [target]
  Review.review original proposed target.name

end Law.Evidence
