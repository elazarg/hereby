import Law.Review
import Law.Interpretation
import Law.Serialization

/-! Presentation of finite queries. Keep the decision tree available for
    legacy consumers, as well as complete answers with projected domains. -/
namespace Law.Output
open Lean (Json toJson)
abbrev Fields := List (String × Json)

def failureJson (e : Failure) : Json :=
  let size := fun (n : Nat) => if n < 2^53 then toJson n else toJson (toString n)
  let detail := match e.reason with
    | .limit resource requested bound =>
      [("resource",toJson resource),("requested",size requested),("bound",size bound)]
    | .timeout seconds => [("seconds",toJson seconds)]
    | _ => []
  Json.mkObj ([("reason",toJson e.reason.name),("stage",toJson e.stage.name),
               ("context",toJson e.context)] ++ detail)

def failureFields (e : Failure) : Fields :=
  [("failure",failureJson e),("diagnostic",toJson e.render)]

/-- A completed counterexample (exit 2) still requires a complete report.
    Budget the whole success object before writing any part of it. -/
def response (header : Fields) (result : Evaluation (UInt32 × Fields))
    (failureStatus : Reason → String := Reason.name) (bound := Serialization.defaultBytes) :
    UInt32 × String :=
  let encoded := result.bind fun (code,fields) => do
    return (code,← Serialization.render (Json.mkObj (header ++ fields)) bound)
  match encoded with
  | .ok pair => pair
  | .error e =>
    let error := fun (failure : Failure) => Json.mkObj
      (header ++ [("status",toJson (failureStatus failure.reason))] ++ failureFields failure)
    -- Preserve a small failure envelope even when the diagnostic itself
    -- would be too large. Only the fixed protocol header is repeated.
    match Serialization.render (error e) with
    | .ok message => (1,message)
    | .error oversized => (1,(error oversized).compress)

def send (header : Fields) (result : Evaluation (UInt32 × Fields))
    (failureStatus : Reason → String := Reason.name) : IO UInt32 := do
  let (code,line) := response header result failureStatus
  IO.println line
  return code

def parameter : Parameter → String × Json
  | .pending a => ("pending", toJson a.text)
  | .finding name => ("finding", toJson name)
  | .fixed a _ => ("fixed", toJson a.text)
  | .provision label => ("provision", toJson label)
  | .provider key subject => ("provider", Json.mkObj
      [("key", toJson key.text), ("subject", toJson subject.text)])

def tree (key : X → String × Json) : Decision X → Json
  | .result b => toJson b
  | .split k l r => Json.mkObj [key k, ("no", tree key l), ("yes", tree key r)]

def decisionJson := tree parameter

private def ground (g : Ground) : Fields :=
  [("label",toJson g.label),("witnesses",toJson g.witnesses)]

def readingsJson (r : Readings.Report) : Json :=
  let profiles := r.outcomes.map fun c => Json.mkObj
    [("profile",toJson c.profile),("domain",decisionJson c.domain),("yes",decisionJson c.yes)]
  let replay := r.witness.map fun w =>
    let fixed := w.fixed.map fun (p,b) => Json.mkObj [parameter p, ("value",toJson b)]
    Json.mkObj [("fixed",toJson fixed),("yes",toJson w.yes),("no",toJson w.no)]
  Json.mkObj [("target",toJson r.target.text),("varying",toJson r.varying),
    ("fixed",toJson (r.fixed.map fun p => Json.mkObj [parameter p])),
    ("outcomes",toJson profiles),("domain",decisionJson r.domain),("every",decisionJson r.every),
    ("some",decisionJson r.any),("disagreement",decisionJson r.disagreement),("witness",toJson replay)]

def answerJson (a : Answer) (reasons : Option (List (Ground × Review.Tree)) := none) : Json :=
  let extra := match reasons with
    | none => []
    | some xs => [("grounds", toJson (xs.map fun (g,d) =>
        Json.mkObj (ground g ++ [("condition",decisionJson d)])))]
  Json.mkObj (extra ++ [("target",toJson a.target.text),
    ("parameters",toJson (a.free.map fun p => Json.mkObj [parameter p])),
    ("all",toJson a.options.hide),("some",toJson a.options.someOf),
    ("vary",toJson a.options.vary),("without",toJson a.options.repeal),
    ("domain",decisionJson a.domain),("condition",decisionJson a.condition)])

