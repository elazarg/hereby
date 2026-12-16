import Law
open Law Law.Development

def main (args : List String) : IO Unit := do
  match args with
  | ["read", path] =>
    let input ← IO.FS.readFile path
    let content := (input.dropSuffix "\n").toString
    match English.read? content with
    | none => throw (IO.userError "expected a canonical English rule book")
    | some rules => IO.println (repr rules)
  | [] | ["print"] =>
    let some checked := English.publish? examples
      | throw (IO.userError "cannot publish the example book")
    IO.println (English.text checked)
    if args.isEmpty then
      IO.println "\nSupport across the supplied worlds"
      for (q, answer) in demo do
        let t := match answer with
          | .ok .always => "all"
          | .ok .never => "none"
          | .ok .varies => "some"
          | .error e => e
        IO.println s!"{q} — {t}"
      IO.println "\nIssue without consultation, redeem, redeem again"
      let s := History.run 1 [.issue "A" false, .redeem "A", .redeem "A"]
      IO.println (repr s.log.reverse)
  | _ => throw (IO.userError "usage: law [print | read FILE]")
