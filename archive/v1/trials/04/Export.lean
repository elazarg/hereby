import Law.Earliest
import Lean.Data.Json

open Law.Rel Lean

private def get (v : Except String α) : IO α :=
  match v with
  | .ok x => pure x
  | .error s => throw (IO.userError s)

private def input (s : String) := IO.FS.readFile ("trials/04/" ++ s)

private def rowsJson (rs : List Row) (result : String) : Json :=
  toJson (rs.map fun r =>
    let selected := r.hits.filter (·.conclusion.name == result)
    (r.answers.map Prod.snd, selected.map (fun h => (h.label,h.conclusion.args))))

private def sample (name result : String) : IO Json := do
  let text ← input (name ++ ".rules")
  let d ← get (Law.Rel.load text)
  let record ← input (name ++ ".record")
  let r ← get (readRecord record)
  let constrained ← get (evaluate d r)
  let raw ← get (evaluate d {r with limits := []})
  let mut pairs := [("source", toJson text), ("record", toJson record),
    ("restricted", rowsJson constrained result), ("free", rowsJson raw result)]
  if name == "bgb" then
    let other := {r with disputed := r.disputed.map fun (a,k) =>
      if k == "to agent" then (a,k) else ({a with args := ["D","Kim"]},k)}
    pairs := pairs ++ [("other",rowsJson (← get (evaluate d other)) result),
      ("otherFree",rowsJson (← get (evaluate d {other with limits := []})) result)]
  return Json.mkObj pairs

private def timing : IO Json := do
  let original ← input "il.rules"
  let revised ← input "revised.rules"
  let phrase := "\"withdrawal delivered to\" for \"withdrawal\", \"offeror\""
  let mistake := revised.replace phrase (phrase.replace "offeror" "offeree")
  let old ← get (Law.Rel.load original)
  let new ← get (Law.Earliest.load revised)
  let wrong ← get (Law.Earliest.load mistake)
  let record ← input "il.record"
  let raw ← get (readRecord record)
  let mut cases := #[]
  for t in [1:6] do
    for copy in [false,true] do
      for tal in [false,true] do
        let times := raw.frame.times.map fun (k,u) =>
          (k, if k.2 == "W" then t else u)
        let facts : List (Atom × Bool) := (raw.fixed.filter fun (a,_) =>
          copy || a.args.head? != some "copy").map fun (a,b) =>
            if !tal && a.name == "withdrawal delivered to"
            then ({a with args := ["W","Noa"]},b) else (a,b)
        let r := {raw with fixed := facts,frame := {raw.frame with times := times}}
        let mut results := #[]
        for rows in [← get (evaluate old r), ← get (Law.Earliest.evaluate new r),
                     ← get (Law.Earliest.evaluate wrong r)] do
          let [row] := rows | throw (IO.userError "fixed timing record expected")
          let labels := row.hits.filterMap fun h => h.binding.lookup "endpoint"
          results := results.push labels
        cases := cases.push (Json.mkObj [("time",toJson t), ("copy",toJson copy),
          ("tal",toJson tal), ("hits",toJson results)])
  return Json.mkObj [("cases",toJson cases), ("record",toJson record),
    ("original",toJson original), ("revised",toJson revised), ("mistake",toJson mistake)]

def main : IO Unit := do
  let doc := Json.mkObj [("il",← timing), ("desk",← sample "desk" "delivery credited"),
      ("bgb",← sample "bgb" "authority conferred under this section")]
  IO.println doc.compress
