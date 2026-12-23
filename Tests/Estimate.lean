import Law.Book
import Law.Estimate
import Law.Text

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
  boundary b n.applications (fun k => {addresses := k}) "ground addresses" "noted under Report"
  boundary b n.witnesses (fun k => {witnesses := k}) "witness bindings" "base under Charged"
  boundary b n.quantified (fun k => {quantified := k}) "quantifier branches" "assumption 1"
  boundary b n.terms (fun k => {terms := k}) "aggregate terms" "quantity query"
  boundary b n.questions (fun k => {questions := k}) "private questions" "quantity query"
  boundary b n.nodes (fun k => {nodes := k}) "expression nodes" "quantity query"

/-- Compare the indexed form of a head and two witness tests with one
    that embeds the very same tests in disjunctions. The latter must
    visit the original full product. -/
private def indexed (dense : Bool) : Book :=
  let test := fun (q : Formula) => if dense then Formula.or q q else q
  let head := test (.equal (.value "0") (.role "p"))
  let person := test (.equal (.role "q") (.value "2"))
  let amount := test (.compare .eq (.scalar (.value "1")) (.scalar (.role "a")))
  let count := Quantity.count "i" "Buyer" (.call (flag "i"))
  let due := Formula.and (owed "q") (.compare .ge count (.scalar (.value "1")))
  let clause := Clause.mk "Due" [("q","Buyer"),("a","Amount")]
    (.and head (.and person (.and amount due)))
  let report := Clause.mk "Reported" [] (.applies "Due" ⟨"base",[.role "p"]⟩)
  let buyer := [("p","Buyer")]
  {facts 3 with relations := [⟨"base",buyer,[clause],some (flag "p")⟩,
                              ⟨"report",buyer,[report],none⟩]}

private def matchesDense : IO Unit := do
  let b := indexed false
  let checked ← get b.elaborate
  let e ← get (checked.preflight none {applications := 4, addresses := 21})
  expect (e.skipped == 17 && e.applications == 21 && e.witnesses == 36 &&
    e.questions == 3 && e.terms == 3 && e.nodes == 32) "indexed costs"
  let full ← get (← get (indexed true).elaborate).preflight
  expect (full.skipped == 0 && full.terms == 54) "filter escaped a disjunction"
  let a ← get b.build
  let d ← get (indexed true).build
  let ports := a.outputs.map Wire.cell ++ a.grounds.map Wire.ground
  let opts : Law.Options := {vary := ["Due","Reported"]}
  let ps := a.parameters ports opts
  expect (a.outputs == d.outputs && a.grounds == d.grounds && a.grounds.length == 21 &&
    ps == d.parameters ports opts && ps.length == 9) "lost head, ground, switch or provider"
  for on in Decision.settings ps do
    let x := a.run on.contains
    let y := d.run on.contains
    expect (ports.all fun k => x k == y k) "disagreement with dense product"
  let hits ← get (a.why ⟨"base",["0"]⟩)
  let live := (hits.filter (·.2 != .result false)).map (·.1.witnesses)
  expect (hits.length == 6 && live == [[("q","2"),("a","1")]]) "moved witness"
  expect ((← get (a.ask ⟨"report",["1"]⟩)) == .result false) "impossible clause reference"

