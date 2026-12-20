import Law.Book
import Law.Estimate

/-! Compare preflight with the rows, applications, witnesses, private
    stages and linear gates produced by the ordinary grounder. -/
namespace Tests.Estimate

open Law

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError s!"estimate failure · {what}")

private def get [ToString ε] : Except ε α → IO α
  | .ok x => pure x
  | .error e => throw (IO.userError (toString e))

private def facts (n : Nat) : Book :=
  { domains := [("Person",(List.range n).map toString),("Amount",["1","2"])]
    sorts := [("Buyer",.role "Person")]
    inputs := [.declare "flag" [("p","Buyer")] .openRows,
               .declare "owed" [("p","Buyer"),("a","Amount")] .openRows] }

private def flag (p : String) : Call := ⟨"flag",[.role p]⟩

private def owed (p : String) : Formula := .call ⟨"owed",[.role p,.role "a"]⟩

private def charges (n : Nat) : Book :=
  let seen := flag "q"
  let scope := Formula.across true (some [seen]) (.call seen) [(seen,seen)]
  let buyer := [("p","Buyer")]
  let listed := Clause.mk "Listed" [] (.call (flag "p"))
  let charged := Clause.mk "Charged" [("q","Buyer"),("a","Amount")] (.and (owed "q") scope)
  let report := Clause.mk "Report" [] (.applies "Charged" ⟨"base",[.role "p"]⟩)
  {facts n with
    relations := [⟨"base",buyer,[listed,charged],none⟩,⟨"noted",buyer,[report],none⟩]
    assumptions := [.quantify true "p" "Buyer"
      (.compare .le (.count "a" "Amount" (owed "p")) (.scalar (.value "1")))]}

private def product : Quantity :=
  let total := Quantity.sumOver [("q","Buyer")] "a" "Amount"
  .mul (total (.across false none (owed "q"))) (total (owed "q"))

private def steps (b : Book) : IO Schedule := do
  let r ← get (b.requestRelations (b.relations.map Relation.name))
  get r.reference

private def questions (s : Schedule) :=
  s.stages.countP fun stage => stage matches .scope ..

private def terms : Expr Wire → Nat
  | .group (.linear ..) n _ => n
  | .group _ _ q => (List.ofFn fun i => terms (q i)).sum
  | .neg p => terms p
  | _ => 0

private def measured (n : Nat) : IO Unit := do
  let b := charges n
  let e ← get (← get b.elaborate).preflight
  let s ← steps b
  let .writes initial :: _ := s.stages | throw (IO.userError "missing inputs")
  expect (e.inputs == initial.length && e.heads == s.outputs.length &&
    e.clauses == (s.grounds.map fun g => (g.head,g.label)).eraseDups.length &&
    e.applications == s.grounds.length &&
    e.witnesses == (s.grounds.map fun g => g.witnesses.length).sum &&
    e.questions == questions s) "row, witness or question multiplicity"
  expect (e.quantified == n && e.terms == s.admissible.vars.length &&
    e.nodes == 1 + 5*n + 14*n*n) "assumption, role carrier or report ports"
  -- An aggregate product reuses the hidden questions in the left operand.
  -- Its linear gate keeps both lists and all pairs, including zero weights.
  let cmp := Formula.compare .ge product (.scalar (.value "1"))
  let test := {facts n with relations := [⟨"result",[],[⟨"Compare",[],cmp⟩],none⟩]}
  let e ← get (← get test.elaborate).preflight
  let s ← steps test
  let actual := s.stages.foldl (fun k stage => match stage with
    | .writes body => k + (body.map fun a => terms a.value).sum
    | .scope .. => k) 0
  expect (e.terms == actual && e.products == 4*n*n && e.terms == 4*n + e.products &&
    e.questions == 2*n && e.questions == questions s &&
    e.nodes == 1 + 6*n + 12*n*n) "pair products or private body duplication"

