import Law.Hebrew

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main (args : List String) : IO Unit := do
  let [path] := args | throw (IO.userError "expected a generated book")
  let doc ← get (Law.Book.Surface.read (← IO.FS.readFile path))
  for row in (← get doc.run).reports do
    let some hits := row.results | throw (IO.userError "unresolved")
    let mut restored : List String := []
    for hit in hits do
      match hit.conclusion.name, hit.conclusion.args with
      | "strict performance restored", [term] => restored := term :: restored
      | "reliance blocks retraction", [_] => pure ()
      | _, _ => throw (IO.userError "unexpected conclusion")
    IO.println ("=" ++ String.join restored)