private def guarded : IO Unit := do
  let make := fun (body : Formula) =>
    let fixed := Formula.equal (.role "p") (.value "0")
    let clause := Clause.mk "Duty" [] (.and fixed body)
    {facts 2 with relations := [⟨"due",[("p","Buyer")],[clause],none⟩]}
  let report := Formula.across true none (.call (flag "p"))
  let b ← get (make report).elaborate
  let e ← get b.preflight
  expect (e.questions == 2 && e.skipped == 0) "discarded a private question"
  -- Even a required reference nested inside a count on a false branch
  -- must be validated. The missing item is precisely the nonmatching one.
  let total := Quantity.count "i" "Buyer" (.call (flag "p"))
  let b := {make (.compare .ge total (.scalar (.value "1"))) with
    inputs := [Input.mk "flag" ["Buyer"] false]
    evidence := [(⟨"flag",["0"]⟩,.lit true)]}
  let .error e := b.buildFor [] | throw (IO.userError "discarded a missing fact")
  expect (e == "under Duty, missing flag(1)") e
  -- A duplicate is not evidence for the second buyer. The estimator
  -- can run before the record validator reports duplicate evidence.
  let dup := {b with evidence := b.evidence ++ b.evidence}
  expect ((← get (← get dup.elaborate).estimate).skipped == 0) "counted a duplicated key twice"
  let .error e := dup.build | throw (IO.userError "accepted duplicate evidence")
  expect (e.contains "duplicate evidence") e
  let full := {b with evidence := (⟨"flag",["1"]⟩,.var (.finding "late")) :: b.evidence}
  let e ← get (← get full.elaborate).preflight
  expect (e.skipped == 1 && e.terms == 2) "fully supplied required table disabled filtering"
  let m ← get full.build
  expect ((← get (m.ask ⟨"due",["0"]⟩)) == .result true &&
          (← get (m.ask ⟨"due",["1"]⟩)) == .result false) "wrong answer after checking coverage"
  let (_,reason) ← get full.editableModel
  expect reason.isNone "complete adjustable record failed"
  let absent := Formula.compare .eq (.scalar (.role "p")) (.scalar (.value "7"))
  let b := {facts 2 with relations := [⟨"due",[("p","Amount")],[⟨"Rate",[],absent⟩],none⟩]}
  let e ← get (← get b.elaborate).preflight
  expect (e.skipped == 2 && e.nodes == 2) "comparison outside the roster"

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
  let pinned := names.foldr (fun (x,_) q => Formula.and (.equal (.role x) (.value "0")) q) body
  let few := Relation.mk "few" [] [⟨"Pinned",names,pinned⟩] none
  let b ← get {sample with relations := [few]}.elaborate
  let .error e := b.preflight | throw (IO.userError "unbounded address product")
  expect (e.reason == .limit "ground addresses" (2^35) defaults.addresses)
    "impossible witnesses omitted from address budget"
  let amount := Quantity.sumOver names "a" "Amount" (.call (flag "x0"))
  let q := Quantity.mul amount amount
  let b ← get sample.elaborate
  discard <| get (b.measure q)
  let .error e := b.preflight (some q) | throw (IO.userError "unbounded aggregate product")
  expect (e.reason == .limit "aggregate terms" (2^72 + 2^37) defaults.terms)
    "truncated aggregate product"
  let .error f := sample.valueChecked q | throw (IO.userError "unguarded quantity")
  expect (e == f) "lost size in quantity"

/-- A question may leave out what it never reads, and only if grounding
    that part could not have found a fault. -/
private def focused : IO Unit := do
  let roster := String.intercalate ", " ((List.range 60).map fun i => s!"p{i}")
  let base := s!"type P = {roster}
type S = one
input seen(P) closed
yes seen(p1)
input late(S) open
define small(p:P)
  under Small if seen(p)
define through(p:P)
  under Through if small(p) and not late(@one)
"
  -- Too many witnesses for the whole book.
  let wide := "define wide()
  under Wide for a:P, b:P, c:P, d:P if seen(a) and seen(b) and seen(c) and seen(d)
define above()
  under Above if wide() and through(@p1)
"
  let k := Atom.mk "through" ["p1"]
  let plain ← get (Text.read base)
  let book ← get (Text.read (base ++ wide))
  let .error e := book.buildChecked | throw (IO.userError "whole book within the limit")
  expect (e.stage == .grounding) e.render
  let alone ← get (plain.buildFor [k])
  let m ← get (book.buildFor [k])
  expect ((← get (m.ask k)) == (← get (alone.ask k)) && (← get (m.why k)) == (← get (alone.why k)))
    "an unread definition changed the answer"
  expect ((← get (m.ask k)) != .result true && (← get (m.ask k)) != .result false) "lost the open fact"
  -- A provision that was left out can still be named, and an unknown one not.
  expect ((← get (m.ask k {repeal := ["Wide","Above"]})) == (← get (m.ask k))) "lost a provision name"
  expect (m.ask k {repeal := ["absent"]}).toOption.isNone "accepted an unknown provision"
  -- The grounds of a requested definition are still counted, and refused.
  for names in [["wide"],["above","wide"]] do
    let .error f := book.buildForChecked (names.map (⟨·,[]⟩)) | throw (IO.userError "ignored a needed definition")
    expect (f.stage == .grounding && f.render.contains "wide under Wide" && f.render.contains "clause applications") f.render
  -- A definition that the question only reads needs no separate grounds.
  let above := Atom.mk "above" []
  let m ← get (book.buildFor [above])
  expect ((← get (m.ask above)) == (← get (alone.ask k))) "a rebound witness changed the answer"
  expect ((← get (m.ask above {repeal := ["Wide"]})) == .result false) "a rebound clause lost its switch"
  let (n,_) := ((← get (book.value (.count "p" "P" (.call ⟨"small",[.role "p"]⟩)))).head?).getD (0,.result false)
  expect (n == 1) "a quantity grounded what it does not read"
  -- Each fault that only grounding finds is reported, whatever is asked.
  for (fault,reason) in [
      ("define odd()\n  under Odd if not odd()\n","cycle through negation"),
      ("define odd()\n  under Odd if not even()\ndefine even()\n  under Even if odd()\n","cycle through negation"),
      ("input due(P)\ndefine owed(p:P)\n  under Owed if due(p)\n","due(p"),
      ("input due(P)\ndefine owed()\n  under Owed if count p:P (due(p)) >= 2\n","due(p"),
      ("input due(P)\ndefine owed() when due(@p1)\n  under Owed if 1 = 1\n","due(p"),
      ("input due(P)\ndefine owed()\n  under Owed if across some record (due(@p1))\n","due(p")] do
    let b ← get (Text.read (base ++ fault))
    let .error whole := b.build | throw (IO.userError s!"accepted {fault}")
    let .error part := b.buildFor [k] | throw (IO.userError s!"focus hid {fault}")
    expect (whole == part && part.contains reason) part
  -- A faulty definition that itself reads a sound one brings it along.
  let b ← get (Text.read (base ++ "define base()\n  under Base if seen(@p2)\ndefine odd()\n  under Odd if base() and not odd()\n"))
  let .error part := b.buildFor [k] | throw (IO.userError "focus hid a loop above a sound definition")
  expect (part.contains "cycle through negation") part
  let empty := {plain with relations := plain.relations ++ [Relation.mk "empty" [] [] none]}
  let .error part := empty.buildFor [k] | throw (IO.userError "focus hid a definition without clauses")
  expect (part.contains "no clauses for empty") part

