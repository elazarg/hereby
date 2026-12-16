import Law.Questions

open Law.Fields Law.Questions Law.Rel

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

private def verdict (c : Case) (relation : String) (t : Target) : String :=
  let hits := c.hits.filter (·.conclusion.name == relation)
  if hits.isEmpty then "no support"
  else if t == .existsResult then "supported"
  else String.intercalate " / " ((hits.map fun h =>
    h.conclusion.text ++ if t == .grounds then " under " ++ h.label else "").eraseDups)

private def tree (p : Problem Case Question Names) (relation : String) (t : Target)
    (rows : List Case) (fuel : Nat) (indent : String) : IO Unit := do
  let x :: _ := rows | throw (IO.userError "empty strategy branch")
  if p.settled rows then
    IO.println (indent ++ verdict x relation t)
    return
  match fuel with
  | 0 => throw (IO.userError "unresolved leaf")
  | n+1 =>
    let q :: _ := p.starts rows (n+1) | throw (IO.userError "missing query")
    IO.println (indent ++ q.text)
    for a in p.replies rows q do
      let answer := match q with
        | .field _ => if a.isEmpty then "none" else Law.Rel.namesText a
        | .member .. => if a.isEmpty then "no" else "yes"
      IO.println (indent ++ "  " ++ answer)
      tree p relation t (p.branch rows q a) n (indent ++ "    ")

def main (args : List String) : IO Unit := do
  let sorted := args.head? == some "--sorts"
  let cmd :: rules :: file :: more := (if sorted then args.drop 1 else args)
    | throw (IO.userError "fields [--sorts] check|review|trace|plan RULES FILE [field|member some|tuples|grounds]")
  let doc ← get (Law.Rel.load (← IO.FS.readFile rules) (if sorted then .sorts else .roles))
  let f := (← get (Law.Fields.load (← IO.FS.readFile file))).file
  let rs ← get (Law.Fields.evaluate doc f)
  match cmd, more with
  | "check", [] => IO.println f.text
  | "review", [] => IO.println (← get (Law.Questions.describe doc f rs))
  | "trace", [] =>
    for x in rs do
      IO.println (selectedText x.evidence)
      if x.hits.isEmpty then IO.println "  no supporting rule"
      for h in x.hits do IO.println s!"  {h.label} — {h.conclusion.text}"
  | "plan", [access,goal] =>
    unless ["field","member"].contains access do throw (IO.userError "expected field or member")
    let t ← match goal with
      | "some" => pure Target.existsResult
      | "tuples" => pure Target.tuples
      | "grounds" => pure Target.grounds
      | _ => throw (IO.userError "expected some, tuples or grounds")
    for out in doc.body.outputs do
      let p := problem f.fields (access == "member") out.name t
      if p.menu.length > 5 || rs.length > 32 then throw (IO.userError "planner limit exceeded")
      let some opt := p.minimum rs | throw (IO.userError "no certified plan")
      IO.println s!"{t.text} for {out.name} — worst case {opt.cost}"
      tree p out.name t rs opt.cost "  "
  | _, _ => throw (IO.userError "expected check, review, trace, or plan with access and goal")
