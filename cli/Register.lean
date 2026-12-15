import Law.Across
open Law.Register Law.Fields

private def get (x : Except String α) : IO α :=
  match x with
  | .ok v => pure v
  | .error msg => throw (IO.userError msg)

private def summary (post : Law.Across.Post) (trace : Law.Across.Trace) : IO Unit := do
  IO.println "Across readings"
  for a in trace.shared do IO.println ("  " ++ a.text)
  for h in trace.finalHits do IO.println ("  " ++ h.label ++ " — " ++ h.conclusion.text)
  if let (some s, some out) := (post.schedule,trace.statement) then
    IO.println s!"{s.label} — {s.amount} {s.unit}"
    for c in out.entries do IO.println s!"  {c.onResult.text} — {c.amount}"
    IO.println s!"  Return — {out.returned} ({s.unit})"

private def across (src : String) : IO Unit := do
  let doc ← get (Law.Across.load src)
  let trace ← get doc.run
  for (r,report) in doc.source.rows.zip trace.reports do
    IO.println ("Reading " ++ Law.Draft.quote r.name)
    for h in report.results.getD [] do
      let why := h.binding.filter fun (k,_) =>
        (doc.source.localRules.outputs.find? (·.name == h.conclusion.name)).all (!·.args.contains k)
      let extra := if why.isEmpty then "" else
        " via " ++ String.intercalate ", " (why.map fun (k,x) => k ++ " = " ++ Law.Draft.quote x)
      IO.println ("  " ++ h.label ++ " — " ++ h.conclusion.text ++ extra)
  summary doc.source.post trace

def main (args : List String) : IO Unit := do
  if let ["pack",r,f,w] := args then
    let d ← get (Law.Framework.pack (← IO.FS.readFile r) (← IO.FS.readFile f) (← IO.FS.readFile w))
    return ← IO.println d.source.text
  if let ["check",path] := args then
    let src ← IO.FS.readFile path
    if src.startsWith "For each reading" then
      let doc ← get (Law.Across.load src)
      discard <| get doc.run
      return ← IO.println doc.source.text
    if src.contains ("\n\n" ++ Law.Across.header ++ "\n") then
      let doc ← get (Law.Across.attach src)
      return ← IO.println (Law.Across.attachedText doc.base.source doc.post)
    return ← IO.println (← get (Law.Framework.load src)).source.text
  if let [path] := args then return ← across (← IO.FS.readFile path)
  if let [path,t,k] := args then
    let src ← IO.FS.readFile path
    if src.contains ("\n\n" ++ Law.Across.header ++ "\n") then
      let doc ← get (Law.Across.attach src)
      let some now := t.toNat? | throw (IO.userError "invalid observation time")
      let some through := k.toNat? | throw (IO.userError "invalid coverage")
      let trace ← get (doc.run now through)
      for r in trace.reports do
        IO.println (selectedText r.evidence)
        for h in r.results.getD [] do IO.println ("  " ++ h.label ++ " — " ++ h.conclusion.text)
      return ← summary doc.post trace
  let (exec,t,k,decision) ← match args with
    | [path,t,k] => do
      let d ← get (Law.Framework.load (← IO.FS.readFile path))
      pure (d.run,t,k,d.source.decision)
    | [rules,fields,spec,t,k] => do
      let run := Law.Handoff.study (← IO.FS.readFile rules) (← IO.FS.readFile fields) (← IO.FS.readFile spec)
      pure (run,t,k,none)
    | _ => throw (IO.userError "register pack RULES FIELDS WINDOW | check FILE | FILE | FILE AS_OF THROUGH | RULES FIELDS WINDOW AS_OF THROUGH")
  let some now := t.toNat? | throw (IO.userError "invalid observation time")
  let some through := k.toNat? | throw (IO.userError "invalid coverage")
  let reports ← get (exec now through)
  IO.println s!"Close of {now}, register complete through {through}."
  for r in reports do
    IO.println (selectedText r.evidence)
    if r.checks.isEmpty then IO.println "  No trigger"
    for x in r.checks do
      IO.println ("  " ++ x.trigger.text)
      IO.println s!"    {x.first}–{x.last} · {x.status.text} · observed at {x.witnesses}"
      if x.status == .applies then IO.println ("    Derived " ++ x.subject.text)
    match r.results with
    | none => IO.println "  Downstream effects unresolved"
    | some [] => IO.println "  No downstream effect"
    | some xs => for h in xs do IO.println ("  " ++ h.label ++ " — " ++ h.conclusion.text)
  if let some d := decision then
    match d.answer reports with
    | some answer => IO.println (Law.Draft.quote d.label ++ " — " ++ Law.Draft.quote answer)
    | none => IO.println (Law.Draft.quote d.label ++ " — unresolved")
