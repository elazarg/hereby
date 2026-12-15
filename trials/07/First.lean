import Law.Statements
open Law.Testimony

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def check (x : Bool) (msg : String) : IO Unit := unless x do throw (IO.userError msg)
def read (s : String) := IO.FS.readFile ("trials/07/" ++ s)
def parseFile (s : String) : IO File := do
  let text ← read (s ++ ".statements")
  get (parse (text.dropSuffix "\n").toString)

def without (f : File) (id : String) :=
  {f with
    statements := f.statements.filter (·.id != id),
    withdrawals := f.withdrawals.filter (·.target != id)}

def answer (r : Review) :=
  let stops := r.retained.map fun a => a.outcomes.contains
    ⟨"must stop administering estate",["Mira","Ren"]⟩
  if stops.isEmpty then "Blocked" else if stops.all id then "Stop"
  else if stops.any id then "Open" else "Clear"

def probe (record : String) (f : File) (tests : List (Nat × Nat × String)) : IO Study := do
  let study ← get (prepare (← read "estate.rules") record f.text)
  for (day,k,expected) in tests do
    let r := study.atTime day k
    check (answer r == expected) s!"{day}/{k} wanted {expected}, found {answer r}"
    if day ≥ 2 then
      for (name,v) in [("Jo",true),("Pat",false)] do
        check (r.current.any (fun s => s.bySource == name &&
          s.claims.lookup "visitor is Ren" == some v && s.stamp.effective == 2)) name
  return study

def seen (s : Study) (day : Nat) (label : String) (b : Bool) :=
  (s.atTime day day).retained.all (fun r => r.answers.lookup label == some b)

def main : IO Unit := do
  let recd ← read "estate.record"
  let raw ← parseFile "estate"
  let a := without raw "reading B"
  let b := without raw "reading A"
  for (f,v) in [(a,"Stop"),(b,"Clear"),(raw,"Open")] do
    for rev in [false,true] do
      let g := if rev then {f with statements := f.statements.reverse} else f
      let study ← probe recd g [(1,1,"Clear"),(2,2,v)]
      if v == "Open" then check ((study.atTime 2 2).retained.length == 4) "independence"
  IO.println "1 — Clear on day 1, then Stop / Clear / Open. Reversal preserved outcomes and attribution."
  let lin ← probe recd (← parseFile "lin") [(2,2,"Clear"),(3,3,"Stop")]
  check (seen lin 2 "heard by Lin" true && seen lin 2 "heard by Mira" false &&
    seen lin 3 "heard by Mira" true && seen lin 2 "grounds for Lin" true) "Lin"
  IO.println "2 — Lin alone Clear, forward to Mira with grounds Stop."
  for (kind,want) in [("covers insurance","Clear"),("expressly covers the estate","Stop")] do
    discard <| probe (recd.replace "Yes \"applies to all purposes\"" ("Yes \"" ++ kind ++ "\""))
      a [(2,2,want)]
  discard <| probe (recd.replace "\"O\", \"Ren\"" "\"O\", \"Twin\"") a [(2,2,"Clear")]
  IO.println "3 — Insurance Clear, estate Stop, twin Clear."
  let hearing ← parseFile "hearing"
  let h ← probe (← read "hearing.record") hearing [(3,3,"Stop"),(4,4,"Stop"),(5,5,"Clear")]
  check (seen h 3 "motion" true && seen h 3 "assurance" false &&
    seen h 4 "assurance" true && seen h 5 "grounds for Mira" true) "history"
  let twin := without hearing "court order"
  let twin := {twin with withdrawals := twin.withdrawals.filter (·.target != "no order yet")}
  discard <| probe ((← read "hearing.record") ++ "Yes \"court confirmed under section 4\" for \"Twin\"\n")
    twin [(5,5,"Stop")]
  let joint := {raw with
    statements := raw.statements ++ hearing.statements.filter (·.id == "court order"),
    withdrawals := raw.withdrawals ++ [⟨"declaration only","Docket",⟨5,5⟩⟩]}
  let j ← probe recd joint [(2,2,"Open"),(5,5,"Clear")]
  check ((j.atTime 5 5).retained.length == 4) "both readings survive"
  IO.println "4 — Motion Stop, assurance Stop, order Clear, twin Stop. Both grounds readings survive."
  let correction ← parseFile "correction-ontario"
  discard <| probe recd (without correction "listed only") [(4,4,"Clear")]
  let c ← probe recd correction [(4,4,"Open"),(4,6,"Stop"),(6,6,"Stop")]
  check ((c.atTime 4 4).current.any (·.id == "first clerk") &&
    !(c.atTime 4 6).current.any (·.id == "first clerk")) "retraction"
  IO.println "5 — Accurate Clear, disputed Open, corrected Stop on both dates. Original assertion retrievable."
  discard <| probe recd (← parseFile "new-order") [(4,4,"Open"),(4,6,"Stop"),(6,6,"Clear")]
  discard <| probe recd (← parseFile "verified") [(4,4,"Open"),(4,6,"Clear"),(6,6,"Clear")]
  IO.println "6 — First order on day 6 Stop / Clear. Earlier order verified on day 6 Clear / Clear."
  match prepare (← read "estate.rules") recd (← read "attempted.statements") with
  | .error msg => check (msg == "demo limit of eight statements") msg
  | .ok _ => throw (IO.userError "miss should remain visible")
  IO.println "LIMIT — Complete ten-statement fixture rejected. Tests 5 and 6 use shorter histories."
