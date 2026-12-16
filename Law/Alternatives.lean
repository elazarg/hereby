import Law.Relations
import Law.Inquiry

namespace Law.Rel
open Draft
abbrev Answers := Inquiry.Answers

inductive Constraint where
  | exactly (n : Nat) (labels : Names)
  | implies (premise consequence : String)
  deriving Repr, DecidableEq

def Constraint.labels : Constraint → Names
  | .exactly _ xs => xs
  | .implies x y => [x,y]

def Constraint.holds (xs : Answers) : Constraint → Bool
  | .exactly n keys => (keys.filter fun x => xs.lookup x == some true).length == n
  | .implies x y => xs.lookup x != some true || xs.lookup y == some true

structure Record where
  frame : Frame := ⟨[],[]⟩
  closed : Names := []
  fixed : List (Atom × Bool) := []
  disputed : List (Atom × String) := []
  limits : List Constraint := []
  deriving Repr, DecidableEq

def Record.labels (r : Record) := r.disputed.map Prod.snd

private def natural (s : String) : Except String Nat := do
  let n ← needSome "expected a natural number" s.toNat?
  unless toString n == s do throw "use a canonical number"
  return n

private def add (r : Record) (s : String) : Except String Record := do
  let f := r.frame
  let fields := s.splitOn "\""
  if let ["Complete ",name,""] := fields then
    return {r with closed := r.closed ++ [name]}
  if let ["If ",a," then ",b,""] := fields then
    return {r with limits := r.limits ++ [.implies a b]}
  if let [atText,d," place ",x,""] := fields then
    let ["At",n,"in",""] := atText.splitOn " " | throw "expected At N in"
    return {r with frame := {f with times := f.times ++ [((d,x),← natural n)]}}
  if let ["Domain ",d,_,_] := fields.take 4 then
    let head := "Domain " ++ quote d ++ " contains "
    unless s.startsWith head do throw "expected a domain"
    let xs ← needSome "bad domain values" (names? (s.dropPrefix head).toString)
    return {r with frame := {f with domains := f.domains ++ [(d,xs)]}}
  if s.startsWith "Exactly " then
    let [n,rest] := (s.dropPrefix "Exactly ").toString.splitOn " of " | throw "bad count"
    let xs ← needSome "bad list of findings" (names? rest)
    return {r with limits := r.limits ++ [.exactly (← natural n) xs]}
  if let ["Open ",label," on "] := fields.take 3 then
    let head := "Open " ++ quote label ++ " on "
    let a ← needSome "expected disputed finding" (atom? (s.dropPrefix head).toString)
    return {r with disputed := r.disputed ++ [(a,label)]}
  for (pre,b) in [("Yes ", true),("No ",false)] do
    if s.startsWith pre then
      let a ← needSome "expected finding" (atom? (s.dropPrefix pre).toString)
      return {r with fixed := r.fixed ++ [(a,b)]}
  throw "unknown statement"

def Constraint.text : Constraint → String
  | .exactly n keys => s!"Exactly {n} of " ++ namesText keys
  | .implies x y => "If " ++ quote x ++ " then " ++ quote y

/-- Category order is canonical. Declaration order within a category
    is retained because it can affect enumeration and state numbers. -/
def Record.text (r : Record) := String.intercalate "\n" <|
  r.frame.domains.map (fun (k,vs) => "Domain " ++ quote k ++ " contains " ++ namesText vs) ++
  r.frame.times.map (fun ((d,x),n) => s!"At {n} in " ++ quote d ++ " place " ++ quote x) ++
  r.closed.map (fun k => "Complete " ++ quote k) ++
  r.fixed.map (fun (a,b) => (if b then "Yes " else "No ") ++ a.text) ++
  r.disputed.map (fun (a,k) => "Open " ++ quote k ++ " on " ++ a.text) ++
  r.limits.map Constraint.text

