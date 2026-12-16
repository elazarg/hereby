import Law.Prose.Vocabulary

/-! Recoverable paragraph views. Each heading names the conclusion and
    binds its roles. Grounds are alternatives. The appendix is the finite
    signature and record, and may never carry a hidden rule. -/
namespace Law.Prose
namespace Vocabulary

private def wrap (yes : Bool) (s : String) := if yes then "(" ++ s ++ ")" else s

private def comparisons : List (String × Comparison) :=
  [("lt",.lt),("le",.le),("eq",.eq),("ge",.ge),("gt",.gt)]

mutual
private def condition (v : Vocabulary) (level : Nat) : Formula → Except String String
  | .call a => v.say a
  | .equal a b => v.equality a b false
  | .neg (.equal a b) => v.equality a b true
  | .neg (.quantify false x d q) => do
    return v.word "none" ++ " " ++ (← v.role (x,d)) ++ " " ++ v.word "where" ++ " (" ++
      (← condition v 0 q) ++ ")"
  | .neg q => do
    if let .call a := q then
      if (v.predicates.lookup ("!" ++ a.name)).isSome then return ← v.say a true
    return v.word "neg" ++ " (" ++ (← condition v 0 q) ++ ")"
  | .and x y => do
    return wrap (level > 2) ((← condition v 2 x) ++ " " ++ v.word "and" ++ " " ++ (← condition v 3 y))
  | .or x y => do
    -- Put parentheses around mixed conjunctions and alternatives even
    -- when precedence alone would suffice for the reader.
    return wrap (level > 1) ((← condition v 3 x) ++ " " ++ v.word "or" ++ " " ++ (← condition v 3 y))
  | .quantify all x d q => do
    let prefixText := v.word (if all then "every" else "some")
    return prefixText ++ " " ++ (← v.role (x,d)) ++ " " ++ v.word "where" ++ " (" ++
      (← condition v 0 q) ++ ")"
  | .compare op l r => do
    let some (key,_) := comparisons.find? (·.2 == op) | throw "unknown comparison"
    return (← quantity v 0 l) ++ " " ++ v.word key ++ " " ++ (← quantity v 0 r)

private def quantity (v : Vocabulary) (level : Nat) : Quantity → Except String String
  | .scalar (.value n) => return n
  | .scalar t => v.term t
  | .size d => do
    let some s := v.sorts.lookup d | throw s!"missing type name {d}"
    return v.word "size" ++ " ‹" ++ s ++ "›"
  | .scale k q => do return s!"{k} × " ++ (← quantity v 1 q)
  | .add p q => do return wrap (level > 0) ((← quantity v 0 p) ++ " + " ++ (← quantity v 1 q))
  | .count x d q => do
    return v.word "count" ++ " " ++ (← v.role (x,d)) ++ " " ++ v.word "where" ++
      " (" ++ (← condition v 0 q) ++ ")"
  | .sum i rows a unit q => do
    return v.word "sum" ++ " " ++ (← v.role (a,unit)) ++ " " ++ v.word "over" ++
      " " ++ (← v.role (i,rows)) ++ " " ++ v.word "where" ++ " (" ++ (← condition v 0 q) ++ ")"
end

private def linesOf (v : Vocabulary) : Formula → Except String String
  | .and l r => do return (← linesOf v l) ++ "\n  " ++ v.word "and" ++ " " ++ (← v.condition 3 r)
  | q => v.condition 2 q

private def paragraph (v : Vocabulary) (r : Relation) : Except String (List String) := do
  let head := Call.mk r.name (r.roles.map fun (x,_) => .role x)
  let mut lines := #["## " ++ v.enclose "heading" (← v.say head)]
  if let some c := r.coverage then
    lines := lines.push ("> " ++ v.enclose "scope" (← v.say c))
  for c in r.clauses do
    let ws ← c.witnesses.mapM v.role
    let intro := if ws.isEmpty then "" else v.word "witness" ++ " " ++ String.intercalate ", " ws ++ ", "
    lines := lines.push ("[" ++ c.label ++ "] " ++ intro ++ (← v.linesOf c.body) ++ ".")
  return lines.toList ++ [""]

