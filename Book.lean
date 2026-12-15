import Law.Hebrew
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main (args : List String) : IO Unit := do
  let usage := IO.userError "lawbook [--he|--en] check|run|articles|expand|shorten FILE [EVIDENCE] [at NOW THROUGH]"
  let (requested,args) : Option Surface.Language × List String := match args with
    | "--he" :: more => (some .he, more)
    | "--en" :: more => (some .en, more)
    | _ => (none,args)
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
  let d ← get (Surface.read src)
  let lang := requested.getD (Surface.detect src)
  match cmd with
  | "articles" => IO.println (← get (Surface.articles d lang)).text
  | "shorten" => IO.println (← get (Surface.print d lang)).text
  | "expand" => IO.println (← get (Surface.print d lang true)).text
  | "check" =>
    if d.plan.middle.isNone || cut.isSome then discard <| get (d.run cut)
    IO.println (← get (Surface.print d lang)).text
  | "run" => IO.println (Surface.explain lang (← get (d.run cut)) d)
  | _ => throw usage
