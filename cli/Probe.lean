import Law.Probes
import Law.Endpoints
open Law.Probes Law.Certification Law.Endpoints

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def text (p : Point) : String :=
  let people := match p.tal, p.noa with
    | true,true => "Both"
    | true,false => "Tal only"
    | false,true => "Noa only"
    | _,_ => "Neither"
  people ++ ", letter receipts " ++ toString (samples[profiles.idxOf p.timing]?.getD [])

def main (args : List String) : IO Unit := do
  let file :: answers := args |
    throw (IO.userError "probe NOTICE.rules [REPLIES]  Use Y, N or ? in the printed order")
  let d ← get (Law.Earliest.load (← IO.FS.readFile file))
  unless d.doc.body.outputs == [succeeds] do throw (IO.userError "expected the notice exercise vocabulary")
  let mut yes := []
  for p in points do
    let some times := samples[profiles.idxOf p.timing]? | throw (IO.userError "missing representative")
    let r ← get (Law.Rel.readRecord (Example.mk p.tal p.noa times).record)
    let [row] ← get (Law.Earliest.evaluate d r) | throw (IO.userError "ambiguous probe")
    if Law.Rel.anyFor succeeds.name row then yes := p :: yes
  let f := fun x => yes.contains x
  for a in points do
    for b in points do
      if le a b && f a && !f b then
        throw (IO.userError ("Monotonicity fails. Accepted " ++ text a ++ " but rejected " ++ text b))
  let qs := boundary points le f
  unless covers points le f qs do throw (IO.userError "no coverage")
  IO.println "Withdrawal at 3. Does it succeed in each case?"
  for (p,i) in qs.zipIdx do IO.println s!"  {i+1}. {text p}"
  if answers.isEmpty then
    IO.println "Reply in this order with Y, N or ? for each case."
    return
  let [s] := answers | throw (IO.userError "expected one string of replies")
  unless s.length == qs.length && s.toList.all (fun c => ['Y','N','?'].contains c) do
    throw (IO.userError "expected Y, N or ? for each case")
  let mut mismatch := false
  for (p,c) in qs.zip s.toList do
    if c != '?' && (c == 'Y') != f p then
      IO.println ("Disagreement — " ++ text p ++ (if f p then ". Draft accepts." else ". Draft rejects."))
      mismatch := true
  unless mismatch do
    if s.contains '?' then IO.println "Unresolved. A case was left open."
    else IO.println "Agreement on all 24 examples if the intended rule is monotone. Generalization requires both rules to depend only on the two recipients and relative endpoints."
