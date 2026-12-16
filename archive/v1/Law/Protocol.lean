import Law.Procedure

namespace Law.Procedure
open Law.Rel Law.Fields Law.Draft Law.Questions

def subject (t : Test) := quote t.value ++ " is in " ++ quote t.key

def Gate.text : Gate → String
  | .certain t true => "  once established that " ++ subject t
  | .certain t false => "  once established that " ++ quote t.value ++ " is outside " ++ quote t.key
  | .seen e => "  after " ++ quote e.step ++ " returns " ++ quote e.reply
  | .absent e => "  unless " ++ quote e.step ++ " has returned " ++ quote e.reply

def Step.header (m : Step) :=
  match m.test with
  | some t => "Ask " ++ quote m.name ++ " whether " ++ subject t
  | none => "Await " ++ quote m.name

def Step.lines (m : Step) := m.header ::
  (m.other.map (fun x => "  may return " ++ quote x) ++ m.gates.map Gate.text)

def targetWord : Target → String
  | .existsResult => "presence"
  | .tuples => "tuples"
  | .grounds => "grounds"

def PolicyDoc.text (p : PolicyDoc) :=
  String.intercalate "\n" <|
    ("Determine " ++ targetWord p.target ++ " for " ++ quote p.relation) ::
    (p.steps.flatMap Step.lines ++ p.exits.flatMap fun x =>
      ("Allow closure as " ++ quote x.label) :: x.gates.map Gate.text)

private def gate? (s : String) : Except String Gate := do
  match s.splitOn "\"" with
  | ["  after ",m," returns ",r,""] => return .seen ⟨m,r⟩
  | ["  unless ",m," has returned ",r,""] => return .absent ⟨m,r⟩
  | ["  once established that ",v," is in ",k,""] => return .certain ⟨k,v⟩ true
  | ["  once established that ",v," is outside ",k,""] => return .certain ⟨k,v⟩ false
  | _ => throw s!"invalid condition — {s}"

private def blocks (lines : List String) : List (String × List String) :=
  lines.foldr (fun line rest =>
    if line.startsWith "  " then ("", [line]) :: rest
    else
      let more := rest.takeWhile (·.1.isEmpty)
      (line,more.flatMap Prod.snd) :: rest.drop more.length) []

def parse (s : String) : Except String PolicyDoc := do
  let hdr :: rest := s.splitOn "\n" | throw "missing header"
  let [verb,rel,""] := hdr.splitOn "\"" | throw "invalid target"
  let some goal := [Target.existsResult,.tuples,.grounds].find?
    (fun t => verb == "Determine " ++ targetWord t ++ " for ") | throw "invalid goal"
  let mut steps := []
  let mut exits := []
  for (line,body) in blocks rest do
    let opts := body.takeWhile (·.startsWith "  may return ")
    let mut other := []
    for opt in opts do
      let ["  may return ",x,""] := opt.splitOn "\"" | throw s!"invalid reply — {opt}"
      other := other ++ [x]
    let gates ← (body.drop opts.length).mapM gate?
    match line.splitOn "\"" with
    | ["Ask ",m," whether ",v," is in ",k,""] =>
      steps := steps ++ [Step.mk m (some ⟨k,v⟩) other gates]
    | ["Await ",m,""] => steps := steps ++ [Step.mk m none other gates]
    | ["Allow closure as ",x,""] => exits := exits ++ [Exit.mk x gates]
    | _ => throw s!"invalid step — {line}"
  let p := PolicyDoc.mk rel goal steps exits
  unless p.text == s do throw "expected canonical order, steps before exits, no blank lines"
  return p

def Test.check (t : Test) (fs : List Field) : Except String Unit := do
  unless fs.any (fun f => f.name == t.key && f.people.contains t.value) do
    throw ("unknown candidate or field — " ++ subject t)

def PolicyDoc.validate (p : PolicyDoc) (fs : List Field) (relations : Names) :
    Except String Unit := do
  unless relations.contains p.relation do throw ("unknown result — " ++ p.relation)
  for labels in [p.steps.map Step.name, p.exits.map Exit.label] do
    unless labels.all validName && unique labels do throw "invalid or duplicate name"
  for m in p.steps do
    if let some t := m.test then t.check fs
    unless !m.alphabet.isEmpty && unique ("yes" :: "no" :: m.other) &&
        m.other.all validName do throw ("missing, reserved or duplicate reply — " ++ m.name)
  for g in (p.steps.flatMap Step.gates ++ p.exits.flatMap Exit.gates) do
    match g with
    | .certain t _ => t.check fs
    | .seen e | .absent e =>
      unless p.steps.any (fun m => m.name == e.step && m.alphabet.contains e.reply) do
        throw s!"unknown event — {e.step} / {e.reply}"

structure Checked where
  doc : PolicyDoc
  round : parse doc.text = .ok doc

theorem injective {x y : Checked} (h : x.doc.text = y.doc.text) : x.doc = y.doc := by
  have hx := x.round
  rw [h,y.round] at hx
  exact (Except.ok.inj hx).symm

def load (s : String) (fs : List Field) (outputs : Names) : Except String Checked := do
  let p ← parse (s.dropSuffix "\n").toString
  p.validate fs outputs
  match h : parse p.text with
  | .ok q =>
    if eq : q = p then return ⟨p,by rw [eq] at h; exact h⟩
    else throw "recovery failed"
  | .error msg => throw msg

def prepare (rules fields steps : String) (policy := Policy.roles) :
    Except String (PolicyDoc × State) := do
  let d ← Law.Review.load rules fields policy
  let (_,rs) ← Law.Review.run d
  let c ← load steps d.spec.evidence.fields (d.doc.body.outputs.map Atom.name)
  if rs.isEmpty then throw "no admissible records"
  if rs.length > 32 || c.doc.steps.length > 5 || c.doc.steps.any (·.alphabet.length > 4) then
    throw "outside search limits (32 records, 5 steps, 4 replies per step)"
  return (c.doc,c.doc.start rs)

end Law.Procedure
