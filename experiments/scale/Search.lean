import Law
import Std.Sat.AIG
import Std.Sat.CNF.Dimacs
import Std.Tactic.BVDecide.LRAT.Checker
import Std.Tactic.BVDecide.LRAT.Parser

/-! Experimental existence checks on focused Law programs. No change to
    book validation, the linker, the reference evaluator or its bounds. -/

open Law Std.Sat
open Std.Tactic.BVDecide

namespace Search

abbrev Graph := AIG Parameter
abbrev Edge := AIG.Fanin
abbrev Build := StateT Graph (Except String)

def lit (b : Bool) : Edge := .mk 0 b
def inv (a : Edge) := a.flip true

def ref (g : Graph) (a : Edge) : Except String (AIG.Ref g) :=
  if h : a.gate < g.decls.size then .ok ⟨a.gate,a.invert,h⟩
  else .error "forward graph reference"

def push (e : AIG.Entrypoint Parameter) : Build Edge := do
  set e.aig
  return .mk e.ref.gate e.ref.invert

def binary (op : (g : Graph) → AIG.BinaryInput g → AIG.Entrypoint Parameter)
    (a b : Edge) : Build Edge := do
  let g ← get
  let x ← ofExcept (ref g a)
  let y ← ofExcept (ref g b)
  push (op g ⟨x,y⟩)

def conj := binary AIG.mkAndCached
def disj := binary AIG.mkOrCached
def diff := binary AIG.mkXorCached

/-- Add one selected unsigned constant, low bit first. -/
def add (bits : Array Edge) (x : Edge) (weight : Nat) : Build (Array Edge) := do
  let mut carry := lit false
  let mut out := #[]
  for a in bits do
    let b := if weight.testBit out.size then x else lit false
    let ab ← diff a b
    out := out.push (← diff ab carry)
    carry ← disj (← conj a b) (← conj ab carry)
  return out

/-- Replace -k·x by k·¬x - k. The sum of absolute weights bounds every
    unsigned partial sum. A higher unequal bit overrides the lower bits. -/
def linear (op : Comparison) (t : Int) (terms : List (Edge × Int)) : Build Edge := do
  let bound : Nat := terms.foldl (fun n (_,w) => n + w.natAbs) 0
  let offset := terms.foldl (fun n (_,w) => n + min 0 w) 0
  let mut bits := Array.replicate (bound.log2 + 1) (lit false)
  for (x,w) in terms do
    bits ← add bits (x.flip (w < 0)) w.natAbs
  let ge := fun (k : Int) => do
    if k ≤ offset then return lit true
    if k - offset > bound then return lit false
    let mut ok := lit true
    for h : i in [:bits.size] do
      ok ← if (k-offset).toNat.testBit i then conj bits[i] ok else disj bits[i] ok
    return ok
  match op with
  | .lt => return inv (← ge t)
  | .le => return inv (← ge (t+1))
  | .eq => conj (← ge t) (inv (← ge (t+1)))
  | .ge => ge t
  | .gt => ge (t+1)

def lower (read : α → Edge) : Expr α → Build Edge
  | .lit b => pure (lit b)
  | .var x => pure (read x)
  | .neg e => inv <$> lower read e
  | .group op _ f => do
    let xs ← (List.ofFn fun i => lower read (f i)).mapM id
    match op with
    | .all => xs.foldlM conj (lit true)
    | .any => xs.foldlM disj (lit false)
    | .linear c t ws => linear c t (xs.zip ws)

/-- The target can name a cell or a particular clause application.
    Require the original domain for *both* polarities. -/
def goal (m : Model) (q : Model.Query) (target : Wire) (value : Bool)
    (o : Law.Options) : Build Edge := do
  let mut inputs : Std.HashMap Parameter Edge := ∅
  for p in q.parameters do
    inputs := inputs.insert p (← push ((← get).mkAtomCached p))
  let input := fun p => inputs.getD p (lit (o.base p))
  let allowed ← lower input m.admissible
  let read := fun (state : Std.HashMap Wire Edge) k => state.getD k (match k with
    | .param p => input p
    | _ => lit false)
  let mut state := ∅
  for step in q.steps do
    let v ← lower (read state) step.value
    state := state.insert step.target v
  conj allowed ((read state target).flip (!value))

def build (task : Build Edge) : Except String (AIG.Entrypoint Parameter) := do
  let (e,g) ← task.run .empty
  return ⟨g,← ref g e⟩

/-- The proof boundary starts at the graph. The translation from Law
    above it is tested against enumeration, not verified. -/
theorem checked (e : AIG.Entrypoint Parameter) (proof : Array LRAT.IntAction)
    (h : LRAT.check proof (AIG.toCNF e)) : e.Unsat :=
  (AIG.toCNF_equisat e).mp (LRAT.check_sound _ _ h)

