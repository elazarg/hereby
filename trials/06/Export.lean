import Law.Register
import Law.Protocol
import Lean.Data.Json

open Lean Law.Rel Law.Fields Law.Procedure Law.Register

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

private def input (s : String) := IO.FS.readFile ("trials/" ++ s)

private def tree (p : PolicyDoc) (rs : List Case) (s : State) (fuel : Nat) : IO Json := do
  let mut moves := #[]
  for m in s.remaining do
    let mut edges := #[]
    if s.menu.contains m then
      match fuel with
      | 0 => throw (IO.userError "one-use bound")
      | n+1 =>
        for r in m.replies s do
          let child ← tree p rs (← get (s.play ⟨m.name,r⟩)) n
          edges := edges.push (Json.mkObj [("reply",toJson r),("child",child)])
    let unmet := m.gates.filter fun g => !g.holds s
    moves := moves.push (Json.mkObj [("name",toJson m.name),("label",toJson m.header),
      ("blocked",toJson (unmet.map Gate.text)),("edges",Json.arr edges)])
  return Json.mkObj [("ids",toJson (s.records.map rs.idxOf)),("routes",toJson (p.routes s)),
    ("costs",toJson [cost p .know s,cost p .finish s]),("moves",Json.arr moves)]

private def desk (name : String) (will : Bool) : IO Json := do
  let (p,s) ← get (prepare (← input (if will then "05/revised.rules" else "04/desk.rules"))
    (← input (if will then "05/will.fields" else "05/desk.fields"))
    (← input ("06/" ++ name ++ ".steps")) (if will then .sorts else .roles))
  let rs := s.records.map fun c =>
    let hits := c.hits.filter (·.conclusion.name == p.relation)
    let answer := if will then hits.map (·.label) else hits.map (·.conclusion.args.getLast?.getD "")
    Json.mkObj [("selected",toJson c.evidence.selected),("answer",toJson answer)]
  return Json.mkObj [("text",toJson p.text),("rows",Json.arr rs.toArray),
    ("root",← tree p s.records s s.remaining.length)]

private def out (r : Report) : IO Json := do
  let [x] := r.checks | throw (IO.userError "expected one window")
  return Json.mkObj [("state",toJson x.status.text),("seen",toJson x.witnesses),
    ("results",toJson (r.results.map fun hs => (hs.map (·.conclusion.name)).eraseDups))]

private def series (us : Bool) : IO Json := do
  let name := if us then "default" else "qualification"
  let spec ← input ("06/" ++ name ++ ".window")
  let c ← get (Law.Register.load (← input ("06/" ++ name ++ ".rules")) spec)
  let f ← input "06/qualification.fields"
  let g ← input "06/response.fields"
  let empty ← input "06/empty.fields"
  let sources := if us then [empty,g,
      g.replace "At 30 in \"responses\"" "At 31 in \"responses\""] else
    [f,f.replace "Yes \"otherwise obliged under section 1\" for \"Council\", \"file\"\n" ""]
  let files ← sources.mapM fun src => do pure (← get (Law.Fields.load src)).file
  let days := if us then [20,29,30,31,40] else [20,21,110,111,112,130]
  let hi := if us then 30 else 111
  let mut rows := #[]
  for day in days do
    for k in [day,(min hi day)-1,0] do
      let mut cells := #[]
      for file in files do
        let rs ← get (Law.Register.run c file day k)
        if us then
          let [a,b] := rs | throw (IO.userError "two delivery alternatives")
          if a.checks != b.checks || a.results != b.results then throw (IO.userError "truth leak")
          cells := cells.push (← out a)
        else
          for r in rs do cells := cells.push (← out r)
      rows := rows.push (Json.mkObj [("day",toJson day),("through",toJson k),("cells",Json.arr cells)])
  return Json.mkObj [("text",toJson spec),("days",toJson days),("rows",Json.arr rows)]

def main : IO Unit := do
  let mut items := []
  for name in ["referral","registry","unavailable","indirect","direct"] do
    items := items ++ [(name,← desk name (["indirect","direct"].contains name))]
  IO.println (Json.mkObj (items ++ [("us",← series true),("uk",← series false)])).compress
