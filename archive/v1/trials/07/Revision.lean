import Law.Archive

open Law.Testimony
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)
def check (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)
def read (p : String) := IO.FS.readFile ("trials/07/" ++ p)

def expected (r : Review) (answers : List Bool) : Bool :=
  ((r.retained.map fun x => !x.hits.isEmpty).eraseDups).mergeSort == answers

def kept (r : Review) (id : String) : Bool :=
  !r.retained.isEmpty && r.retained.all fun x =>
    (support r.current x).any (·.id == id)

def clerk (r : Review) (src : String) : Bool :=
  r.current.any fun s => s.bySource == src

#print axioms Law.Archive.expired
#print axioms Law.Archive.unbounded
#print axioms Law.Archive.injective

def main : IO Unit := do
  let rules ← read "estate.rules"
  let base ← read "estate.record"
  let frozen ← get (prepare rules base (← read "new-order.statements"))
  let bad := frozen.atTime 6 6
  check (kept bad "first clerk" && !kept bad "listed only") "lost original misattribution"
  IO.println "Frozen later order — day 6 wrongly keeps the first clerk's report, rejecting the second."
  for (key,old,now,whose) in [("correction-ontario",true,true,"listed only"),
      ("new-order",true,false,"listed only"),("verified",false,false,"first clerk")] do
    let src ← read (key ++ ".archive")
    let study ← get (Law.Archive.prepare rules base src)
    check (study.source.doc.text ++ "\n" == src) "archive text"
    let run := fun d k => get (study.atTime d k)
    let yesterday ← run 4 4
    let past ← run 4 6
    let today ← run 6 6
    check (expected (← run 1 6) [false] && expected (← run 2 6) [true]) "earlier reconstruction"
    check (expected yesterday [false,true] && clerk yesterday "Clerk 1" && clerk yesterday "Clerk 2")
      "what was known then"
    check (expected past [old] && expected today [now] && kept past whose &&
      kept past "first clerk" != kept past "listed only") "winner at earlier date"
    check (!clerk today "Clerk 1" && !clerk today "Clerk 2" && kept today "reading A" &&
      clerk today "Jo" && clerk today "Pat") "wrong source for day 6"
    IO.println s!"{key} — day 4 keeps {whose}, neither clerk supplies day 6, grounds and witnesses persist."
    if key == "correction-ontario" then
      check (expected (← run 7 6) [false,true]) "absence beyond the docket's coverage"
      IO.println "Day 7 remains open given only negative docket evidence through day 6."
  let twin ← get (Law.Archive.prepare rules (← read "twin.record") (← read "twin.archive"))
  for day in [1,2] do
    let r ← get (twin.atTime day 6)
    check (expected r [day == 2] && r.retained.all fun row =>
      row.answers.lookup "motion" == some false && row.answers.lookup "assurance" == some false)
      "premature grounds or motion"
  for day in [3,4,5,6] do
    let r ← get (twin.atTime day 6)
    check (expected r [true] && r.retained.all fun row =>
      row.answers.lookup "Twin confirmed" == some (decide (5 ≤ day))) "twin's dated order"
  IO.println "Twin's order starts on day 5 only. Ren's bar persists."
  let old ← read "attempted.statements"
  let tooMany := old.replace "Statement \"identification\"" (String.join
    ((List.range 4).map fun i => s!"Statement \"copy{i}\" by \"Jo\" recorded 2 effective from 2\n  Yes \"visitor is Ren\"\n")
    ++ "Statement \"identification\"")
  let stress ← get (Law.Archive.prepare rules base tooMany)
  match stress.atTime 4 4 with
  | .error msg => check (msg == "demo limit of eight active statements") "active cap"
  | _ => throw (IO.userError "no cap")
  for extra in ["Limit \"typo\" through day 5","Limit \"first clerk\" through day 1",
      "Limit \"first clerk\" through day 4\nLimit \"first clerk\" through day 4"] do
    match Law.Archive.prepare rules base (old ++ extra) with
    | .error _ => pure ()
    | _ => throw (IO.userError "invalid archive")
  IO.println "Unknown, empty and duplicate spans rejected. Search bound enforced on active statements."
