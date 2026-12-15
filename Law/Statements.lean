import Law.Testimony
namespace Law.Testimony
open Law.Rel Law.Draft

def Policy.text : Law.Testimony.Policy → String
  | .strict => "Require all statements"
  | .together => "Keep maximal sets of whole statements"
  | .apart => "Keep maximal sets of individual findings"
  | .requireSource name => "Require statements by " ++ quote name ++ " then keep maximal sets"

def Stamp.text (t : Stamp) := s!" recorded {t.recorded} effective from {t.effective}"

def Statement.text (s : Statement) :=
  "Statement " ++ quote s.id ++ " by " ++ quote s.bySource ++ s.stamp.text ++
    String.join (s.claims.map fun (k,b) => (if b then "\n  Yes " else "\n  No ") ++ quote k)

def Retraction.text (s : Retraction) :=
  "Retract " ++ quote s.target ++ " by " ++ quote s.bySource ++ s.stamp.text

def File.text (f : File) :=
  String.intercalate "\n" <| f.policy.text :: (f.statements.map Statement.text ++
    f.withdrawals.map Retraction.text)

private def header (s : String) : Except String Law.Testimony.Policy := do
  match s.splitOn "\"" with
  | ["Require statements by ",x," then keep maximal sets"] =>
    if !validName x then throw "invalid authority"
    return .requireSource x
  | ["Require all statements"] => return .strict
  | ["Keep maximal sets of whole statements"] => return .together
  | ["Keep maximal sets of individual findings"] => return .apart
  | _ => throw "missing or unknown policy"

def parse (s : String) : Except String File := do
  let first :: lines := s.splitOn "\n" | throw "empty document"
  let p ← header first
  let mut statements : List Statement := []
  let mut withdrawals : List Retraction := []
  for l in lines do
    match l.splitOn "\"" with
    | [verb,x,""] =>
      unless (verb == "  Yes " || verb == "  No ") && validName x do throw "invalid judgment"
      let a :: earlier := statements | throw "judgment outside a statement"
      statements := {a with claims := a.claims ++ [(x,verb == "  Yes ")]} :: earlier
    | [verb,id," by ",src,rest] =>
      unless validName id && validName src do throw "invalid statement name"
      let ["","recorded",r,"effective","from",e] := rest.splitOn " " | throw "invalid stamp"
      let stamp := Stamp.mk (← needSome "invalid filing" r.toNat?) (← needSome "invalid start" e.toNat?)
      if verb == "Statement " then statements := ⟨id,src,stamp,[]⟩ :: statements
      else if verb == "Retract " then withdrawals := ⟨id,src,stamp⟩ :: withdrawals
      else throw "unknown action"
    | _ => throw ("invalid line — " ++ l)
  let doc := File.mk p statements.reverse withdrawals.reverse
  if doc.text != s then throw "use canonical layout with all retractions last"
  return doc

def File.validate (f : File) (labels : Names) : Except String Unit := do
  if f.statements.length > 8 then throw "demo limit of eight statements"
  unless unique (f.statements.map Statement.id) && unique (f.withdrawals.map Retraction.target) do
    throw "repeated statement or retraction"
  if let .requireSource x := f.policy then
    unless f.statements.any (·.bySource == x) do throw "unknown authority"
  for s in f.statements do
    let keys := s.claims.map Prod.fst
    unless !keys.isEmpty && unique keys && keys.all labels.contains do
      throw ("empty, repeated or unknown judgment in " ++ s.id)
  for r in f.withdrawals do
    let some s := f.statements.find? (·.id == r.target) | throw "missing statement"
    unless s.bySource == r.bySource && s.stamp.recorded ≤ r.stamp.recorded do
      throw "retraction must be from the original source at or after registration"

structure Checked where
  doc : File
  round : parse doc.text = .ok doc

def load (s : String) (labels : Names) : Except String Checked := do
  let f ← parse (s.dropSuffix "\n").toString
  f.validate labels
  match h : parse f.text with
  | .ok x =>
    if e : x = f then return ⟨f,by rw [e] at h; exact h⟩
    else throw "changed document"
  | .error m => throw m

theorem injective {x y : Checked} (same : x.doc.text = y.doc.text) : x.doc = y.doc := by
  have h := x.round
  rw [same,y.round] at h
  exact (Except.ok.inj h).symm

structure Study where
  source : Checked
  rows : List Row

def prepare (rules record text : String) : Except String Study := do
  let doc ← Law.Rel.load rules
  let r ← readRecord record
  let ledger ← load text r.labels
  return ⟨ledger,← evaluate doc r⟩

def Study.atTime (s : Study) (day known : Nat) := review s.source.doc day known s.rows

def signed (xs : Answers) :=
  String.intercalate ", " (xs.map fun (k,b) => (if b then "+" else "−") ++ k)

def describe (r : Review) : List String := Id.run do
  let mut lines := [r.policy.text,
    s!"{r.current.length} active statements, {r.retained.length}/{r.all.length} retained records"]
  for s in r.current do
    lines := lines ++ [s!"  {quote s.id} by {quote s.bySource} · {signed s.claims}"]
  for clash in r.conflicts do
    lines := lines ++ ["Incompatible whole statements — " ++ namesText (clash.map Statement.id)]
  if r.retained.isEmpty then return lines ++ ["No admissible decision under this policy"]
  let us := units r.policy r.current
  for x in r.retained do
    lines := lines ++ ["Record " ++ signed x.answers]
    for u in support us x do
      lines := lines ++ ["  Keeps " ++ quote u.id ++ " · " ++ signed u.claims]
    if x.hits.isEmpty then lines := lines ++ ["  No supported result"]
    for h in x.hits do lines := lines ++ ["  " ++ quote h.label ++ " → " ++ h.conclusion.text]
  return lines

end Law.Testimony
