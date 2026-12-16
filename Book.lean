import Law.AuditReport
import Law.Steps
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def replay (file : String) (args : List String) (requested : Option Surface.Language) :
    IO UInt32 := do
  let contract :: row :: events := args |
    throw (IO.userError "lawbook replay BOOK CONTRACT READING [EVENT ...]")
  let some i := row.toNat? | throw (IO.userError "expected a reading number")
  let src ← IO.FS.readFile file
  let d ← get (Surface.read src)
  let english := fun s => (Hebrew.convert false s).toOption.getD s
  let c ← get (Steps.Contract.parse (english (← IO.FS.readFile contract)))
  let machine ← get (Steps.compile d c)
  let actions ← events.mapM fun s =>
    get (Law.Rel.needSome "expected a ground event" (signature? (english s)))
  let entries ← get (Steps.replay machine i actions)
  let he := requested.getD (Surface.detect src) == .he
  let words := if he then Hebrew.words else ({} : ReportWords)
  let text := fun a => if he then (Hebrew.convert true (signatureText a)).toOption.getD (signatureText a)
                      else signatureText a
  let mut current ← get (machine.start i)
  let sigs := d.source.computed ++ d.plan.program.outputs
  for (entry,n) in entries.zipIdx do
    IO.println ((if he then "אירוע " else "Event ") ++ toString (n+1) ++ " — " ++ text entry.event)
    if let .record _ := c.admission then
      for line in hitLines words entry.grounds sigs do IO.println line
    current := entry.after
  IO.println (if he then "מצב נוכחי" else "Current state")
  for a in current.state do IO.println ("  " ++ text a)
  IO.println (if he then "מסקנות" else "Conclusions")
  for line in hitLines words current.hits sigs do IO.println line
  return 0

private def execute (args : List String) : IO UInt32 := do
  let usage := IO.userError "lawbook [--he|--en] check|run|query|focus|impact|inspect|conflicts|plans|articles|expand|shorten FILE [TARGET for query, focus, impact or inspect] [EVIDENCE] [at NOW THROUGH]\nlawbook impact [--focus] [--pairs] FILE QUESTION [EVIDENCE] [at NOW THROUGH]\nlawbook replay BOOK CONTRACT READING [EVENT ...]"
  let (requested,args) : Option Surface.Language × List String := match args with
    | "--he" :: more => (some .he, more)
    | "--en" :: more => (some .en, more)
    | _ => (none,args)
  let (args,focused) := match args with
    | "impact" :: "--focus" :: xs => ("impact" :: xs,true)
    | _ => (args,false)
  let (args,depth) := match args with
    | "impact" :: "--pairs" :: xs => ("impact" :: xs,2)
    | _ => (args,1)
  let cmd :: file :: rest := args | throw usage
  if cmd == "replay" then return ← replay file rest requested
  let (target,rest) ← if ["query","focus","impact","inspect"].contains cmd then do
      let t :: more := rest | throw usage
      pure (some ((Hebrew.convert false t).toOption.getD t),more)
    else pure (none,rest)
  let (more,cut) ← match rest with
    | ["at",n,k] | [_,"at",n,k] => do
      let some now := n.toNat? | throw usage
      let some through := k.toNat? | throw usage
      pure (rest.dropLast.dropLast.dropLast,some (Cutoff.mk now through))
    | _ => pure (rest,none)
  let rules ← IO.FS.readFile file
  let src ← match more with
    | [] => pure rules
    | [e] => do pure ((rules.dropSuffix "\n").toString ++ "\n\n" ++ (← IO.FS.readFile e))
    | _ => throw usage
  let d ← get (Surface.read src)
  let lang := requested.getD (Surface.detect src)
  if let some t := target then
    if cmd == "focus" || focused then
      if cut.isSome then throw (IO.userError "focus is limited to results before the register")
      let some a := signature? t | throw (IO.userError "expected a ground result")
      let (text,status) ← if focused then
          pure (Surface.impactReport lang d (← get (Impact.focusedStudy d a depth)))
        else pure (Surface.queryReport lang d (← get (d.focus a)))
      IO.println (if lang == .he then "בדיקה ממוקדת בלבד" else "Focused answer · other assignments unchecked")
      IO.println text
      return status
    if cmd == "inspect" then
      let some a := signature? t
        | throw (IO.userError "expected an input or result with quoted values in signature order")
      let (text,status) := Surface.inspectionReport lang d (← get (d.inspect a cut))
      IO.println text
      return status
    let q ← get (Question.parse t)
    let (text,status) ← if cmd == "impact" then
        pure (Surface.impactReport lang d (← get (Impact.study d q cut depth)))
      else pure (Surface.responseReport lang d (← get (d.ask q cut)))
    IO.println text
    return status
  match cmd with
  | "conflicts" =>
    let (text,status) := Surface.conflictReport lang d (← get (d.conflicts cut))
    IO.println text
    return status
  | "plans" =>
    if cut.isSome then throw usage
    let (text,status) := Surface.planReport lang (← get (Planning.search d))
    IO.println text
    return status
  | "articles" => IO.println (← get (Surface.articles d lang)).text
  | "shorten" => IO.println (← get (Surface.print d lang)).text
  | "expand" => IO.println (← get (Surface.print d lang true)).text
  | "check" =>
    if d.plan.middle.isNone || cut.isSome then discard <| get (d.run cut)
    IO.println (← get (Surface.print d lang)).text
  | "run" => IO.println (Surface.explain lang (← get (d.run cut)) d)
  | _ => throw usage
  return 0

def main (args : List String) : IO UInt32 := do
  try execute args
  catch e =>
    IO.eprintln e
    return 3