private def boundary (b : CheckedBook) (n : Nat) (budget : Nat → Law.Estimate.Budget)
    (resource subject : String) : IO Unit := do
  for limit in [n+1,n] do
    discard <| get (b.preflight (some product) (budget limit))
  match b.preflight (some product) (budget (n-1)) with
  | .ok _ => throw (IO.userError s!"accepted too many {resource}")
  | .error e =>
    expect (e == Failure.under subject (.limit .grounding resource n (n-1))) e.render

private def thresholds : IO Unit := do
  let b ← get (charges 3).elaborate
  discard <| get (b.measure product)
  let n ← get (b.estimate (some product))
  expect (n.inputs == 9 && n.heads == 6 && n.clauses == 9 &&
    n.applications == 24 && n.witnesses == 36 && n.quantified == 3 &&
    n.terms == 54 && n.products == 36 && n.questions == 27 && n.nodes == 268)
    "book plus checked quantity"
  boundary b n.inputs (fun k => {inputs := k}) "input tuples" "input owed"
  boundary b n.heads (fun k => {heads := k}) "ground heads" "definition noted"
  boundary b n.applications (fun k => {applications := k}) "clause applications" "noted under Report"
  boundary b n.witnesses (fun k => {witnesses := k}) "witness bindings" "base under Charged"
  boundary b n.quantified (fun k => {quantified := k}) "quantifier branches" "assumption 1"
  boundary b n.terms (fun k => {terms := k}) "aggregate terms" "quantity query"
  boundary b n.questions (fun k => {questions := k}) "private questions" "quantity query"
  boundary b n.nodes (fun k => {nodes := k}) "expression nodes" "quantity query"

private def huge : IO Unit := do
  -- Fully required rows still allocate the product during completion.
  let sample := facts 2
  let cube := {sample with inputs := [Input.mk "cube" (List.replicate 70 "Buyer") false]}
  let b ← get cube.elaborate
  let defaults : Law.Estimate.Budget := {}
  let .error e := b.preflight | throw (IO.userError "unbounded input product")
  expect (e.reason == .limit "input tuples" (2^70) defaults.inputs) "truncated input cardinality"
  let .error f := cube.buildForChecked [] | throw (IO.userError "unguarded admission")
  expect (e == f) "lost size at admission"
  for attempt in [cube.record.map (fun _ => ()),cube.editableModel.map (fun _ => ())] do
    let .error detail := attempt | throw (IO.userError "unguarded row expansion")
    expect (e.render == detail) "lost size in record or editor"
  let names := (List.range 35).map fun i => ("x" ++ toString i,"Buyer")
  let body := Formula.call (flag "x0")
  let nested := names.foldr (fun (x,t) rest => Formula.quantify true x t rest) body
  let b ← get {sample with assumptions := [nested]}.elaborate
  let .error e := b.preflight | throw (IO.userError "unbounded nested quantifiers")
  expect (e.reason == .limit "quantifier branches" (2^36-2) defaults.quantified)
    "nested quantifier sum"
  let many := Relation.mk "many" [] [⟨"Witnesses",names,body⟩] none
  let b ← get {sample with relations := [many]}.elaborate
  let .error e := b.preflight | throw (IO.userError "unbounded witness product")
  expect (e.reason == .limit "clause applications" (2^35) defaults.applications)
    "witness assignment count"
  let amount := Quantity.sumOver names "a" "Amount" (.call (flag "x0"))
  let q := Quantity.mul amount amount
  let b ← get sample.elaborate
  discard <| get (b.measure q)
  let .error e := b.preflight (some q) | throw (IO.userError "unbounded aggregate product")
  expect (e.reason == .limit "aggregate terms" (2^72 + 2^37) defaults.terms)
    "truncated aggregate product"
  let .error f := sample.valueChecked q | throw (IO.userError "unguarded quantity")
  expect (e == f) "lost size in quantity"

def run : IO Unit := do
  for n in [1,2,3] do measured n
  thresholds
  huge
  IO.println "grounding estimates · rows, witnesses, private questions, products and inclusive limits"

end Tests.Estimate