/-- Evaluate gates in creation order for the differential tests. -/
def evaluate (e : AIG.Entrypoint Parameter) (w : Parameter → Bool) : Bool := Id.run do
  let mut vs : Array Bool := #[]
  let read := fun (xs : Array Bool) (a : Edge) => xs[a.gate]! ^^ a.invert
  for d in e.aig.decls do
    vs := vs.push (match d with
      | .false => false
      | .atom p => w p
      | .gate a b => read vs a && read vs b)
  return vs[e.ref.gate]! ^^ e.ref.invert

/-- DIMACS numbers start at one. A projected-away bit can be filled
    arbitrarily. Check the entire assignment before projecting to inputs. -/
def decode (text : String) (e : AIG.Entrypoint Parameter) (cnf : CNF Nat) :
    Except String (List Parameter) := do
  let mut on : Std.HashSet Nat := ∅
  let mut ended := false
  for line in text.splitOn "\n" do
    if !line.startsWith "v " then continue
    for tok in (line.splitOn " ").drop 1 do
      if tok.isEmpty then continue
      let some i := tok.toInt? | throw "bad literal"
      if ended then throw "excess witness data"
      if i == 0 then ended := true
      if i > 0 then on := on.insert (i.natAbs - 1)
  unless ended && cnf.eval on.contains do throw "invalid SAT assignment"
  let mut ps := []
  for (decl,i) in e.aig.decls.zipIdx do
    if let .atom p := decl then
      if on.contains i then ps := p :: ps
  return ps

