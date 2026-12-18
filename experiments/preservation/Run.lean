import Preservation

namespace Preservation
open Law

private def usage := "preservation commands\n  amend BEFORE AFTER ACTION [REPORT ...] [--policy FILE.json] [--noise FINDING ...]\n  replace BOOK ACTION FROM TO [--noise FINDING ...]\n  readings BOOK ACTION [REPORT ...]\nFROM and TO are comma-separated report names or - for silence."

private def checked {α : Type} (r : Except String α) : IO α :=
  match r with
  | .ok x => pure x
  | .error e => throw (IO.userError e)

private def load (path : String) : IO Compose.Assembly := do
  if path.endsWith ".parts" then return ← Compose.load path
  return {book := ← checked (Text.read (← IO.FS.readFile path))}

private def display (name : String) (p : Choice.Problem) (origins : List Edition := []) : IO Unit := do
  if p.cases.isEmpty then
    IO.println s!"{name} · no admissible record"
    return
  let rows := p.plan
  if let some blocked := rows.find? (·.actions.isEmpty) then
    IO.println s!"{name} · no policy, blocked at {blocked.signal}"
    for c in blocked.obstruction do
      let source := (origins.find? (fun e ↦ e.2.cases.contains c)).map (·.1 ++ " ")
      IO.println s!"  {source.getD ""}{settings p.parameters c.facts} permits {c.good}"
  else
    IO.println s!"{name} · policy exists"
    for r in rows.take 8 do IO.println s!"  {r.signal} → {r.actions}"
    if rows.length > 8 then IO.println s!"  … {rows.length - 8} more replies"

private def portability (name : String) (prior : List Choice.Row) (q : Choice.Problem) : IO Unit := do
  let some result := reuse prior q.plan | do
    IO.println s!"{name} · no successful old policy to test"
    return
  if result.unseen.isEmpty && result.lost.isEmpty then
    IO.println s!"{name} · all responses carry over"
  else
    if let i :: _ := result.unseen then IO.println s!"{name} · no entry for {i}"
    if let (i,a) :: _ := result.lost then
      let some c := q.cases.find? (fun c ↦ c.reports == i && !c.good.contains a)
        | throw (IO.userError "response failed replay")
      IO.println s!"{name} · old response {i} → {a} fails at {settings q.parameters c.facts}"
      IO.println s!"  now permits {c.good}"

private def compare (t : Task) (sameSignals : Bool) (policy : Option String := none) : IO Unit := do
  IO.println s!"{t.cases.length} situations · {t.menu.length} actions"
  let noLoss := t.cases.all fun s ↦ s.old.good.all s.new.good.contains
  let noGain := t.cases.all fun s ↦ s.new.good.all s.old.good.contains
  if noLoss && !noGain then IO.println "permissions only expand"
  if noGain && !noLoss then IO.println "permissions only contract"
  if let some s := t.cases.find? (fun s ↦ s.old.good != s.new.good) then
    IO.println s!"actions differ at {settings t.parameters s.facts} · {s.old.good} → {s.new.good}"
  else IO.println "acceptable actions agree in every situation"
  let p := {problem t.cases Situation.old t.menu with parameters := t.parameters}
  let q := {problem t.cases Situation.new t.menu with parameters := t.parameters}
  display "before" p
  display "after" q
  if sameSignals then
    if let some path := policy then
      let chosen ← checked (incumbent p (← IO.FS.readFile path))
      portability "supplied policy" chosen q
    portability "universal reuse" p.plan q
    display "one policy for both" {p with cases := p.cases ++ q.cases} [("before", p), ("after", q)]
  let mut incomplete := false
  for (label, direction) in [("before → after", t), ("after → before", t.reverse)] do
    match loss direction with
    | .error msg =>
      IO.eprintln s!"{label} · {msg}"
      incomplete := true
    | .ok none => IO.println s!"{label} · preserves feasibility on all subfiles and menus"
    | .ok (some w) =>
      IO.println s!"{label} · lost decision, smallest file {w.file.length}, shortest menu for it ({w.menu.length}) {w.menu}"
      for s in w.file do
        IO.println s!"  {settings t.parameters s.facts} · replies {s.old.replies} → {s.new.replies}"
        IO.println s!"    permits {s.old.good} → {s.new.good}"
      display "  source" {problem w.file Situation.old w.menu with parameters := t.parameters}
      IO.println s!"  destination blocked at {w.blocked}"
  if incomplete then throw (IO.userError "comparison incomplete")

private def names (x : String) : List String := if x == "-" then [] else x.splitOn ","

private def noiseArgs : List String → IO Facts
  | [] => pure []
  | "--noise" :: x :: xs => do
    let names := x :: xs
    unless names.Nodup && names.all (!·.startsWith "--") do throw (IO.userError usage)
    return names.map Parameter.finding
  | _ => throw (IO.userError usage)

def run (args : List String) : IO Unit := do
  match args with
  | ["--help"] => IO.println usage
  | "amend" :: before :: after :: action :: rest =>
    let reports := rest.takeWhile (!·.startsWith "--")
    let (policy, options) := match rest.drop reports.length with
      | "--policy" :: path :: more => (some path,more)
      | more => (none,more)
    let noise ← noiseArgs options
    compare (← checked (review (← load before) (← load after) action reports noise)) true policy
  | "replace" :: book :: action :: old :: new :: rest =>
    let noise ← noiseArgs rest
    compare (← checked (replace (← load book) action (names old) (names new) noise)) false
  | "readings" :: book :: action :: reports =>
    let (p, editions) ← checked (readings (← load book) action reports)
    for (name, q) in editions do display name q
    display "one policy across admissible readings" p editions
  | _ => throw (IO.userError usage)

end Preservation

def main := Preservation.run
