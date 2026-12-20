import Law.Choice
import Law.Text
import Law.Estimate

/-!
Run after `lake build Law` with `lake env lean --run experiments/scale/Estimate.lean`.
Compare structural estimates with the actual schedule and expanded circuit.
The filing books reproduce the one- and two-scope examples in docs/scale.md.
The last table separates search visits from the resulting report depth.
-/
open Law

namespace Growth

private def members (n : Nat) := (List.range n).map fun i => s!"m{i}"

private def settled (n : Nat) : Book :=
  let witness := Clause.mk "Entry" [("other","Member")]
    (.call ⟨"entry",[.role "member",.role "other"]⟩)
  { domains := [("Member",members n)]
    inputs := [Input.mk "entry" ["Member","Member"] true]
    relations := [⟨"found",[("member","Member")],[witness],none⟩] }

private def signers (n depth : Nat) : Book :=
  let roster := members n
  let signed := Formula.call ⟨"signed",[.role "x"]⟩
  let filed := Relation.mk "filed" [] [⟨"One",[("x","Member")],signed⟩] none
  let hidden := (roster.take (n/2)).map fun x => Call.mk "signed" [.value x]
  let ask := Formula.call ⟨"filed",[]⟩
  let body := if depth == 1 then Formula.across false none ask
    else .across true none (.across false (some hidden) ask)
  let possible := Relation.mk "possible" [] [⟨"Test",[],body⟩] none
  { domains := [("Member",roster)]
    inputs := [.declare "signed" [("x","Member")] .openRows]
    relations := if depth == 0 then [filed] else [filed,possible] }

private def product (n : Nat) : Book :=
  let columns := [("x","Member"),("a","Amount")]
  let total := fun name => Quantity.sum "x" "Member" "a" "Amount"
    (.call ⟨name,[.role "x",.role "a"]⟩)
  let test := Formula.compare .ge (.mul (total "owed") (total "paid")) (.scalar (.value "1"))
  { domains := [("Member",members n),("Amount",["1","2"])]
    inputs := [.declare "owed" columns .openRows,.declare "paid" columns .openRows]
    relations := [⟨"enough",[],[⟨"Threshold",[],test⟩],none⟩] }

private def get [ToString ε] : Except ε α → IO α
  | .ok x => pure x
  | .error e => throw (IO.userError (toString e))

private def nodes : Expr Wire → Nat
  | .group _ _ q => 1 + (List.ofFn fun i => nodes (q i)).sum
  | .neg q => 1 + nodes q
  | _ => 1

/-- These books have no coverage guards, recursion or nested linear tests.
    Read the bodies inside application writes, skipping the switch wrapper.
    Each pair of sum terms appears as a conjunction in the linear gate. -/
