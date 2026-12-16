import Law.Protocol
namespace TrialSix
open Law.Rel Law.Fields Law.Procedure

def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def input (f : String) := IO.FS.readFile ("trials/06/" ++ f)
def has (c : Case) (name : String) := c.outcomes.any (·.name == name)
def records (rules fields : String) : IO (List Case) := do
  let doc ← get (Law.Rel.load rules)
  let f ← get (Law.Fields.load fields)
  expect (doc.body.render ++ "\n" == rules && f.file.text ++ "\n" == fields) "round trip"
  get (Law.Fields.evaluate doc f.file)

def us : IO Unit := do
  let rules ← input "admission.rules"
  let fields ← input "admission.fields"
  let steps ← input "admission.steps"
  let silence ← input "silence.fields"
  let (p,s) ← get (prepare rules fields steps)
  let (_,empty) ← get (prepare rules silence steps)
  let did := "qualifying response"
  for (day,expected) in [(20,[]),(30,["first"]),(40,["first","second"])] do
    let rs ← records rules (fields.replace "At 30 in \"deadlines\"" s!"At {day} in \"deadlines\"")
    for c in rs do
      expect (((c.outcomes.filter (·.name == did)).map (·.args.getLast?.getD "")) == expected)
        "supplied deadline"
  for (old,new,valid) in [
    ("\"D\", \"P\"","\"D\", \"X\"",false),
    ("\"first\", \"delivery\"","\"first\", \"payment\"",false),
    ("Yes \"written\" for \"first\"","",false),
    ("Yes \"signed by party\" for \"first\", \"D\"","",false),
    ("Yes \"answer\"","Yes \"objection\"",true),
    ("Yes \"signed by party\"","Yes \"signed by lawyer for\"",true)] do
    let edit := if new.isEmpty then fields.replace (old ++ "\n") "" else fields.replace old new
    expect ((← records rules edit).all (fun c => has c did == valid)) old
  expect (empty.records.all (fun c => !has c did && !has c "conclusive as admitted")) "empty"
  IO.println "US — 20/30/40 cutoff, two replies, parties, matter, writing, signatures and two kinds."
  let base := String.intercalate "\n" [
    "Yes \"admitted\" for \"A\", \"delivery\", \"D\"",
    "Yes \"motion\" for \"A\", \"delivery\"",
    "Yes \"promotes presentation of merits\" for \"A\", \"delivery\"",
    "Yes \"Rule 16e permits\" for \"A\", \"delivery\""]
  for mask in [0:16] do
    let edits := ((base.splitOn "\n").zipIdx.filterMap fun (l,i) =>
      if i == 0 || mask.testBit (i-1) then some l else none) ++
      if mask.testBit 3 then ["Yes \"court persuaded of prejudice on merits\" for \"A\", \"delivery\", \"P\""] else []
    let amended := silence.replace "Field " (String.intercalate "\n" edits ++ "\nField ")
    for c in ← records rules amended do
      expect (has c "may permit change" == (mask == 7) && has c "conclusive as admitted" &&
        (c.outcomes.filter (·.name == "use against party prohibited")) ==
        [⟨"use against party prohibited",["B","delivery","D"]⟩]) "36b"
  IO.println "US — separate admission input, 16 motion settings, use prohibited in B."
  let ended := Event.mk "response period" "expired without qualifying reply"
  let u ← get (empty.play ended)
  expect (u.records == empty.records && !p.known u && !(p.routes u).isEmpty) "truth"
  for reply in ["motion denied","withdrawal permitted","amendment permitted"] do
    let next ← get (u.play ⟨"court on motion",reply⟩)
    expect ((p.routes next).isEmpty == (reply != "motion denied") && !p.known next) "change"
  for reply in ["timely denial","timely objection","timely admission"] do
    let next ← get (empty.play ⟨"response period",reply⟩)
    expect ((p.routes next).isEmpty == (reply != "timely admission") && !p.known next) "answer"
  IO.println "US — assumed expiry, denial, objection, admission and later rulings preserve factual doubt."
  let conflict ← get (s.play ended)
  expect (conflict.records.all (fun c => has c did) && !(p.routes conflict).isEmpty &&
    conflict.records.all (fun c => !has c "conclusive as admitted")) "lost counterexample"
  IO.println "MISS — timely response and default exit coexist. No conclusive result follows from that exit."

def uk : IO Unit := do
  let rules ← input "fees.rules"
  let fields ← input "fees.fields"
  let (p,s) ← get (prepare rules fields (← input "fees.steps"))
  for (day,counts) in [(19,0),(20,1),(111,1),(112,0)] do
    let rs ← records rules (fields.replace "At 111 in \"payments\"" s!"At {day} in \"payments\"")
    expect ((rs.filter (has · "timely payment")).length == counts) "payment"
  for (old,new,ok) in [
    ("At 20 in \"notices\"","At 21 in \"notices\"",false),
    ("\"N\", \"Council\", \"A\"","\"N\", \"Council\", \"B\"",false),
    ("Yes \"written proposal\" for \"N\", \"Council\", \"A\"\n","",false),
    ("Yes \"specifies fee for compliance\" for \"N\", \"file\", \"5 pounds\"\n","",false),
    ("Yes \"fees notice given\" for \"N\", \"file\", \"Council\", \"A\", \"last\"\n","",true)] do
    let rs ← records rules (fields.replace old new)
    expect (rs.all fun c => has c "may give notice" == ok) old
    if ok then expect (rs.all fun c => !has c "timely payment") "no notice"
  let duty := "must determine fee under Secretary of State regulations"
  expect (s.records.all (has · duty)) "unrelated fee"
  let rs ← records rules (fields.replace "\"another\", \"Council\"" "\"file\", \"Council\"")
  expect (rs.all (fun c => !has c duty && has c "may give notice") &&
    (rs.filter (has · "timely payment")).length == 1) "local exception"
  let v ← get (s.play ⟨"cashier","records unavailable"⟩)
  expect (s.records == v.records && !p.known v && cost p .finish s == none) "cashier"
  IO.println "UK — proposal, applicant, writing, amount, supplied dates, payment allocation and local exception."
  IO.println "MISS — no effect on the underlying duty, determination of three months or regulation-making power."

end TrialSix

def main : IO Unit := do
  TrialSix.us
  TrialSix.uk
