import Law.Examples.Survivorship
import Law.Examples.Quorum
import Law.Publish

open Law

/-- Emit a book with no input text. -/
def main (args : List String) : IO Unit := do
  let b ← match args with
    | ["survivorship"] => pure Examples.Survivorship.disputed
    | ["quorum"] => pure Examples.Quorum.book
    | _ => throw (IO.userError "expected survivorship or quorum")
  match Text.write b with
  | .ok text => IO.print text
  | .error e => throw (IO.userError e)
