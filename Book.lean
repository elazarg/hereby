import Law.Projection
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main (args : List String) : IO Unit := do
  let usage := IO.userError "lawbook check|run|expand|shorten FILE [EVIDENCE] [at NOW THROUGH]"
  let cmd :: file :: rest := args | throw usage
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
  let d ← get (readPage src)
  match cmd with
  | "shorten" => IO.println (← get (page d)).text
  | "expand" => IO.println (← get (page d true)).text
  | "check" =>
    if d.plan.middle.isNone || cut.isSome then discard <| get (d.run cut)
    IO.println (← get (page d)).text
  | "run" => IO.println ((← get (d.run cut)).text d)
  | _ => throw usage
