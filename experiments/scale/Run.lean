import Search
import Reference
import Portable

open Law

namespace Scale

inductive Backend where
  | reference
  | sat (solver : Search.Solver)
  | diagram

def usage := "check.sh [--backend reference|sat|diagram] [--solver cadical|EXECUTABLE] " ++
  "(BOOK 'question(...)' [OPTIONS] | verify BOOK CONTRACT | preserve " ++ Observations.usage ++ ")"

/-- The backend chooses the operation. Only the SAT backend needs a
    clause solver. Do not silently ignore a solver or choose a fallback. -/
def select (bundled : String) (args : List String) : Except String (Backend × List String) := do
  let (name,args) := match args with
    | "--backend" :: name :: rest => (name,rest)
    | _ => ("sat",args)
  match name,args with
  | "sat","--solver" :: solver :: rest =>
    let s := if solver == "cadical" then Search.Solver.cadical bundled
      else Search.Solver.external solver
    return (.sat s,rest)
  | _,"--solver" :: _ => throw "--solver requires the SAT backend and an executable or cadical"
  | "sat",_ => return (.sat (Search.Solver.cadical bundled),args)
  | "reference",_ => return (.reference,args)
  | "diagram",_ => return (.diagram,args)
  | _,_ => throw s!"unknown backend {name}"

def options : List String → Except String Law.Options
  | [] => return {}
  | flag :: name :: rest => do
    let o ← options rest
    match flag with
    | "--all" => return {o with hide := name :: o.hide}
    | "--some" => return {o with someOf := name :: o.someOf}
    | "--vary" => return {o with vary := name :: o.vary}
    | "--without" => return {o with repeal := name :: o.repeal}
    | _ => throw usage
  | _ => throw usage

def preserve (backend : Backend) (r : Observations.Request) : IO UInt32 := do
  match backend with
  | .reference =>
    let report ← IO.ofExcept (← r.load).check
    IO.println report.render
    return if report.difference.isSome then 2 else 0
  | .sat solver =>
    let b ← Observations.load r.path
    let req ← IO.ofExcept (b.requestRelations (r.summary ++ r.questions).eraseDups)
    let m ← IO.ofExcept (← Search.admit solver req).expand
    let t ← IO.ofExcept (Observations.prepareOn m r.summary r.questions r.grounds
      (b.evidence.map Prod.fst))
    if let some d ← Search.separate solver t then
      IO.println d.render
      return 2
    IO.println "No separating pair in the SAT encoding · refutation checked"
    return 0
  | .diagram => throw (IO.userError "preserve supports reference or sat")

def verify (backend : Backend) (path spec : String) : IO UInt32 := do
  let book ← IO.ofExcept (← Observations.load path).elaborate
  let test ← IO.ofExcept (Text.read (← IO.FS.readFile spec))
  match backend with
  | .reference =>
    let report ← IO.ofExcept (book.verify test)
    for line in report.lines do IO.println line
    return if report.passed then 0 else 2
  | .sat solver =>
    let report ← Search.counterexample solver book test
    IO.println s!"matched {report.signatures} signatures"
    if let some (a,on) := report.failure then
      IO.println s!"contract failed at {a} · replayed"
      for (p,v) in on do IO.println s!"  {p} = {v}"
      return 2
    if report.refutations == 0 then IO.println "no property tuples to test"
    else IO.println s!"No counterexample in the SAT encoding · {report.refutations} refutations checked"
    return 0
  | .diagram => throw (IO.userError "verify supports reference or sat")

def ask (backend : Backend) (file question : String) (flags : List String) : IO Unit := do
  let b ← Observations.load file
  let a ← IO.ofExcept (Text.atom question)
  let req ← IO.ofExcept (b.requestFor [a])
  let json := flags.getLast? == some "--json"
  let o ← IO.ofExcept (options (if json then flags.dropLast else flags))
  match backend with
  | .reference =>
    let m ← IO.ofExcept (← IO.ofExcept req.reference).expand
    let reply ← IO.ofExcept (m.answer a o)
    if json then
      IO.println (Law.Output.answerJson reply (some (← IO.ofExcept (m.why a o)))).compress
    else
      IO.println s!"domain {reply.domain.render}\nanswer {reply.condition.render}"
  | .sat solver =>
    if json then throw (IO.userError "SAT returns witnesses, use diagram or reference for JSON")
    let m ← IO.ofExcept (← Search.admit solver req).expand
    let yes ← Search.search solver m (.cell a) true o (showRecord := true)
    let no ← Search.search solver m (.cell a) false o (showRecord := true)
    unless yes || no do throw (IO.userError "neither polarity found in an admitted model")
  | .diagram =>
    let s ← IO.ofExcept (Diagram.admit req)
    let ports := Wire.cell a :: s.grounds.map Wire.ground
    let d ← IO.ofExcept (Diagram.interpret s ports o)
    if json then
      IO.println (← IO.ofExcept (d.encode a s.grounds o)).compress
    else
      let some root := d.outputs.head? | throw (IO.userError "no diagram output")
      let answer ← IO.ofExcept (d.classify root)
      IO.println s!"{answer} · {d.store.nodes.size} diagram nodes allocated · use --json for conditions"

def run (args : List String) : IO UInt32 := do
  let bundled :: rest := args | throw (IO.userError usage)
  if rest == ["--help"] then IO.println usage; return 0
  let (backend,request) ← IO.ofExcept (select bundled rest)
  match request with
  | "preserve" :: args => preserve backend (← IO.ofExcept (Observations.parse args))
  | ["verify",path,spec] => verify backend path spec
  | file :: question :: flags => ask backend file question flags; return 0
  | _ => throw (IO.userError usage)

end Scale

def main (args : List String) : IO UInt32 := do
  try Scale.run args catch e =>
    IO.eprintln (toString e)
    return 1