private def measure (name : String) (n : Nat) (b : Book) (expected : Option Nat := none) :
    IO Unit := do
  let estimate ← get (← get b.elaborate).preflight
  let request ← get (b.requestRelations (b.relations.map Relation.name))
  let s ← get request.reference
  let (m,replay) ← get s.expandWith
  let .writes inputs :: _ := s.stages | throw (IO.userError "no input stage")
  let mut ordinary := 0
  let mut ordinaryNodes := 0
  let mut scopes := 0
  let mut formulaNodes := 0
  let mut terms := 0
  let mut pairs := 0
  for stage in s.stages do
    match stage with
    | .scope _ g =>
      scopes := scopes + 1
      formulaNodes := formulaNodes + nodes g.question + (g.hidden.getD []).length
    | .writes writes =>
      ordinary := ordinary + writes.length
      ordinaryNodes := ordinaryNodes + (writes.map fun step => nodes step.value).sum
      for step in writes do
        let .ground _ := step.target | continue
        let .group .all 2 q := step.value | throw (IO.userError "unexpected application wrapper")
        let body := q 1
        formulaNodes := formulaNodes + nodes body
        if let .group (.linear ..) width children := body then
          terms := terms + width
          for i in [:width] do
            if h : i < width then
              if children ⟨i,h⟩ matches .group .all 2 _ then pairs := pairs + 1
  let mut copies := 0
  let mut batches : Std.HashSet (Nat × List Parameter) := ∅
  for step in m.circuit do
    if let .copy scope on _ := step.target then
      copies := copies + 1
      batches := batches.insert (scope,on)
  let applications := s.grounds.length
  let witnesses := (s.grounds.map (·.witnesses.length)).sum
  let clauses := (Std.HashSet.ofList (s.grounds.map fun g => (g.head,g.label))).size
  let measured : Law.Estimate :=
    { inputs := inputs.length, heads := s.outputs.length, clauses, applications, witnesses,
      terms, products := pairs, questions := scopes, nodes := formulaNodes }
  unless estimate == measured do
    throw (IO.userError s!"{name}/{n} estimated {repr estimate}, measured {repr measured}")
  let total := m.circuit.length
  unless ordinary + scopes + copies == total && expected.getD total == total do
    throw (IO.userError s!"{name}/{n} unexpected expanded size {total}")
  let actualNodes := (m.circuit.map fun step => nodes step.value).sum
  unless replay.settings == batches.size && replay.copies == copies &&
      actualNodes == ordinaryNodes + replay.nodes do
    throw (IO.userError s!"{name}/{n} charged {repr replay}, got {actualNodes-ordinaryNodes} nodes")
  let columns := [n,inputs.length,s.outputs.length,applications,witnesses,terms,pairs,formulaNodes,
    s.stages.length,scopes,ordinary,batches.size,copies,total,replay.scans,replay.nodes]
  IO.println (String.intercalate "\t" (name :: columns.map toString))

private def measureInquiry (name : String) (p : Choice.Problem) (expected : Option Nat) :
    IO Unit := do
  let result ← get p.inquireWith
  unless result.answer.map Prod.fst == expected do
    throw (IO.userError s!"{name} unexpected inquiry depth")
  let depth ← match result.answer with
    | none => pure "infeasible"
    | some (depth,tree) => do
      unless p.valid depth tree && (depth == 0 || !p.valid (depth-1) tree) do
        throw (IO.userError s!"{name} failed inquiry replay")
      pure (toString depth)
  IO.println s!"{name}\t{p.cases.length}\t{p.available.length}\t{depth}\t{result.states}"

/-- Every unanswered bit still permits both answers. A safe path must
    therefore read the entire menu. -/
private def parity (n : Nat) : Choice.Problem :=
  let names := (List.range n).map fun i => s!"x{i}"
  let even := Atom.mk "even" []
  let odd := Atom.mk "odd" []
  let rows := (Decision.settings names).map fun on =>
    Choice.Case.mk [] (on.map fun name => ⟨name,[]⟩) [if on.length % 2 == 0 then even else odd]
  ⟨[],[even,odd],rows,names⟩

private def inquiries : IO Unit := do
  IO.println "\ninquiry\tcases\treports\tdepth\tstates"
  let b ← get (Text.read (← IO.FS.readFile "books/inquiry.law"))
  let m ← get b.build
  let office := fun names => get (Choice.prepare m "correct" names)
  measureInquiry "district-first" (← office ["district","east","west"]) (some 2)
  measureInquiry "district-last" (← office ["east","west","district"]) (some 2)
  measureInquiry "missing-west" (← office ["district","east"]) none
  for n in [4,6,8] do measureInquiry "parity" (parity n) (some n)

def run : IO Unit := do
  IO.println "case\tn\tinputs\theads\tapplications\twitnesses\tterms\tpairs\tnodes\tstages\tscopes\tordinary\tsettings\tcopies\twrites\tscanned\tscopeNodes"
  for n in [4,16,64] do measure "settled" n (settled n)
  for (n,base,one,two) in [(4,9,156,197),(8,17,4372,4661),(12,25,102428,104093)] do
    measure "filing" n (signers n 0) (some base)
    measure "single" n (signers n 1) (some one)
    measure "nested" n (signers n 2) (some two)
  for n in [4,16,64] do measure "product" n (product n)
  inquiries

end Growth

def main := Growth.run
