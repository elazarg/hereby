import Law.Rules

/-! Trial A's controlled English. Indented prefix blocks preserve association.
    Only books with a checked inverse are admitted for publication. -/
namespace Law.English

private def label (s : String) : String := "\"" ++ s ++ "\""

private def verb : Mode → String
  | .may => " may "
  | .must => " must "
  | .mustNot => " must not "
  | .countsAs => " counts as "

private def lines (pad : String) : Test → List String
  | .fact q => [pad ++ "the finding is " ++ label q]
  | .every g p => [pad ++ "everyone in " ++ label g ++ " satisfies " ++ label p]
  | .someMember g p => [pad ++ "someone in " ++ label g ++ " satisfies " ++ label p]
  | .majority g p => [pad ++ "more than half of " ++ label g ++ " satisfy " ++ label p]
  | .stock x n => [pad ++ "the balance of " ++ label x ++ " is at least " ++ toString n]
  | .within a b n =>
    [pad ++ label b ++ " falls 0 to " ++ toString n ++ " days after " ++ label a ++ " inclusive"]
  | .before a b => [pad ++ label a ++ " is on an earlier day than " ++ label b]
  | .neg t => (pad ++ "the following is false") :: lines (pad ++ "  ") t
  | .both l r =>
    (pad ++ "both hold") :: (lines (pad ++ "  ") l ++ lines (pad ++ "  ") r)
  | .either l r =>
    (pad ++ "at least one holds") :: (lines (pad ++ "  ") l ++ lines (pad ++ "  ") r)

private def paragraph (r : Rule) : String :=
  String.intercalate "\n" <|
    ["Under " ++ label r.source ++ ", if"] ++ lines "  " r.condition ++
    ["then " ++ label r.effect.subject ++ verb r.effect.mode ++ label r.effect.object ++ "."]

def render (b : Book) : String := String.intercalate "\n\n" (b.map paragraph)

/-- A shared display policy for source identifiers and tagged reports.
    This filters invisible separators and formatting controls. It is not
    a guarantee against lookalikes in arbitrary fonts or scripts. -/
def printable (s : String) := s.toList.all fun c =>
  let n := c.toNat
  n ≥ 32 && !(127 ≤ n && n ≤ 160) && n != 0xad && n != 0x034f && n != 0x061c &&
    n != 0x1680 && !(0x180b ≤ n && n ≤ 0x180f) && !(0x2000 ≤ n && n ≤ 0x200f) &&
    !(0x2028 ≤ n && n ≤ 0x202f) && !(0x205f ≤ n && n ≤ 0x206f) && n != 0x3000 &&
    !(0xfe00 ≤ n && n ≤ 0xfe0f) && n != 0xfeff && !(0xe0000 ≤ n && n ≤ 0xe01ef)

def valid (s : String) : Bool :=
  !s.isEmpty && s.trimAscii.toString == s && !s.contains '"' && printable s

private def parseAtom (s : String) : Option Test := do
  match s.splitOn "\"" with
  | ["the finding is ", q, ""] => guard (valid q); return .fact q
  | ["everyone in ", g, " satisfies ", p, ""] =>
    guard (valid g && valid p)
    return .every g p
  | ["someone in ", g, " satisfies ", p, ""] =>
    guard (valid g && valid p)
    return .someMember g p
  | ["more than half of ", g, " satisfy ", p, ""] =>
    guard (valid g && valid p)
    return .majority g p
  | ["the balance of ", x, n] =>
    guard (valid x)
    return .stock x (← (n.dropPrefix " is at least ").toString.toNat?)
  | ["", a, " is on an earlier day than ", b, ""] =>
    guard (valid a && valid b)
    return .before a b
  | ["", b, n, a, " inclusive"] =>
    guard (valid a && valid b)
    let k := ((n.dropPrefix " falls 0 to ").dropSuffix " days after ").toString
    return .within a b (← k.toNat?)
  | _ => none

private def parseTest : Nat → List String → Option (Test × List String)
  | 0, _ | _, [] => none
  | fuel + 1, head :: more => do
    let s := head.trimAscii.toString
    if s == "the following is false" then
      let (x, rest) ← parseTest fuel more
      return (.neg x, rest)
    if s == "both hold" || s == "at least one holds" then
      let (x, rest) ← parseTest fuel more
      let (y, final) ← parseTest fuel rest
      return ((if s == "both hold" then .both x y else .either x y), final)
    return (← parseAtom s, more)

private def parseRule (s : String) : Option Rule := do
  let first :: rest := s.splitOn "\n" | none
  let ["Under ", src, ", if"] := first.splitOn "\"" | none
  let (t, [last]) ← parseTest rest.length rest | none
  let ["then ", actor, op, obj, "."] := last.splitOn "\"" | none
  guard (valid src && valid actor && valid obj)
  let m ← [Mode.may, .must, .mustNot, .countsAs].find? (fun a => verb a == op)
  return ⟨src, t, actor, m, obj⟩

/-- Reject noncanonical whitespace, punctuation, grouping or decimal notation. -/
def read? (s : String) : Option Book := do
  let b ← if s.isEmpty then some [] else (s.splitOn "\n\n").mapM parseRule
  guard (render b == s)
  return b

/-- A book the publisher has admitted. Its evidence is erased at runtime. -/
def Published := { b : Book // read? (render b) = some b }

def publish? (b : Book) : Option Published :=
  if h : read? (render b) = some b then some ⟨b, h⟩ else none

def text (p : Published) := render p.val

theorem read_text (p : Published) : read? (text p) = some p.val := p.property

theorem injective {p q : Published} (h : text p = text q) : p = q := by
  have eq := congrArg read? h
  rw [read_text, read_text] at eq
  exact Subtype.ext (Option.some.inj eq)

end Law.English