def parseRecord (s : String) : Except String Record := do
  let mut r : Record := {}
  for (line,i) in ((s.dropSuffix "\n").toString.splitOn "\n").zipIdx do
    unless Law.English.printable line do throw s!"record line {i+1} — invisible character"
    match add r line with
    | .error msg => throw s!"record line {i+1} — {msg}"
    | .ok r' => r := r'
  return r

structure PrintedRecord where
  record : Record
  recovery : parseRecord record.text = .ok record

def checkedRecord (s : String) : Except String PrintedRecord := do
  let r ← parseRecord s
  match h : parseRecord r.text with
  | .error msg => throw msg
  | .ok q =>
    if e : q = r then return ⟨r,by rw [e] at h; exact h⟩
    else throw "record did not round-trip"

theorem record_injective {x y : PrintedRecord} (same : x.record.text = y.record.text) :
    x.record = y.record := by
  have h := x.recovery
  rw [same,y.recovery] at h
  exact (Except.ok.inj h).symm

def readRecord (s : String) := (checkedRecord s).map PrintedRecord.record

def Program.checkFact (p : Program) (f : Frame) (a : Atom) : Except String Unit := do
  let some sig := p.inputs.find? (·.name == a.name) | throw s!"unknown finding {a.name}"
  unless a.args.length == sig.args.length do throw s!"wrong arity of {a.name}"
  (sig.args.zip a.args).forM fun (role,x) => do
    let d ← p.domain role
    unless ((f.domains.lookup d).getD []).contains x do throw s!"{x} outside {d}"

def Program.checkDomain (p : Program) (entry : String × Names) : Except String Unit := do
  let (d,xs) := entry
  unless (p.roles.map Prod.snd).contains d && unique xs && !xs.isEmpty &&
    xs.all validName do throw s!"invalid domain {d}"

private def Record.checkReferences (p : Program) (r : Record) : Except String Unit := do
  let ds := r.frame.domains
  for (_,d) in p.roles do
    unless (ds.lookup d).isSome do throw s!"missing domain {d}"
  let times := r.frame.times.map Prod.fst
  unless times.eraseDups == times do throw "duplicate time"
  for (d,x) in times do
    unless ((ds.lookup d).getD []).contains x do throw s!"unknown timed value {x}"
  for key in r.closed do
    unless (p.inputs.map Atom.name).contains key do throw s!"unknown closure {key}"

def Record.check (p : Program) (r : Record) : Except String Unit := do
  let ds := r.frame.domains
  unless unique (ds.map Prod.fst) && unique r.closed && unique r.labels &&
    r.labels.all validName do throw "invalid or duplicate declaration"
  ds.forM p.checkDomain
  r.checkReferences p
  let atoms := r.fixed.map Prod.fst ++ r.disputed.map Prod.fst
  unless atoms.eraseDups == atoms do throw "duplicate finding"
  atoms.forM (p.checkFact r.frame)
  unless r.limits.eraseDups == r.limits do throw "duplicate constraint"
  for c in r.limits do
    unless unique c.labels && c.labels.all (r.labels.contains ·) do
      throw "unknown or repeated dispute in constraint"

def Record.lookup (r : Record) (answers : Answers) (a : Atom) : Except String Bool := do
  if let some b := r.fixed.lookup a then return b
  if let some label := r.disputed.lookup a then
    return ← needSome s!"missing assignment {label}" (answers.lookup label)
  if r.closed.contains a.name then return false
  throw s!"no finding for {a.text}"

def Record.allowed (r : Record) (xs : Answers) := r.limits.all (Constraint.holds xs)

def alternatives (r : Record) : Except String (List Answers) := do
  if r.labels.length > 8 then throw "demo limit of eight disputes"
  let admissible := (Inquiry.completions r.labels).filter r.allowed
  if admissible.isEmpty then throw "no admissible record"
  return admissible

structure Row where
  answers : Answers
  hits : List Hit
  deriving DecidableEq, Repr

def evaluate (doc : Document pol) (r : Record) : Except String (List Row) := do
  r.check doc.body
  let xs ← alternatives r
  xs.mapM fun a => do return ⟨a,← run doc r.frame (r.lookup a)⟩

