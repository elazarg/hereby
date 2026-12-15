import Law.Review

open Law.Fields Law.Questions Law.Rel

private def get (x : Except String α) : IO α :=
  match x with
  | .ok v => pure v
  | .error msg => throw (IO.userError msg)

private def showHits (hits : List Hit) :=
  if hits.isEmpty then "no support"
  else String.intercalate " / " ((hits.map fun h => h.label ++ " — " ++ h.conclusion.text).eraseDups)

private def result (c : Case) (rel : String) (t : Target) : String :=
  let hits := c.hits.filter (·.conclusion.name == rel)
  if hits.isEmpty then "no support"
  else match t with
  | .existsResult => "supported"
  | .tuples => String.intercalate " / " ((hits.map (·.conclusion.text)).eraseDups)
  | .grounds => showHits hits

private def index (menu : List String) : IO Nat := do
  for (s,i) in menu.zipIdx do IO.println s!"  {i+1}. {s}"
  IO.print "Choice (number) > "
  (← IO.getStdout).flush
  let line ← (← IO.getStdin).getLine
  let some n := line.trimAscii.toString.toNat? | throw (IO.userError "expected a number")
  if n < 1 || n > menu.length then throw (IO.userError "number outside menu")
  return n-1

private def ask (fs : List Field) (rows : List Case) (out : String) (t : Target)
    (fine : Bool) : IO Unit := do
  let p := problem fs fine out t
  if p.menu.length > 5 || rows.length > 32 then throw (IO.userError "planner limit exceeded")
  let some best := p.minimum rows | throw (IO.userError "no certified plan")
  IO.println s!"{t.text} for {out}. Worst case {best.cost}."
  let mut rs := rows
  for i in [0:best.cost] do
    if p.settled rs then break
    let q :: _ := p.starts rs (best.cost-i) | throw (IO.userError "no next question")
    IO.println q.text
    let opts := p.replies rs q
    let k ← index (opts.map fun a => match q with
      | .field _ => if a.isEmpty then "none" else namesText a
      | .member .. => if a.isEmpty then "no" else "yes")
    let some ans := opts[k]? | throw (IO.userError "unknown answer")
    rs := p.branch rs q ans
  let c :: _ := rs | throw (IO.userError "impossible answers")
  unless p.settled rs do throw (IO.userError "unsettled answer")
  IO.println s!"{rs.length} compatible records. {result c out t}"

def main (args : List String) : IO Unit := do
  let s := args.head? == some "--sorts"
  let cmd :: rules :: evidence :: more := (if s then args.drop 1 else args)
    | throw (IO.userError "decide [--sorts] review|trace|check|ask RULES FIELDS [field|member some|tuples|grounds]")
  let d ← get (Law.Review.load (← IO.FS.readFile rules) (← IO.FS.readFile evidence)
    (if s then .sorts else .roles))
  let (raw,rs) ← get (Law.Review.run d)
  match cmd, more with
  | "check",[] =>
    IO.println d.spec.text.1
    IO.println d.spec.text.2
  | "review",[] => IO.println (← get (Law.Questions.describe d.doc d.spec.evidence rs))
  | "trace",[] =>
    for (before,c) in raw.zip rs do
      IO.println (selectedText c.evidence)
      if before.hits != c.hits then IO.println ("  All matches — " ++ showHits before.hits)
      IO.println ("  Operative — " ++ showHits c.hits)
  | "ask",[access,goal] =>
    unless ["member","field"].contains access do throw (IO.userError "expected field or member")
    let t ← match goal with
      | "some" => pure Target.existsResult
      | "tuples" => pure Target.tuples
      | "grounds" => pure Target.grounds
      | _ => throw (IO.userError "expected some, tuples or grounds")
    let outputs := d.doc.body.outputs.map Atom.name
    let ix ← if outputs.length == 1 then pure 0 else do
      IO.println "Choose the result relation."
      index outputs
    let some out := outputs[ix]? | throw (IO.userError "missing relation")
    ask d.spec.evidence.fields rs out t (access == "member")
  | _,_ => throw (IO.userError "expected review, trace, check, or ask with an access method and goal")
