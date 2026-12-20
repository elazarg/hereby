import LawSearch.Challenges
import experiments.scale.PairTest
import LawSearch.ArithmeticAIG
import experiments.scale.DiagramTest
import experiments.scale.SolverTest
import LawSearch.ScopeLaw
import LawSearch.Reference

open Law
namespace Law.Search

open Std.Sat

/-- Evaluate gates in creation order for the differential tests. -/
private def evaluate (e : AIG.Entrypoint Bit) (w : Parameter → Bool) : Bool := Id.run do
  let mut vs : Array Bool := #[]
  let read := fun (xs : Array Bool) (a : Edge) => xs[a.gate]! ^^ a.invert
  for d in e.aig.decls do
    vs := vs.push (match d with
      | .false => false
      | .atom p => w p.2
      | .gate a b => read vs a && read vs b)
  return vs[e.ref.gate]! ^^ e.ref.invert

def checkBook (solver : Solver) (path question : String) (o : Law.Options := {}) : IO Nat := do
  let m ← IO.ofExcept (← Observations.load path).build
  let a ← IO.ofExcept (Text.atom question)
  let answer ← IO.ofExcept (m.answer a o)
  let grounds ← IO.ofExcept (m.why a o)
  let ports := (.cell a,answer.condition) :: grounds.map fun (g,d) => (Wire.ground g,d)
  for (k,d) in ports do
    for v in [true,false] do
      let found ← seek solver m k v o
      let q := prepare m [k] o
      if q.parameters.length > 10 then throw (IO.userError "unexpected test size")
      let e ← IO.ofExcept (build (goal m q k v o))
      let mut anyHit := false
      for on in Decision.settings q.parameters do
        let w := Decision.overlay q.parameters on.contains o.base
        let expected := m.admissible.eval w && (m.run w k == v)
        let reference := answer.domain.eval w && (d.eval w == v)
        unless evaluate e w == expected && reference == expected do
          throw (IO.userError s!"translation disagrees on {question}")
        anyHit := anyHit || expected
      unless found.isSome == anyHit do throw (IO.userError s!"existence disagrees on {question}")
  return ports.length

def checkArithmetic : IO Unit := do
  let x := Parameter.finding "x"
  let y := Parameter.finding "y"
  for terms in [[(x,-7),(y,3),(x,2),(x,0),(y,2^70)],
                [(x,-1),(x,1),(y,-2),(x,0)],[(x,1),(y,1)],[]] do
    for op in [Comparison.lt,.le,.eq,.ge,.gt] do
      for t in [-(2^80),-6,-5,-3,-2,-1,0,1,2,3,2^70-2,2^70+3,2^80] do
        let e ← IO.ofExcept <| build do
          let es ← terms.mapM fun (p,w) => do return (← atom (false,p),w)
          ops.linear op t es
        for on in Decision.settings [x,y] do
          let test := Test.linear op t (terms.map Prod.snd)
          unless evaluate e on.contains == test.accepts (terms.map fun (p,_) => on.contains p) do
            throw (IO.userError "signed comparison differs")

def expectLimit (r : Except String α) (reason : String) : IO Unit := do
  let .error s := r | throw (IO.userError s!"expected {reason}")
  unless s.contains reason do
    throw (IO.userError s!"expected {reason}")

def handover (solver : Solver) : IO Unit := do
  let a := Atom.mk "sender_matters" []
  let b ← Observations.load "experiments/scale/handover.parts"
  let m ← IO.ofExcept (b.buildRelations [a.name,"owner_received","finder_returned_to"])
  expectLimit (m.ask a) "query needs 45 Boolean parameters"
  IO.println a
  for v in [true,false] do
    unless (← search solver m (.cell a) v) do throw (IO.userError "expected both outcomes")
  -- A fixed pair independently demonstrates the information loss. Vary
  -- just the sender and compare *all* rows of the proposed summary.
  let record := fun sender => fun p => match p with
    | Parameter.pending cell => cell == ⟨"title",["שעון","ראובן"]⟩ ||
        cell == ⟨"handover",["שעון",sender,"ראובן"]⟩
    | _ => Law.Options.base {} p
  let other := record "שמעון"
  let finder := record "לוי"
  unless m.admissible.eval other && m.admissible.eval finder do
    throw (IO.userError "handover pair out of scope")
  let x := m.run other
  let y := m.run finder
  for row in m.outputs.filter (·.name == "owner_received") do
    unless x (.cell row) == y (.cell row) do throw (IO.userError "receipt changed")
  let received := Wire.cell ⟨"owner_received",["שעון","ראובן"]⟩
  let returned := Wire.cell ⟨"finder_returned_to",["שעון","ראובן"]⟩
  unless x received && !(x returned) && y returned && x (.cell a) && !(y (.cell a)) do
    throw (IO.userError "expected the sender to matter")

