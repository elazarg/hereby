import Law.Reasons

open Law Law.Inquiry

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error message => throw (IO.userError message)

def main (args : List String) : IO Unit := do
  let [draft,record] := args | throw (IO.userError "usage: ./cli/run why FILE RECORD")
  let d ← get (Draft.load (← IO.FS.readFile draft))
  let f ← get (parse (← IO.FS.readFile record))
  let rs ← get (rows d.book f)
  IO.println s!"Minimal sufficient findings over {rs.length} alternatives, before defaults."
  for e in (d.book.map Rule.effect).eraseDups do
    IO.println (Draft.effectText e)
    let reasons ← get (Reasons.explainSupport f.disputed rs e)
    if reasons.isEmpty then IO.println "  No supporting alternative."
    for facts in reasons do IO.println ("  • " ++ Reasons.render facts)
