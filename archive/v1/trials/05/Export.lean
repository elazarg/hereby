import Law.Review
import Lean.Data.Json

open Law.Rel Law.Fields Law.Questions Lean

def get (x : Except String α) : IO α :=
  match x with
  | .ok v => pure v
  | .error msg => throw (IO.userError msg)

def read (s : String) := IO.FS.readFile ("trials/" ++ s)

private def qName : Question → String × String
  | .field k => (k,"")
  | .member k v => (k,v)

private def node (p : Problem Case Question Names) (all rs : List Case) (fuel : Nat) :
    IO (Nat × Json) := do
  let some opt := p.minimum rs | throw (IO.userError "no minimum")
  let mut qs := #[]
  if opt.cost != 0 then
    match fuel with
    | 0 => throw (IO.userError "insufficient fuel")
    | n+1 =>
      for q in p.menu do
        let answers := p.replies rs q
        if answers.length < 2 then continue
        let mut worst := 0
        let mut edges := #[]
        for a in answers do
          let (v,child) ← node p all (p.branch rs q a) n
          worst := max worst (1+v)
          edges := edges.push (Json.mkObj [("answer", toJson a),("child",child)])
        qs := qs.push (Json.mkObj [("q",toJson (qName q)),("worst",toJson worst),
          ("edges",Json.arr edges)])
  return (opt.cost,Json.mkObj [("cost",toJson opt.cost),("questions",Json.arr qs),
    ("ids",toJson (rs.map (all.idxOf ·)))])

private def study (rules file out : String) (pol : Policy) (before := false) : IO Json := do
  let law ← read rules
  let evidence ← read file
  let d ← get (Law.Review.load law evidence pol)
  let (raw,filtered) ← get (Law.Review.run d)
  let rs := if before then raw else filtered
  let rows := rs.map fun c =>
    let hits := (c.hits.filter (·.conclusion.name == out)).map fun h => (h.conclusion.args,h.label)
    Json.mkObj [("selected",toJson c.evidence.selected),("hits",toJson hits.eraseDups)]
  let mut tables := []
  for (key,t) in [("some",Target.existsResult),("tuples",.tuples),("grounds",.grounds)] do
    for (kind,bit) in [("member",true),("field",false)] do
      let p := problem d.spec.evidence.fields bit out t
      let (_,tree) ← node p rs rs p.menu.length
      tables := (key ++ "-" ++ kind, tree) :: tables
  let src := if before then d.doc.body.render else law
  return Json.mkObj [("rows",toJson rows), ("trees",Json.mkObj tables),
    ("rules",toJson src), ("record",toJson evidence), ("relation",toJson out)]

def main : IO Unit := do
  let will := "witness requirement satisfied or treated as satisfied"
  let data := Json.mkObj [
    ("will",← study "05/revised.rules" "05/will.fields" will .sorts),
    ("raw",← study "05/revised.rules" "05/will.fields" will .sorts true),
    ("notice",← study "05/gdpr.rules" "05/gdpr.fields" "must communicate the change" .roles),
    ("inform",← study "05/gdpr.rules" "05/gdpr.fields" "must inform subject about recipient" .roles),
    ("shared",← study "04/desk.rules" "05/shared.fields" "delivery credited" .roles),
    ("separate",← study "04/desk.rules" "05/linked.fields" "delivery credited" .roles),
    ("grant",← study "04/bgb.rules" "05/german.fields" "authority conferred under this section" .roles)]
  IO.println data.compress