def board (solver : Solver) : IO Unit := do
  let source ← IO.FS.readFile "experiments/scale/board.law"
  let b ← IO.ofExcept (Text.read source)
  let m ← IO.ofExcept b.build
  let unknown := Wire.cell ⟨"absent",[]⟩
  try
    discard <| seek solver m unknown false
    throw (IO.userError "treated a missing wire as false")
  catch e =>
    unless e.toString.contains "missing absent()" do throw e
  let general ← Observations.load "experiments/scale/board.parts"
  expectLimit general.build "assumptions — query needs 20 Boolean parameters"
  let extra := "define possible()\n  under Test if across some record (separate())\n"
  expectLimit (m.ask ⟨"separate",[]⟩) "query needs 20 Boolean parameters"
  expectLimit (Text.read (source ++ extra) >>= Book.build) "across needs 20 parameters"
  let whole ← IO.ofExcept (general.requestRelations ["possible","implication"])
  let stages ← IO.ofExcept (Diagram.admit whole)
  expectLimit stages.expand "across needs 20 parameters"
  expectLimit (Diagram.interpret stages [] (budget := 1)) "budget exhausted"
  let diagram ← IO.ofExcept (Diagram.interpret stages (stages.outputs.map Wire.cell))
  unless diagram.outputs == [1,1] do throw (IO.userError "bad whole-record result")
  IO.println s!"20-bit scope · {stages.stages.length} stages · {diagram.store.nodes.size} diagram nodes"
  let spec ← IO.ofExcept (Text.read "define consequences()
  under Both if possible() and implication()
define agreement()
  under Equal if not possible()
define reverse()
  under Backwards if not implication()")
  let checked ← IO.ofExcept general.elaborate
  for e in [Scale.diagram,Scale.sat solver true] do
    let report ← e.counterexample checked spec
    unless report.refutations == 1 && report.failures.map (·.1.name) == ["agreement","reverse"] do
      throw (IO.userError "wide contract failed to check every property")
    unless (← e.forget general "possible" ["supports.1"]).isNone do
      throw (IO.userError "wide scope varied with a hidden vote")
    let r : Observations.Request := ⟨"",["possible"],["separate"],false⟩
    unless (← e.preserve general r).isSome do throw (IO.userError "possibility reveals the current vote")
  for (name,expected) in [("separate",true),("impossible",false)] do
    let a := Atom.mk name []
    IO.ofExcept (m.checkTarget a)
    IO.println a
    unless (← search solver m (.cell a) true) == expected do throw (IO.userError "bad board result")

def petitions (n : Nat) : String :=
  let members := (List.range n).map fun i => s!"m{i}"
  "type Member = " ++ String.intercalate ", " members ++ "\ninput signed(Member) open\n"

def anySigner := "define filed()\n  under One for x:Member if signed(x)\n"

def constrained (solver : Solver) : IO Unit := do
  let n := 100
  let source := petitions n ++ "assume count x:Member (signed(x)) = 1\n" ++ anySigner
  expectLimit (Text.read source >>= Book.build) "assumptions — query needs 100 Boolean parameters"
  let b ← IO.ofExcept (Text.read source)
  let a := Atom.mk "filed" []
  let request ← IO.ofExcept (b.requestFor [a])
  expectLimit (request.admit []) "invalid admission witness"
  expectLimit (request.admit [.finding "unrelated"]) "unexpected witness parameter"
  let s ← IO.ofExcept (Diagram.admit request)
  let diagram ← IO.ofExcept (Diagram.interpret s [.cell a])
  unless (← IO.ofExcept (diagram.classify diagram.outputs.head!)) == "always" do
    throw (IO.userError "diagram admitted an unsigned filing")
  let m ← IO.ofExcept (← admit solver request).expand
  unless m.domainParameters.length == n do throw (IO.userError "lost the open signatures")
  IO.println "Exactly one signer, open inputs"
  for v in [true,false] do
    unless (← search solver m (.cell a) v) == v do
      throw (IO.userError "expected a filing on every admitted record")

  let spec ← IO.ofExcept (Text.read "define filed()\ndefine holds()\n  under Test if filed()")
  let checked ← IO.ofExcept b.elaborate
  let reversed ← IO.ofExcept (Text.read "define filed()\ndefine denied()\n  under Test if not filed()")
  let signature ← IO.ofExcept (Text.read "define filed()")
  for engine in [Scale.sat solver,Scale.diagram] do
    let report ← engine.counterexample checked spec
    unless report.failures.isEmpty && report.refutations == 1 do throw (IO.userError "bad contract result")
    let [(target,setting)] := (← engine.counterexample checked reversed).failures
      | throw (IO.userError "missed a false contract")
    unless target == ⟨"denied",[]⟩ && setting.length == n && (setting.filter Prod.snd).length == 1 do
      throw (IO.userError "wrong counterexample on an open record")
    let empty ← engine.counterexample checked signature
    unless empty.signatures == 1 && empty.refutations == 0 do throw (IO.userError "spurious proof")
  let narrowed ← IO.ofExcept (Text.read "assume 1 = 1")
  expectLimit (checked.prepareContract narrowed) "cannot supply evidence or assumptions"
  let contradiction ← IO.ofExcept (Text.read (source ++ "assume not some x:Member (signed(x))\n"))
  let rejected ← IO.ofExcept (contradiction.requestFor [])
  expectLimit (Diagram.admit rejected) "no admissible world"
  let result ← try
    discard <| admit solver rejected
    pure false
  catch e =>
    if !e.toString.contains "no admissible world" then throw e
    pure true
  unless result do throw (IO.userError "accepted a contradiction")

def checkPairs (solver : Solver) : IO Unit := do
  let receipts := "experiments/observations/receipts.parts"
  for (path,summary,question,grounds) in
      [("books/dispatch.law",["northern","eastern"],"deliver",false),
       ("books/dispatch.law",["needed"],"deliver",false),
       ("books/mandate.law",[],"effective",false),
       (receipts,["owner_received"],"any_owner_received",false),
       (receipts,["owner_received"],"finder_returned_to",false),
       (receipts,["owner_received"],"owner_received",true)] do
    let task ← IO.ofExcept (Observations.prepare (← Observations.load path) summary [question] grounds)
    let ref ← IO.ofExcept task.check
    for e in [Scale.sat solver,Scale.diagram] do
      unless ref.difference.isSome == (← e.separate task).isSome do
        throw (IO.userError s!"{e.name} disagrees on {question}")
  let b ← Observations.load "cases/il-lost/owners.parts"
  let wide ← IO.ofExcept (Observations.prepare b ["owner_received"] ["finder_returned_to"])
  let enlarged ← IO.ofExcept (Observations.prepare b ["owner_received","finder_returned_to"]
    ["finder_returned_to"])
  for e in [Scale.sat solver,Scale.diagram] do
    unless wide.parameters.length == 45 && (← e.separate wide).isSome do
      throw (IO.userError "expected a replayable 45-bit example")
    if (← e.separate enlarged).isSome then throw (IO.userError "lost a visible relation")
  IO.println "Preservation agrees on six reference checks and separates the open handover pair."

def checkProjection (solver : Solver) : IO Unit := do
  let gift := "examples/contexts/gifts.parts"
  let roles := ["delivered.sender","delivered.receiver"]
  for (path,name,cols) in [(gift,"completed",roles),(gift,"handed_over",roles),
      (gift,"completed",["delivered.2"]),("books/mandate.law","effective",["begins.1"]),
      ("books/mandate.law","effective",["ends.1"]),
      ("examples/challenges/dispatch.parts","released",["signed.actor"])] do
    let book ← Observations.load path
    let report ← IO.ofExcept (Projection.check book name cols)
    for e in [Scale.sat solver,Scale.diagram] do
      let loss ← e.forget book name cols
      unless report.difference.isSome == loss.isSome do
        throw (IO.userError s!"{e.name} differs on {cols} in {path}")
  let b ← Observations.load "books/mandate.law"
  let (r,problem) ← IO.ofExcept (Projection.request b "effective" ["begins.1"])
  let p ← IO.ofExcept (r.reference >>= Schedule.expand >>= problem)
  let external := Parameter.provider ⟨"covered",["Thu"]⟩ ⟨"effective",["Thu"]⟩
  expectLimit (p.replay [] [external]) "projection differs"
  expectLimit (p.replay [] []) "no answer differs"
  expectLimit (p.replay [] [.finding "invented"]) "invalid projection witness"
  -- Keeping an aliased finding elsewhere repairs the lost role.
  let source := "type P = a, b
input mark(P) closed
vary mark(a) = choice
vary mark(b) = not choice
define first()
  under First if mark(@a)"
  for (extra,lost) in [("",true),("\ninput seen() closed\nvary seen() = choice",false)] do
    let book ← IO.ofExcept (Text.read (source ++ extra))
    for e in [Scale.sat solver,Scale.diagram] do
      unless (← e.forget book "first" ["mark.1"]).isSome == lost do
        throw (IO.userError "shared finding was split")
  IO.println "Role projection agrees on named and positional roles, providers and shared findings."

def expansion : IO Unit := do
  for n in [4,8,12] do
    let source := petitions n ++ anySigner
    let extra := "define possible()\n  under Test if across some record (filed())\n"
    let model := fun s => IO.ofExcept (Text.read s >>= Book.build)
    let m ← model source
    let alt ← model (source ++ extra)
    let hidden := String.intercalate ", " ((List.range (n/2)).map fun i => s!"signed(@m{i})")
    let nested ← model (source ++ "define possible()\n  under Test if across every record " ++
      s!"(across some ({hidden}) (filed()))\n")
    IO.println (s!"{n} signers · {m.circuit.length} writes · {alt.circuit.length} with across" ++
      s!" · {nested.circuit.length} with two levels")

  let n := 100
  let hidden := String.intercalate ", " ((List.range (n/2)).map fun i => s!"signed(@m{i})")
  let b ← IO.ofExcept (Text.read (petitions n ++ anySigner ++
    s!"define possible()\n  under Nested if across every record (across some ({hidden}) (filed()))"))
  let a := Atom.mk "possible" []
  let r ← IO.ofExcept (b.requestFor [a])
  let s ← IO.ofExcept r.reference
  let d ← IO.ofExcept (Diagram.interpret s [.cell a])
  unless d.outputs == [1] do throw (IO.userError "nested scopes disagree")
  IO.println s!"100 signatures, two scopes · {s.stages.length} stages · {d.store.nodes.size} diagram nodes"

end Law.Search

open Search in
def main (args : List String) : IO Unit := do
  let [solver] := args | throw (IO.userError "expected solver [BOOK 'question(...)']")
  let solver := Solver.cadical solver
  Solver.test
  Diagram.test
  Diagram.testPair
  checkProjection solver
  checkArithmetic
  checkPairs solver
  let mut ports := 0
  for (path,a) in [("books/watch.law","staffed()"),("books/ledger.law","over()"),
      ("books/dispatch.law","needed()"),("books/market.law","covered()"),
      ("books/mandate.law","review(Wed)"),("books/mandate.law","review(Thu)"),
      ("books/review.law","independent()"),("examples/challenges/repairs.law","authorized()"),
      ("examples/parts/lost.parts","must_hand_to_authority(לוי,שעון,IsraelPolice)")] do
    ports := ports + (← checkBook solver path a)
  ports := ports + (← checkBook solver "books/mandate.law" "review(Wed)" {vary := ["Route A"]})
  ports := ports + (← checkBook solver "books/review.law" "independent()" {repeal := ["Independent access"]})
  IO.println s!"Signed comparisons and both polarities of {ports} ports agree with enumeration."
  handover solver
  board solver
  constrained solver
  expansion
