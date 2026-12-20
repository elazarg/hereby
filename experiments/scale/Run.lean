import LawSearch.CLI
import experiments.scale.Portable

open Law

namespace Law.Scale

def usage := "check.sh [--backend reference|sat|diagram] [--solver cadical|EXECUTABLE] " ++
  "[--scopes expand|diagram] (BOOK 'question(...)' [OPTIONS] | verify BOOK [CONTRACT] [--expect FILE] [--json] | " ++
  "forget BOOK RESULT INPUT.ROLE ... [--json] | preserve " ++ Observations.usage ++ ")"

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
  | .sat solver compact =>
    if json then throw (IO.userError "SAT returns witnesses, use diagram or reference for JSON")
    let m ← linkSAT solver compact req o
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
  let args := if rest.head? == some "--backend" then rest else "--backend" :: "sat" :: rest
  let (backend,request) ← select args (some bundled)
  if request.head?.any (["verify","forget","preserve"].contains ·) then
    return ← check backend (fun file => do
      if file.endsWith ".parts" then Compose.load file
      else return {book := ← Observations.load file}) request
  match request with
  | file :: question :: flags => ask backend file question flags; return 0
  | _ => throw (IO.userError usage)

end Law.Scale

def main (args : List String) : IO UInt32 := do
  try Scale.run args catch e =>
    IO.eprintln (toString e)
    return 1
