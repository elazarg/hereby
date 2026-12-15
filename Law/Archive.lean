import Law.Statements

/-! Post-score experiment. A statement's subject may end without anyone
    retracting it. Bound the actively disputed set, not the historical file. -/
namespace Law.Archive
open Law.Testimony Law.Draft Law.Rel

structure Span where
  id : String
  last : Nat
  deriving Repr, DecidableEq

def Span.text (x : Span) := "Limit " ++ quote x.id ++ s!" through day {x.last}"

structure Archive where
  file : Law.Testimony.File
  limits : List Span
  deriving Repr, DecidableEq

def Archive.text (a : Archive) :=
  String.intercalate "\n" (a.file.text :: a.limits.map Span.text)

def decode (s : String) : Except String Archive := do
  let lines := s.splitOn "\n"
  let base := lines.takeWhile fun l => !l.startsWith "Limit "
  let file ← Law.Testimony.parse (String.intercalate "\n" base)
  let limits ← (lines.drop base.length).mapM fun l => do
    let ["Limit ",id,tail] := l.splitOn "\"" | throw "expected a statement limit"
    let day ← needSome "expected a last day" (tail.dropPrefix " through day ").toString.toNat?
    return Span.mk id day
  let a := Archive.mk file limits
  if a.text != s then throw "expected canonical limits"
  return a

def Archive.validate (a : Archive) (labels : Names) : Except String Unit := do
  let f := a.file
  let ids := f.statements.map Statement.id
  unless unique ids && unique (a.limits.map Span.id) do throw "duplicate identity or scope"
  if let .requireSource name := f.policy then
    unless f.statements.any (·.bySource == name) do throw "unknown authority"
  unless f.withdrawals.all (fun x => ids.contains x.target) do throw "unknown retraction target"
  for s in f.statements do
    let localFile := File.mk .together [s] (f.withdrawals.filter (·.target == s.id))
    localFile.validate labels
  for x in a.limits do
    let some s := f.statements.find? (·.id == x.id) | throw "unknown scope"
    if x.last < s.stamp.effective then throw "empty span"

structure Checked where
  doc : Archive
  round : decode doc.text = .ok doc

def load (s : String) (labels : Names) : Except String Checked := do
  let a ← decode (s.dropSuffix "\n").toString
  a.validate labels
  match h : decode a.text with
  | .ok b =>
    if e : b = a then return ⟨a,by rw [e] at h; exact h⟩
    else throw "archive recovery failed"
  | .error msg => throw msg

theorem injective {a b : Checked} (h : a.doc.text = b.doc.text) : a.doc = b.doc := by
  have e := a.round
  rw [h,b.round] at e
  exact (Except.ok.inj e).symm

def current (a : Archive) (day known : Nat) :=
  (active a.file day known).filter fun s =>
    a.limits.all fun l => decide (l.id = s.id → day ≤ l.last)

theorem expired {a : Archive} {l : Span} (mem : l ∈ a.limits) {s : Statement}
    (id : l.id = s.id) {day : Nat} (past : l.last < day) (known : Nat) :
    s ∉ current a day known := by
  intro h
  have ok := List.all_eq_true.mp (List.mem_filter.mp h).2 l mem
  exact Nat.not_le.mpr past ((of_decide_eq_true ok) id)

theorem unbounded (f : Law.Testimony.File) (d k : Nat) :
    current ⟨f,[]⟩ d k = active f d k := by simp [current]

structure Study where
  source : Checked
  rows : List Row

def prepare (rules record text : String) : Except String Study := do
  let doc ← Law.Rel.load rules
  let r ← readRecord record
  let a ← load text r.labels
  return ⟨a,← Law.Rel.evaluate doc r⟩

def Study.atTime (s : Study) (day known : Nat) : Except String Review := do
  let a := s.source.doc
  let live := current a day known
  if live.length > 8 then throw "demo limit of eight active statements"
  return ⟨a.file.policy,live,s.rows,resolve a.file.policy live s.rows,clashes s.rows live⟩

end Law.Archive