/-- Split at the last outer connective. Names and nested scopes are protected. -/
private def splitAtWord (s key : String) : Option (String × String) := Id.run do
  let words := s.splitOn " "
  let connector := key.splitOn " "
  let mut depth := 0
  let mut split := none
  for (w,i) in words.zipIdx do
    if depth == 0 && w == connector.head? && (words.drop i).take connector.length == connector then split := some i
    for c in w.toList do
      if c == '(' || c == '‹' || c == '“' then depth := depth + 1
      if c == ')' || c == '›' || c == '”' then depth := depth - 1
  let some i := split | return none
  return some (String.intercalate " " (words.take i),String.intercalate " " (words.drop (i+connector.length)))

private def ungroup (s : String) : Except String String := do
  unless s.startsWith "(" && s.endsWith ")" do throw s!"expected a parenthesized scope at {s}"
  return ((s.drop 1).dropEnd 1).toString

private def takeRole (v : Vocabulary) (s : String) : Except String ((String × String) × String) := do
  let name := (s.takeWhile (· != '›')).toString ++ "›"
  return (← v.readRole name, (s.drop name.length).toString)

private def scopeBody (v : Vocabulary) (s : String) : Except String String := do
  let marker := " " ++ v.word "where" ++ " "
  unless s.startsWith marker do throw s!"expected {marker} after a binding"
  ungroup (s.drop marker.length).toString

mutual
private partial def parseCondition (v : Vocabulary) (s : String) : Except String Formula := do
  if let some (x,y) := splitAtWord s (v.word "or") then
    return .or (← parseCondition v x) (← parseCondition v y)
  if let some (x,y) := splitAtWord s (v.word "and") then
    return .and (← parseCondition v x) (← parseCondition v y)
  for (key,op) in comparisons do
    if let some (x,y) := splitAtWord s (v.word key) then
      return .compare op (← parseQuantity v x) (← parseQuantity v y)
  if s.startsWith "(" then return ← parseCondition v (← ungroup s)
  let neg := v.word "neg" ++ " "
  if s.startsWith neg then
    return .neg (← parseCondition v (← ungroup (s.drop neg.length).toString))
  for (key,all) in [("every",true),("some",false),("none",false)] do
    let marker := v.word key ++ " "
    if s.startsWith marker then
      let ((x,t),tail) ← v.takeRole (s.drop marker.length).toString
      let q := Formula.quantify all x t (← parseCondition v (← v.scopeBody tail))
      return if key == "none" then .neg q else q
  v.atom s

private partial def parseQuantity (v : Vocabulary) (s : String) : Except String Quantity := do
  if let some (x,y) := splitAtWord s "+" then
    return .add (← parseQuantity v x) (← parseQuantity v y)
  if s.startsWith "(" then return ← parseQuantity v (← ungroup s)
  if let some k := (s.takeWhile Char.isDigit).toString.toNat? then
    if s == toString k then return .scalar (.value s)
    let marker := s!"{k} × "
    unless s.startsWith marker do throw s!"invalid multiplier {s}"
    return .scale k (← parseQuantity v (s.drop marker.length).toString)
  for (d,name) in v.sorts do
    if s == v.word "size" ++ " ‹" ++ name ++ "›" then return .size d
  for key in ["count","sum"] do
    let marker := v.word key ++ " "
    if s.startsWith marker then
      let ((x,t),tail) ← v.takeRole (s.drop marker.length).toString
      if key == "count" then return .count x t (← parseCondition v (← v.scopeBody tail))
      let over := " " ++ v.word "over" ++ " "
      unless tail.startsWith over do throw s!"expected {over} before the index"
      let ((i,d),body) ← v.takeRole (tail.drop over.length).toString
      return .sum i d x t (← parseCondition v (← v.scopeBody body))
  return .scalar (.role (← v.readRole s).1)
end