def Row.outcomes (r : Row) := (r.hits.map Hit.conclusion).eraseDups

def anyFor (name : String) (r : Row) : Bool :=
  r.hits.any fun h => h.conclusion.name == name

def supports (a : Atom) (r : Row) : Bool := r.outcomes.contains a

def changed (a b : Answers) : Names :=
  (a.filter fun (k,v) => b.lookup k != some v).map Prod.fst

def distance (a b : Row) := (changed a.answers b.answers).length

/-- Search over actual admitted records. No path through single flips is assumed. -/
structure Witness (rs : List Row) (q : Row → Bool) where
  yes : Row
  no : Row
  left : yes ∈ rs
  right : no ∈ rs
  pos : q yes = true
  neg : q no = false
  least : ∀ x ∈ rs, ∀ y ∈ rs, q x = true → q y = false →
    distance yes no ≤ distance x y

def certify (rs : List Row) (q : Row → Bool) (a b : Row) : Option (Witness rs q) :=
  if h : a ∈ rs ∧ b ∈ rs ∧ q a = true ∧ q b = false ∧
    rs.all (fun x => rs.all fun y =>
      !q x || q y || decide (distance a b ≤ distance x y)) = true then
    some ⟨a,b,h.1,h.2.1,h.2.2.1,h.2.2.2.1,by
      intro x hx y hy tx fy
      have bound := List.all_eq_true.mp (List.all_eq_true.mp h.2.2.2.2 x hx) y hy
      simpa [tx,fy] using bound⟩
  else none

def contrast (rs : List Row) (q : Row → Bool) : Except String (Option (Witness rs q)) := do
  let pos := rs.filter q
  let neg := rs.filter (fun r => !q r)
  if pos.isEmpty || neg.isEmpty then return none
  let mut best : Option (Row × Row) := none
  for a in pos do
    for b in neg do
      match best with
      | none => best := some (a,b)
      | some (x,y) =>
        if distance a b < distance x y then best := some (a,b)
  let some (a,b) := best | throw "missing comparison"
  let some w := certify rs q a b | throw "comparison failed verification"
  return some w

theorem common_implies_some (rs : List Row) (name : String)
    (h : ∃ a : Atom, a.name = name ∧ ∀ r ∈ rs, ∃ hit ∈ r.hits, hit.conclusion = a) :
    ∀ r ∈ rs, anyFor name r = true := by
  obtain ⟨a,ha,all⟩ := h
  intro r hr
  obtain ⟨hit,mem,eq⟩ := all r hr
  exact List.any_eq_true.mpr ⟨hit,mem,by simp [eq,ha]⟩

def assignment (xs : Answers) : String :=
  String.intercalate ", " (xs.map fun (k,v) => quote k ++ " = " ++ Inquiry.yesNo v)

def report (rs : List Row) (name : String) (q : Row → Bool) : Except String String := do
  let n := (rs.filter q).length
  let mut s := s!"{name} in {n}/{rs.length}"
  if let some w ← contrast rs q then
    s := s ++ s!"\n    Minimum changes {distance w.yes w.no} — " ++
      namesText (changed w.yes.answers w.no.answers) ++
      "\n    Supported     " ++ assignment w.yes.answers ++
      "\n    Unsupported   " ++ assignment w.no.answers
  return s

def describe (doc : Document pol) (r : Record) : Except String String := do
  let rs ← evaluate doc r
  let mut out := [s!"{rs.length} admissible records out of {2 ^ r.labels.length} assignments"]
  for sig in doc.body.outputs do
    let tuples := ((rs.flatMap Row.outcomes).filter (·.name == sig.name)).eraseDups
    out := out ++ ["",← report rs ("Some tuple for " ++ quote sig.name) (anyFor sig.name)]
    if rs.all (anyFor sig.name) && !tuples.any (fun a => rs.all (supports a)) then
      out := out ++ ["  A result in every record. No single tuple in all records."]
    for a in tuples do
      out := out ++ [← report rs ("  " ++ a.text) (supports a)]
  return String.intercalate "\n" out

end Law.Rel
