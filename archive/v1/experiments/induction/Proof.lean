import Law.BookSupport
import Law.Hebrew

open Law.Book Law.Rel

#print axioms Law.Induction.hit_iff
#print axioms Law.Book.Positive.Certificate.hit_iff

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def main : IO Unit := do
  for name in ["descent","liberty"] do
    let d ← get (Surface.read (← IO.FS.readFile s!"trials/23/limits/{name}.attempt"))
    let certs ← get (Positive.certify d)
    unless certs.length == d.source.readings.length do throw (IO.userError "lost reading")
    for c in certs do
      if Law.Support.ordered c.rules then throw (IO.userError "expected recursive ground instances")
      let rev := (Law.Support.derive c.rules.reverse).filterMap (·.source)
      unless c.hits.length == rev.length && rev.all c.hits.contains do
        throw (IO.userError "order-dependent support")
  let d ← get (Surface.read (← IO.FS.readFile "examples/subsidiaries.book"))
  let some r := (← get d.run).reports.getLast? | throw (IO.userError "no diamond")
  let hits := r.results.getD []
  let routes := (hits.filter (·.conclusion == ⟨"controls",["A","D"]⟩)).map (·.binding.lookup "intermediate")
  unless routes == [some "B", some "C"] &&
      hits.countP (·.conclusion == ⟨"subsidiary relationship",["A","D"]⟩) == 1 do
    throw (IO.userError "lost a path or counted the same subsidiary twice")
  IO.println "Recursive book certificates agree in both orders. Two witnesses support one downstream result."