private def conclusion (v : Vocabulary) (key s : String) : Except String Call := do
  let some phrase := v.enclosed? key s | throw s!"expected {key}"
  let .call a ← v.atom phrase | throw "expected a positive predicate"
  return a

private def heading (v : Vocabulary) (s : String) : Except String Relation := do
  let a ← v.conclusion "heading" s
  let xs ← a.args.mapM fun t => do
    let .role x := t | throw "the head needs roles"
    let some (key,_) := v.roles.find? (·.1.1 == x) | throw s!"unknown role {x}"
    return key
  return ⟨a.name,xs,[],none⟩

private def clause (v : Vocabulary) (s : String) : Except String Clause := do
  let [label,body] := s.splitOn "] " | throw "expected [label] followed by a condition"
  unless label.startsWith "[" && label.length > 1 && body.endsWith "." do
    throw "missing clause label or final period"
  let mut rest := (body.dropEnd 1).toString
  let mut ws := #[]
  let intro := v.word "witness" ++ " "
  if rest.startsWith intro then
    rest := (rest.drop intro.length).toString
    repeat
      let (role,tail) ← v.takeRole rest
      unless tail.startsWith ", " do throw "expected a comma after a witness"
      ws := ws.push role
      rest := (tail.drop 2).toString
      if !rest.startsWith "‹" || !((rest.dropWhile (· != '›')).startsWith "›, ") then break
  return ⟨(label.drop 1).toString,ws.toList,← v.parseCondition rest⟩

private def addLine (v : Vocabulary) (rs : List Relation) (line : String) :
    Except String (List Relation) := do
  if line.startsWith "## " then return (← v.heading (line.drop 3).toString) :: rs
  let r :: prev := rs | throw "expected a heading"
  if line.startsWith "> " then
    unless r.coverage.isNone && r.clauses.isEmpty do throw "place one scope before the grounds"
    let gate ← v.conclusion "scope" (line.drop 2).toString
    return {r with coverage := some gate} :: prev
  let c ← v.clause line
  return {r with clauses := r.clauses ++ [c]} :: prev

def read (v : Vocabulary) (page : String) : Except String Book := do
  let lines := (page.splitOn "\n").map (·.trimAscii.toString)
  let i := lines.idxOf "---"
  if i == lines.length then throw "missing --- before declarations"
  let b ← Text.read (String.intercalate "\n" (lines.drop (i+1)))
  unless b.relations.isEmpty && b.assumptions.isEmpty do
    throw "the appendix cannot define rules or assumptions"
  let mut logical := []
  for (line,n) in (lines.take i).zipIdx do
    if line.startsWith (v.word "and" ++ " ") || line.startsWith (v.word "or" ++ " ") then
      let (prev,k) :: tail := logical | throw s!"unexpected continuation on line {n+1}"
      logical := (prev ++ " " ++ line,k) :: tail
    else
      logical := (line,n) :: logical
  let mut rs := []
  let mut assumptions := #[]
  for (line,n) in logical.reverse do
    unless line.isEmpty do
      if line.startsWith "! " then
        let some s := v.enclosed? "assume" (line.drop 2).toString | throw "malformed assumption"
        assumptions := assumptions.push (← v.parseCondition s)
      else
        rs ← (v.addLine rs line).mapError fun msg => s!"line {n+1} — {msg}"
  if rs.isEmpty then throw "no rule paragraphs"
  return {b with relations := rs.reverse, assumptions := assumptions.toList}

/-- Check the inverse on this publication, including its finite record. -/
def publish (v : Vocabulary) (book : Book) : Except String String := do
  let paragraphs ← book.relations.mapM v.paragraph
  let assumptions ← book.assumptions.mapM fun q => do
    return "! " ++ v.enclose "assume" (← v.condition 0 q)
  let lines := assumptions ++ paragraphs.flatten ++ ["---"] ++ (← Text.declarations book)
  let page := String.intercalate "\n" lines ++ "\n"
  Text.checkRecovery book (← v.read page)
  return page

end Vocabulary
end Law.Prose
