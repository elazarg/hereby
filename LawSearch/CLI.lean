import LawSearch.Challenges
import LawSearch.Reference
import Lean.Util.Path

/-! Command selection and rendering for the main and experimental runners. -/
namespace Law.Scale

/-- A fresh solver is an evidence producer for the same checked clauses.
    No backend selection silently changes the method or relabels evidence. -/
inductive Backend where
  | reference
  | sat (solver : Search.Solver) (compact : Bool)
  | diagram

def Backend.engine : Backend → Option Engine
  | .reference => none
  | .sat s compact => some (Scale.sat s compact)
  | .diagram => some Scale.diagram

def select (args : List String) (bundled : Option String := none) : IO (Backend × List String) := do
  let "--backend" :: name :: args := args | throw (IO.userError "expected --backend reference|sat|diagram")
  if name != "sat" then
    if args.head?.any (·.startsWith "--") then throw (IO.userError "solver and scope options require --backend sat")
    if name == "reference" then return (.reference,args)
    if name == "diagram" then return (.diagram,args)
    throw (IO.userError s!"unknown backend {name}")
  let mut solver := none
  let mut scopes := none
  let mut tail := args
  while tail.head?.any (·.startsWith "--") do
    let flag :: value :: more := tail | throw (IO.userError "missing solver or scope argument")
    if value.isEmpty || value.startsWith "--" then throw (IO.userError s!"missing value for {flag}")
    match flag with
    | "--solver" =>
      if solver.isSome then throw (IO.userError "repeated --solver")
      solver := some value
    | "--scopes" =>
      if scopes.isSome then throw (IO.userError "repeated --scopes")
      unless ["diagram","expand"].contains value do throw (IO.userError "expected --scopes diagram|expand")
      scopes := some value
    | _ => throw (IO.userError s!"unknown solver option {flag}")
    tail := more
  let s ← match solver.getD "cadical" with
    | "cadical" => do
      let exe ← match bundled with
        | some path => pure path
        | none => do pure ((← Lean.findSysroot) / "bin" / "cadical").toString
      pure (Search.Solver.cadical exe)
    | exe => pure (Search.Solver.external exe)
  return (.sat s (scopes == some "diagram"),tail)

private def verify (engine : Engine) (a : Compose.Assembly) (spec : Option String) : IO UInt32 := do
  let b ← IO.ofExcept a.book.elaborate
  let contracts ← match spec with
    | some file => do pure [(file,← IO.ofExcept (Text.read (← IO.FS.readFile file)))]
    | none => pure a.contracts
  if contracts.isEmpty then throw (IO.userError "no attached contracts, specify a contract file")
  let mut failed := false
  for (name,contract) in contracts do
    let report ← try engine.counterexample b contract
      catch err => throw (IO.userError s!"{name} — {err}")
    if spec.isNone then IO.println name
    IO.println s!"matched {report.signatures} signatures · {engine.name}"
    for (property,n) in report.passed do
      IO.println s!"  {property} · {n} {if n == 1 then "tuple" else "tuples"} · no counterexample"
    for (a,on) in report.failures do
      IO.println s!"contract failed at {a} · replayed"
      for (p,v) in on do IO.println s!"  {p} = {v}"
      failed := true
    if report.failures.isEmpty then
      if report.refutations == 0 then IO.println "no property tuples to test"
      else IO.println s!"No counterexample in the encoding · {engine.refutation report.refutations}"
  return if failed then 2 else 0

private def preserve (engine : Option Engine) (b : Book) (r : Observations.Request) : IO UInt32 := do
  if let some e := engine then
    if let some d ← e.preserve b r then
      IO.println d.render
      return 2
    IO.println s!"{e.name} · no separating pair · {e.refutation 1}"
    return 0
  let report ← IO.ofExcept (Observations.prepare b r.summary r.questions r.grounds >>= Observations.Task.check)
  IO.println report.render
  return if report.difference.isSome then 2 else 0

/-- A symbolic check does not count the records or their images. -/
private def forget (engine : Engine) (b : Book) (result : String) (cols : List String) (json : Bool) : IO Unit := do
  let d ← engine.forget b result cols
  if json then
    IO.println (Lean.Json.mkObj [("backend",Lean.toJson engine.name),
      ("difference",Lean.toJson d)]).compress
  else
    match d with
    | some pair => IO.println s!"{engine.name} · replayed · {pair.render}"
    | none => IO.println s!"{engine.name} · no separating pair · {engine.refutation 1}"

/-- Common commands. The caller supplies the reader, so assemblies,
    lexicons and inherited contracts keep their ordinary meaning. -/
def check (backend : Backend) (load : String → IO Compose.Assembly)
    (args : List String) : IO UInt32 := do
  match args with
  | "verify" :: file :: names =>
    unless names.length ≤ 1 do throw (IO.userError "expected verify BOOK [CONTRACT]")
    let a ← load file
    if let some e := backend.engine then return ← verify e a names.head?
    if let [spec] := names then
      let b ← IO.ofExcept a.book.elaborate
      let contract ← IO.ofExcept (Text.read (← IO.FS.readFile spec))
      let result ← IO.ofExcept (b.verify contract)
      for line in result.lines do IO.println line
      return if result.passed then 0 else 2
    let results ← IO.ofExcept a.verify
    for (name,result) in results do
      IO.println name
      for line in result.lines do IO.println ("  " ++ line)
    return if results.all (·.2.passed) then 0 else 2
  | "forget" :: file :: result :: columns =>
    let json := columns.getLast? == some "--json"
    let cols := if json then columns.dropLast else columns
    let b := (← load file).book
    if let some e := backend.engine then forget e b result cols json
    else
      let report ← IO.ofExcept (Projection.check b result cols)
      IO.println (if json then (Lean.toJson report).compress else report.render)
    return 0
  | "preserve" :: rest =>
    let r ← IO.ofExcept (Observations.parse rest)
    preserve backend.engine (← load r.path).book r
  | _ => throw (IO.userError "expected verify, forget or preserve after backend options")

end Law.Scale
