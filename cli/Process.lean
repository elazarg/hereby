import Law.Protocol
open Law.Procedure Law.Fields Law.Draft Law.Questions

private def get (x : Except String α) : IO α :=
  match x with
  | .ok v => pure v
  | .error msg => throw (IO.userError msg)

private def walk (s : State) : List String → IO State
  | [] => pure s
  | m :: r :: tl => do walk (← get (s.play ⟨m,r⟩)) tl
  | [_] => throw (IO.userError "each step needs its reply")

private def report (p : PolicyDoc) (s : State) : IO Unit := do
  IO.println s!"{s.records.length} compatible records"
  for c in s.records do
    let hits := c.hits.filter (·.conclusion.name == p.relation)
    let desc := if hits.isEmpty then "no support" else match p.target with
    | .existsResult => "supported"
    | .tuples => String.intercalate " / " ((hits.map (·.conclusion.text)).eraseDups)
    | .grounds => String.intercalate " / " ((hits.map fun h =>
        h.label ++ " — " ++ h.conclusion.text).eraseDups)
    IO.println ("  " ++ selectedText c.evidence ++ " → " ++ desc)
  for r in p.routes s do IO.println ("Closure available — " ++ r)
  for (g,name) in [(Goal.know,"Determine the result"),(.finish,"Determine or close")] do
    match cost p g s with
    | none => IO.println (name ++ " — no guarantee")
    | some k =>
      IO.println (name ++ s!" — worst case {k}")
      if k > 0 then
        for m in s.menu do
          if (m.replies s).all (fun r => within p g (k-1) (s.next m r)) then
            IO.println ("  Can start with " ++ quote m.name)
  for m in s.remaining do
    let unmet := m.gates.filter (fun g => !g.holds s)
    if unmet.isEmpty then
      IO.println ("Open — " ++ m.header ++ " → " ++ String.intercalate ", " (m.replies s))
    else
      IO.println ("Blocked — " ++ m.header)
      for g in unmet do IO.println g.text

def main (args : List String) : IO Unit := do
  let sorted := args.head? == some "--sorts"
  let cmd :: rules :: fields :: steps :: path := args.drop (if sorted then 1 else 0)
    | throw (IO.userError "process [--sorts] check|review RULES FIELDS STEPS [STEP REPLY]…")
  let (p,s) ← get (prepare (← IO.FS.readFile rules) (← IO.FS.readFile fields)
    (← IO.FS.readFile steps) (if sorted then .sorts else .roles))
  match cmd,path with
  | "check",[] => IO.println p.text
  | "review",_ => report p (← walk s path)
  | _,_ => throw (IO.userError "expected check, or review followed by optional step and reply pairs")