/-- Rebinding is a fallback for large books. Compare it here on books that
    are small enough for both, with every provision in turn repealed. -/
private def rebound (name : String) (b : Book) : IO Nat := do
  let checked ← get b.elaborate
  let mut changed := 0
  for r in b.relations do
    let other ← get (Estimate.factor checked [r.name])
    if other.relations == b.relations then continue
    changed := changed+1
    let m ← get (b.buildRelations [r.name])
    let n ← get (other.buildRelations [r.name])
    expect (m.outputs == n.outputs && m.grounds == n.grounds && m.provisions == n.provisions)
      s!"{name} {r.name} lost an address"
    let labels := (b.relations.flatMap (·.clauses.map Clause.label)).map ([·])
    for k in m.outputs, repeal in [] :: labels do
      -- Compare the full explanations, or the refusals.
      let left := (m.why k {repeal}).mapError toString
      let right := (n.why k {repeal}).mapError toString
      expect (toString (repr left) == toString (repr right)) s!"{name} {k} without {repeal}"
  return changed

private def rebinding : IO Unit := do
  let base := "type P = a, b, c
input p(P) open
input q(P,P) closed
vary q(a,b) = first
vary q(b,c) = second
yes q(c,c)
"
  -- A chain, a star, an unused witness, a constant, both sides of a
  -- negation, a count, a clause reference and a positive loop.
  let rules := "define chain(x:P)
  under Chain for y:P, z:P, w:P if q(x,y) and q(y,z) and q(z,w)
  under Constant for y:P, z:P if y = @b and q(x,z) and not p(y)
define star()
  under Star for x:P, y:P, z:P if p(x) and not q(x,y) and q(x,z) and not x = y
  under Unused for x:P, y:P if p(x)
define counted(x:P)
  under Counted for y:P, z:P if count w:P (q(w,y)) >= 2 and q(z,x)
define loop(x:P, y:P)
  under Direct if q(x,y)
  under Through for z:P, w:P if loop(x,z) and loop(z,y) and p(w)
define asks()
  under Asks if applies \"Chain\" chain(@a) or not star()
define top(x:P)
  under Top for y:P if chain(x) and loop(x,y) and not counted(y)
  under Other if asks() and star()
"
  let b ← get (Text.read (base ++ rules))
  expect ((← rebound "small" b) == 6) "a definition was not rebound"
  -- A private question belongs to its own application.
  let private_ ← get (Text.read (base ++ "define own()
  under Own for x:P, y:P if across some (p(x)) (p(x)) and p(y)
define reader()
  under Reader if own()
"))
  expect ((← get (Estimate.factor (← get private_.elaborate) ["reader"])).relations == private_.relations) "moved a private question"
  let mut n := 0
  for entry in ← System.FilePath.readDir "books" do
    if entry.path.extension == some "law" then
      if let .ok b := Text.read (← IO.FS.readFile entry.path) then
        if b.build.isOk then n := n + (← rebound entry.fileName b)
  expect (n > 0) "no book was rebound"

def run : IO Unit := do
  for n in [1,2,3] do measured n
  thresholds
  matchesDense
  guarded
  huge
  focused
  rebinding
  IO.println "grounding estimates · rows, witnesses, private questions, products, inclusive limits, focus and rebinding"

end Tests.Estimate
