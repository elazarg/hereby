import Law.English

/-! An editable alternative to the anonymous test tree. Publication checks each
    line separately. Elaboration checks scope and expands earlier definitions. -/
namespace Law.Draft

inductive Term where
  | finding (name : String)
  | use (name : String)
  | earlier (a b : String)
  | minimum (key : String) (amount : Nat)
  deriving DecidableEq, Repr

inductive Line where
  | define (name : String) (all : Bool)
  | test (positive : Bool) (term : Term)
  | rule (source guardName : String) (effect : Effect)
  deriving DecidableEq, Repr

def quote (s : String) := "\"" ++ s ++ "\""

def verb : Mode → String
  | .may => " may "
  | .must => " must "
  | .mustNot => " must not "
  | .countsAs => " counts as "

def effectText (e : Effect) := quote e.subject ++ verb e.mode ++ quote e.object

def termText : Term → String
  | .finding x => quote x
  | .use x => "clause " ++ quote x
  | .earlier a b => quote a ++ " is on an earlier day than " ++ quote b
  | .minimum x n => "the balance of " ++ quote x ++ " is at least " ++ toString n

def say : Line → String
  | .define x all => quote x ++ (if all then " holds when all apply" else " holds when any apply")
  | .test p t => (if p then "  " else "  not ") ++ termText t
  | .rule s g e => "Under " ++ quote s ++ " when " ++ quote g ++ " holds, " ++ effectText e ++ "."

abbrev validName := Law.English.valid

private def decode (s : String) : Option Line := do
  match s.splitOn "\"" with
  | ["", x, rest] =>
    guard (validName x)
    return .define x (rest == " holds when all apply")
  | ["Under ", src, " when ", g, " holds, ", subj, v, obj, "."] =>
    guard ([src,g,subj,obj].all validName)
    let m ← [Mode.may,.must,.mustNot,.countsAs].find? fun x => verb x == v
    return .rule src g ⟨subj, m, obj⟩
  | _ =>
    let p := !(s.startsWith "  not ")
    let t := if p then (s.drop 2).toString else (s.drop 6).toString
    match t.splitOn "\"" with
    | ["", x, ""] => guard (validName x); return .test p (.finding x)
    | ["clause ", x, ""] => guard (validName x); return .test p (.use x)
    | ["", a, " is on an earlier day than ", b, ""] =>
      guard (validName a && validName b)
      return .test p (.earlier a b)
    | ["the balance of ", x, rest] =>
      guard (validName x)
      return .test p (.minimum x (← (rest.dropPrefix " is at least ").toString.toNat?))
    | _ => none

def parseLine (s : String) : Option Line := do
  let x ← decode s
  guard (say x == s)
  return x

/-- Admission is local to a line. No inverse for the whole document is assumed. -/
abbrev Printable := {l : Line // parseLine (say l) = some l ∧ '\n' ∉ (say l).toList ∧ say l ≠ ""}

def admitLine (l : Line) : Option Printable :=
  if h : parseLine (say l) = some l ∧ '\n' ∉ (say l).toList ∧ say l ≠ "" then some ⟨l,h⟩ else none

def printLines (doc : List Printable) : String :=
  String.intercalate (String.singleton '\n') (doc.map fun r => say r.val)

def readLines (s : String) : Option (List Line) :=
  let lines := (s.split '\n').toList.map String.Slice.copy
  if lines = [""] then some [] else lines.mapM parseLine

private theorem readAll (doc : List Printable) :
    (doc.map (fun x => say x.val)).mapM parseLine = some (doc.map Subtype.val) := by
  induction doc with
  | nil => rfl
  | cons a l ih =>
    simp only [List.map_cons, List.mapM_cons, a.property.1, ih]
    rfl

theorem read_print (doc : List Printable) :
    readLines (printLines doc) = some (doc.map Subtype.val) := by
  have clean : ∀ s ∈ doc.map (fun x => say x.val), '\n' ∉ s.toList := by
    intro s h
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp h
    exact x.property.2.1
  unfold readLines printLines
  rw [String.toList_split_intercalate clean]
  split
  · rename_i h
    have : doc = [] := by cases doc <;> simp_all
    subst doc
    rfl
  · dsimp only
    split
    · rename_i h
      have empty : "" ∈ doc.map (fun x => say x.val) := by rw [h]; simp
      obtain ⟨x, _, eq⟩ := List.mem_map.mp empty
      exact absurd eq x.property.2.2
    · exact readAll doc

theorem injective {a b : List Printable} (eq : printLines a = printLines b) : a = b := by
  have h := congrArg readLines eq
  rw [read_print, read_print] at h
  have m := Option.some.inj h
  clear h eq
  induction a generalizing b with
  | nil => cases b <;> simp_all
  | cons x xs ih =>
    cases b with
    | nil => contradiction
    | cons y ys =>
      have p := List.cons.inj m
      rw [Subtype.ext p.1, ih p.2]

structure Definition where
  name : String
  all : Bool
  tests : List Test := []

structure Build where
  current : Option Definition := none
  env : List (String × Test) := []
  rules : Book := []

private def joinTests (all : Bool) (first : Test) (rest : List Test) :=
  rest.foldl (if all then Test.both else Test.either) first

private def finish (b : Build) : Except String Build := do
  let some defn := b.current | return b
  let x :: xs := defn.tests.reverse | throw s!"empty clause {defn.name}"
  return {b with current := none, env := (defn.name, joinTests defn.all x xs) :: b.env}

private def resolve (b : Build) (x : String) : Except String Test :=
  match b.env.lookup x with
  | some t => .ok t
  | none => .error s!"expected an earlier definition of {x}"

def applyLine (b : Build) (l : Line) : Except String Build := do
  match l with
  | .define name all =>
    let b ← finish b
    if (b.env.lookup name).isSome then throw s!"duplicate clause {name}"
    return {b with current := some ⟨name,all,[]⟩}
  | .test pos term =>
    let some d := b.current | throw "test outside a definition"
    let t ← match term with
      | .finding x => pure (Test.fact x)
      | .use x => resolve b x
      | .earlier a c => pure (.before a c)
      | .minimum k n => pure (.stock k n)
    return {b with current := some {d with tests := (if pos then t else .neg t) :: d.tests}}
  | .rule source g e =>
    let b ← finish b
    if b.rules.any (·.source == source) then throw s!"duplicate rule {source}"
    let t ← resolve b g
    return {b with rules := ⟨source,t,e⟩ :: b.rules}

def compile (ls : List Line) : Except String Book := do
  let b ← finish (← ls.foldlM applyLine {})
  if b.rules.isEmpty then throw "no consequences"
  return b.rules.reverse

structure Document where
  lines : List Printable
  book : Book
  linked : compile (lines.map Subtype.val) = .ok book

def publish (lines : List Printable) : Except String Document :=
  match h : compile (lines.map Subtype.val) with
  | .error e => .error e
  | .ok book => .ok ⟨lines,book,h⟩

theorem same_book {x y : Document} (h : printLines x.lines = printLines y.lines) :
    x.book = y.book := by
  have link := x.linked
  rw [injective h, y.linked] at link
  exact (Except.ok.inj link).symm

/-- One optional trailing LF is file framing. No other whitespace is ignored. -/
def load (text : String) : Except String Document := do
  let mut acc := []
  for (s,i) in ((text.dropSuffix "\n").toString.splitOn "\n").zipIdx do
    let some l := parseLine s | throw s!"line {i+1} is not canonical"
    let some p := admitLine l | throw s!"line {i+1} is not printable"
    acc := p :: acc
  publish acc.reverse

end Law.Draft