def solve (solver : String) (e : AIG.Entrypoint Parameter) : IO (Option (List Parameter)) :=
  IO.FS.withTempDir fun dir => do
    let cnf := AIG.toCNF e
    let input := dir / "q.cnf"
    let path := dir / "q.lrat"
    IO.FS.writeFile input cnf.dimacs
    let result ← IO.Process.output {
      cmd := solver
      args := #["-q","-t","10","--lrat",input.toString,path.toString]}
    match result.exitCode with
    | 10 => return some (← IO.ofExcept (decode result.stdout e cnf))
    | 20 =>
      let proof ← LRAT.loadLRATProof path
      unless LRAT.check proof cnf do throw (IO.userError "invalid LRAT certificate")
      -- Negative control. The same certificate must fail on a satisfiable CNF.
      if LRAT.check proof .empty then throw (IO.userError "unsound checker")
      return none
    | code => throw (IO.userError s!"inconclusive solver exit {code} {result.stderr}")

/-- Check an existential claim. Replay in the original, unsliced program
    with the same parameter identity, pins and admissibility test. -/
def search (solver : String) (m : Model) (target : Wire) (value : Bool)
    (o : Law.Options := {}) (edits : List Parameter := []) (small := false)
    (showRecord := false) : IO Bool := do
  IO.ofExcept (m.checkOptions o)
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw (IO.userError "this experiment only tests unquantified ports")
  let part := m.focus [target] o
  let q := {part with parameters := part.parameters ++ edits}
  let truth := fun (on : List Parameter) =>
    let w := Decision.overlay q.parameters on.contains o.base
    m.admissible.eval w && (m.run w target == value)
  let e ← IO.ofExcept (build (goal m q target value o))
  let found ← solve solver e
  if let some on := found then
    unless truth on do throw (IO.userError "failed witness replay")
  if small then
    if q.parameters.length > 10 then throw (IO.userError "unexpected test size")
    let mut anyHit := false
    for on in Decision.settings q.parameters do
      let w := Decision.overlay q.parameters on.contains o.base
      let expected := truth on
      unless evaluate e w == expected do throw (IO.userError "translation disagrees")
      anyHit := anyHit || expected
    unless anyHit == found.isSome do throw (IO.userError "existence disagrees")
  else
    let outcome := if found.isSome then "SAT replayed" else "UNSAT checked"
    IO.println (s!"{value} · {q.parameters.length} parameters · {q.steps.length} steps · " ++
      s!"{e.aig.decls.size} nodes · {(AIG.toCNF e).clauses.size} clauses · {outcome}")
    if showRecord then
      if let some on := found then
        for p in q.parameters do IO.println s!"  {p} = {on.contains p}"
  return found.isSome

def load (path : String) : IO Book := do
  if path.endsWith ".parts" then return (← Compose.load path).book
  IO.ofExcept (Text.read (← IO.FS.readFile path))

def inspectPort (solver path question : String) : IO Unit := do
  let a ← IO.ofExcept (Text.atom question)
  let m ← IO.ofExcept ((← load path).buildFor [a])
  IO.ofExcept (m.checkTarget a)
  let yes ← search solver m (.cell a) true (showRecord := true)
  let no ← search solver m (.cell a) false (showRecord := true)
  unless yes || no do throw (IO.userError "neither polarity found in an admitted model")

def checkBook (solver path question : String) (o : Law.Options := {}) : IO Nat := do
  let m ← IO.ofExcept (← load path).build
  let a ← IO.ofExcept (Text.atom question)
  let answer ← IO.ofExcept (m.answer a o)
  let grounds ← IO.ofExcept (m.why a o)
  let ports := (.cell a,answer.condition) :: grounds.map fun (g,d) => (Wire.ground g,d)
  for (k,d) in ports do
    for v in [true,false] do
      let found ← search solver m k v o (small := true)
      let ps := m.parameters [k] o
      let expected := (Decision.settings ps).any fun on =>
        let w := Decision.overlay ps on.contains o.base
        answer.domain.eval w && (d.eval w == v)
      unless found == expected do throw (IO.userError s!"reference disagrees on {question}")
  return ports.length

def checkArithmetic : IO Unit := do
  let x := Parameter.finding "x"
  let y := Parameter.finding "y"
  let terms := [(x,-7),(y,3),(x,2),(x,0),(y,2^70)]
  for op in [Comparison.lt,.le,.eq,.ge,.gt] do
    for t in [-(2^80),-6,-5,0,1,2^70-2,2^70+3,2^80] do
      let e ← IO.ofExcept <| build do
        let es ← terms.mapM fun (p,w) => do return (← push ((← get).mkAtomCached p),w)
        linear op t es
      for on in Decision.settings [x,y] do
        let test := Test.linear op t (terms.map Prod.snd)
        unless evaluate e on.contains == test.accepts (terms.map fun (p,_) => on.contains p) do
          throw (IO.userError "signed comparison differs")

def expectLimit (r : Except String α) (reason : String) : IO Unit := do
  let .error s := r | throw (IO.userError s!"expected {reason}")
  unless s.contains reason do
    throw (IO.userError s!"expected {reason}")

def handover (solver : String) : IO Unit := do
  let a := Atom.mk "sender_matters" []
  let b ← load "experiments/scale/handover.parts"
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

def board (solver : String) : IO Unit := do
  let source ← IO.FS.readFile "experiments/scale/board.law"
  let b ← IO.ofExcept (Text.read source)
  let m ← IO.ofExcept b.build
  let general := source ++ "assume every v:Voter (not (supports(v) and objects(v)))\n"
  expectLimit (Text.read general >>= Book.build) "assumptions — query needs 20 Boolean parameters"
  let extra := "define possible()\n  under Test if across some record (separate())\n"
  expectLimit (m.ask ⟨"separate",[]⟩) "query needs 20 Boolean parameters"
  expectLimit (Text.read (source ++ extra) >>= Book.build) "across needs 20 parameters"
  for (name,expected) in [("separate",true),("impossible",false)] do
    let a := Atom.mk name []
    IO.ofExcept (m.checkTarget a)
    IO.println a
    unless (← search solver m (.cell a) true) == expected do throw (IO.userError "bad board result")

def petitions (n : Nat) : String :=
  let members := (List.range n).map fun i => s!"m{i}"
  "type Member = " ++ String.intercalate ", " members ++ "\ninput signed(Member) open\n"

def anySigner := "define filed()\n  under One for x:Member if signed(x)\n"

def constrained (solver : String) : IO Unit := do
  let n := 100
  let source := petitions n ++ "assume count x:Member (signed(x)) = 1\n" ++ anySigner
  expectLimit (Text.read source >>= Book.build) "assumptions — query needs 100 Boolean parameters"
  -- Build a valid settled record, then vary the editable cells together.
  -- This asks the editor's question and leaves the build limit intact.
  let sample := source.replace " open\n" " closed\nyes signed(m0)\n"
  let (m,warning) ← IO.ofExcept (Text.read sample >>= Book.editableModel)
  let edits := m.admissible.vars.eraseDups
  unless warning.isNone && edits.length == n && edits.all (· matches .fixed ..) do
    throw (IO.userError "expected adjustable signatures")
  let a := Atom.mk "filed" []
  IO.ofExcept (m.checkTarget a)
  IO.println "Exactly one signer, varying editable facts"
  for v in [true,false] do
    unless (← search solver m (.cell a) v (edits := edits)) == v do
      throw (IO.userError "expected a filing on every admitted record")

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

end Search

open Search in
def main (args : List String) : IO Unit := do
  if let [solver,path,question] := args then return ← inspectPort solver path question
  let [solver] := args | throw (IO.userError "expected solver [BOOK 'question(...)']")
  checkArithmetic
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