private def domains (d : Review.Domains) : Fields :=
  [("beforeDomain",decisionJson d.before),("afterDomain",decisionJson d.after),
   ("domain",decisionJson d.common),("lost",decisionJson d.lost),("gained",decisionJson d.gained)]

private def alignment (a : Review.Alignment) : String × Json :=
  let keys := fun ps => toJson (List.map (fun p => Json.mkObj [parameter p]) ps)
  let findings := a.findings.map fun f => Json.mkObj
    [("name",toJson f.name),("afterName",toJson f.afterName),("explicit",toJson f.explicit),
      ("before",toJson f.before),("after",toJson f.after)]
  ("alignment",Json.mkObj [("shared",keys a.shared),("beforeOnly",keys a.beforeOnly),
    ("afterOnly",keys a.afterOnly),("findings",toJson findings)])

private def settings (xs : List (Parameter × Bool)) :=
  toJson (xs.map fun (p,b) => Json.mkObj [parameter p,("value",toJson b)])

private def witness : Option Review.Witness → Json
  | none => .null
  | some w =>
    Json.mkObj [("settings",settings w.settings),("before",toJson w.before),("after",toJson w.after)]

private def scopeWitness (lost : Bool) : Option Review.ScopeWitness → Json
  | none => .null
  | some w =>
    let outcomes := Json.mkObj (w.outcomes.map fun (a,b) => (a.text,toJson b))
    Json.mkObj [("settings",settings w.settings),("before",if lost then outcomes else .null),
      ("after",if lost then .null else outcomes)]

/-- The declaration shapes travel with the saved comparison. A reader can
    check the same equalities without having to parse the source language. -/
def declarations (b : Book) (relation : String) : Json :=
  let positions := fun (p : Review.Positions) =>
    Json.mkObj [("roles",toJson p.roles),("types",toJson p.declarations)]
  let ports := b.signatures.map fun s =>
    let p := Review.port b s
    (s.name,Json.mkObj [("input",toJson p.input),("category",toJson p.category),
      ("columns",positions p.columns)])
  let witnesses := (Review.witnessTypes b relation).map fun (l,w) => (l,positions w)
  let names := b.evidence.flatMap fun (_,e) => e.vars.filterMap fun k => do
    let .finding x := k | none
    return x
  Json.mkObj [("ports",Json.mkObj ports),("witnesses",Json.mkObj witnesses),
    ("findings",toJson names.eraseDups)]

def comparisonJson (pair : Review.Pair) (a : Atom) : Except String Json := do
  let (m,n) := (pair.left,pair.right)
  let change ← m.distinguish n a
  let example? ← Review.replay m n a change
  return Json.mkObj (domains (← Review.domains m n) ++ [alignment pair.binding,
    ("target",toJson a.text),
    ("disagreement",decisionJson change),("witness",witness example?)])

private def change (c : Review.Change) : Fields :=
  [("before",decisionJson c.before),("after",decisionJson c.after),
   ("disagreement",decisionJson c.disagreement),("witness",witness c.witness)]

def reviewJson (r : Review.Report) : Json :=
  let rows := r.results.map fun x =>
    let grounds := x.grounds.map fun (g,c) => Json.mkObj (ground g ++ change c)
    Json.mkObj (change x.toChange ++ [("target",toJson x.target.text),("grounds",toJson grounds)])
  Json.mkObj (domains r.domains ++ [alignment r.alignment,("relation",toJson r.relation),
    ("lostWitness",scopeWitness true r.lostWitness),("gainedWitness",scopeWitness false r.gainedWitness),
    ("removed",toJson (r.removed.map Atom.text)),("added",toJson (r.added.map Atom.text)),
    ("results",toJson rows)])

