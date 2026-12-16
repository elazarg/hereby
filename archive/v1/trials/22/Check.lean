import Law.AuditReport
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def profile (text : String) (method ending duration : Bool) : String := Id.run do
  let mut s := text
  if method then s := s.replace "No \"calendar" "Yes \"calendar"
  for (required,name) in [(ending,"DTEND"),(duration,"DURATION")] do
    if required then
      s := s.replace "\nField " ("\nYes \"client requires property\" for \"exporter\", \"" ++ name ++ "\"\nField ")
  return s

def main : IO Unit := do
  let book ← IO.FS.readFile "examples/calendar/event.book"
  let mut checks := 0
  for mask in [:8] do
    let method := mask.testBit 0
    let ending := mask.testBit 1
    let duration := mask.testBit 2
    let d ← get (Surface.read (profile book method ending duration))
    let search ← get (Planning.search d)
    let mut seen := #[]
    let mut count := 0
    for plan in search.candidates do
      let [(_,props)] := plan.choices | throw (IO.userError "expected one field")
      let has := fun p => props.contains p
      let required := has "DTSTAMP" && has "UID" && (method || has "DTSTART")
      let client := (!ending || has "DTEND") && (!duration || has "DURATION")
      let permitted := required && client && !(has "DTEND" && has "DURATION")
      unless plan.failed.isEmpty == permitted do throw (IO.userError s!"mask {mask}, plan {props}")
      seen := seen.push props
      if permitted then count := count + 1
      checks := checks + 1
    unless seen.toList.eraseDups.length == 32 do throw (IO.userError "missing property sets")
    let expected := (if ending && duration then 0 else if ending || duration then 1 else 3) *
      (if method then 2 else 1)
    unless expected == count do throw (IO.userError "wrong number of plans")
    match search.answer with
    | .witness _ => unless expected > 0 do throw (IO.userError "unexpected witness")
    | .blocked core _ =>
      unless expected == 0 && core.length == 3 &&
          core.all (fun a => ["DTEND","DURATION"].contains a.matter) do
        throw (IO.userError "failed to isolate the end properties")
    if expected == 0 then
      let (report,_) := Surface.planReport .en search
      if report.contains "Also fails" then throw (IO.userError "unnecessary collateral failure")
      let examples := (report.splitOn "\n").filter (·.contains "Meets the rest")
      unless examples.length == 3 && examples.all (fun line =>
          line.contains "DTSTAMP" && line.contains "UID" && (method || line.contains "DTSTART")) do
        throw (IO.userError "witness lost unrelated required properties")
    let p ← get (Surface.print d .he true)
    let back ← get (Surface.read p.text)
    unless (← get (Surface.articles back .en)).text ++ "\n" == profile book method ending duration do
      throw (IO.userError "bilingual recovery failed")
  IO.println s!"Trial 22 passed. {checks} property sets across eight profiles, exact outcomes and bilingual recovery."