private def admissionWitness (lost : Bool) : Option (List (Parameter × Bool)) → Json
  | none => .null
  | some ps => Json.mkObj [("settings",settings ps),("beforeAdmitted",toJson lost),
      ("afterAdmitted",toJson (!lost))]

def admissionJson (r : Review.DomainReport) : Json :=
  Json.mkObj (domains r.domains ++ [alignment r.alignment,("relation",toJson r.relation),
    ("coverage",toJson "admission"),("commonTuples",toJson (r.commonTuples.map Atom.text)),
    ("removed",toJson (r.removed.map Atom.text)),("added",toJson (r.added.map Atom.text)),
    ("lostWitness",admissionWitness true r.lostWitness),
    ("gainedWitness",admissionWitness false r.gainedWitness)])

private def settingText (xs : List (Parameter × Bool)) :=
  let bits := String.intercalate ", " (xs.map fun (p,b) => s!"{p}={b}")
  if bits.isEmpty then "" else "[" ++ bits ++ "]  "

private def replayText (w : Review.Witness) :=
  s!"{settingText w.settings}{w.before} → {w.after}"

private def domainText (name : String) (d : Review.Domains) := Id.run do
  let same := d.lost == .result false && d.gained == .result false
  let mut lines := #[name ++ if same then " · same admissible records" else " · record domain changed"]
  if !same then lines := lines.push s!"  lost {d.lost.render} · gained {d.gained.render}"
  return lines

private def alignmentText (start : Array String) (binding : Review.Alignment)
    (removed added : List Atom) := Id.run do
  let mut lines := start
  for (kind,ps) in [("shared",binding.shared), ("before only",binding.beforeOnly),
      ("after only",binding.afterOnly)] do
    if !ps.isEmpty then lines := lines.push s!"  {kind}  {String.intercalate ", " (ps.map toString)}"
  for f in binding.findings do lines := lines.push ("  " ++ f.render)
  for a in removed do lines := lines.push s!"  removed tuple {a}"
  for a in added do lines := lines.push s!"  added tuple {a}"
  return lines

def admissionText (r : Review.DomainReport) : String := Id.run do
  let mut lines := domainText r.relation r.domains
  for (kind,example?) in [("lost",r.lostWitness),("gained",r.gainedWitness)] do
    if let some ps := example? then
      let whenAccepted := if kind == "lost" then "before only" else "after only"
      lines := lines.push s!"  {kind} example  {settingText ps}admitted {whenAccepted}"
  lines := alignmentText lines r.alignment r.removed r.added
  lines := lines.push s!"Common tuples · {r.commonTuples.length}"
  if r.domains.common == .result false then lines := lines.push "No common admissible record."
  return String.intercalate "\n" (lines.push "Outcomes and grounds not requested.").toList

def reviewText (r : Review.Report) : String := Id.run do
  let d := r.domains
  let mut lines := domainText r.relation d
  for (kind,example?) in [("lost",r.lostWitness),("gained",r.gainedWitness)] do
    if let some w := example? then
      let answers := String.intercalate ", " (w.outcomes.map fun (a,b) => s!"{a}={b}")
      lines := lines.push s!"  {kind} example  {settingText w.settings}{answers} · excluded on the other side"
  lines := alignmentText lines r.alignment r.removed r.added
  if d.common == .result false then
    lines := lines.push "No common admissible record. No outcomes or grounds compared."
  else
    for x in r.results do
      let status := if x.disagreement == .result false then "agrees on shared records"
        else if x.disagreement == d.common then "differs on every shared record"
        else s!"differs when {x.disagreement.render}"
      lines := lines.push s!"{x.target}  {status}"
      if let some w := x.witness then
        lines := lines.push ("  " ++ replayText w)
      for (g,c) in x.grounds do
        let ws := if g.witnesses.isEmpty then "" else
          " [" ++ String.intercalate ", " (g.witnesses.map fun (k,v) => k ++ "=" ++ v) ++ "]"
        lines := lines.push s!"  {g.label}{ws}  {c.before.render} → {c.after.render}"
        if let some w := c.witness then lines := lines.push ("    " ++ replayText w)
  return String.intercalate "\n" lines.toList

end Law.Output
