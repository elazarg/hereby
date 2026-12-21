import Law.Prose.Document

/-! Recoverable paragraph views. Each heading names the conclusion and
    binds its roles. Grounds are alternatives. The appendix is the finite
    signature and record, and may never carry a hidden rule. -/
namespace Law.Prose
namespace Vocabulary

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

private def scopeBody (v : Vocabulary) (s : String) (all := false) : Except String String := do
  let universal := " " ++ v.word "holds" ++ " "
  if all && v.word "holds" != "" && s.startsWith universal then
    return ← ungroup (s.drop universal.length).toString
  let marker := " " ++ v.word "where" ++ " "
  unless s.startsWith marker do throw s!"expected {marker} after a binding"
  ungroup (s.drop marker.length).toString

private def questions (v : Vocabulary) (s : String) : Except String (List String) := do
  let first := v.word "whether" ++ " "
  let keys ← ungroup s
  unless keys.startsWith first do throw "expected a question"
  return (keys.drop first.length).toString.splitOn (", " ++ first)

private def positive (v : Vocabulary) (s : String) : Except String Call := do
  let .call a ← v.atom s | throw "expected a positive predicate"
  return a

private def alignment (v : Vocabulary) (s : String) : Except String (List (Call × Call)) := do
  (← v.questions s).mapM fun question => do
    let marker := v.word "counterpart"
    if !marker.isEmpty then
      if let some (a,b) := splitAtWord question marker then
        return (← v.positive a, ← v.positive b)
    let a ← v.positive question
    return (a,a)

mutual
private partial def parseCondition (v : Vocabulary) (s : String)
    (previous : Option Term := none) : Except String Formula := do
  if let some (x,y) := splitAtWord s (v.word "or") then
    let left ← parseCondition v x
    return .or left (← parseCondition v y ((v.lastSubject left false).map Prod.fst))
  if let some (x,y) := splitAtWord s (v.word "and") then
    let left ← parseCondition v x
    return .and left (← parseCondition v y ((v.lastSubject left).map Prod.fst))
  for (key,op) in comparisons do
    if let some (x,y) := splitAtWord s (v.word key) then
      return .compare op (← parseQuantity v x) (← parseQuantity v y)
  if s.startsWith "(" then return ← parseCondition v (← ungroup s)
  let neg := v.word "neg" ++ " "
  if s.startsWith neg then
    return .neg (← parseCondition v (← ungroup (s.drop neg.length).toString))
  let clause := v.word "clause" ++ " “"
  if s.startsWith clause then
    let [label,tail] := (s.drop clause.length).toString.splitOn ("” " ++ v.word "supports" ++ " ")
      | throw "expected a labelled clause application"
    let .call a ← v.atom (← ungroup tail) | throw "expected a positive head"
    return .applies label a
  for (key,all,whole) in [("allRecords",true,true),("someRecords",false,true),
      ("allCases",true,false),("someCases",false,false)] do
    let marker := v.word key
    if !marker.isEmpty && s.startsWith (marker ++ " ") then
      let some (scope,body) := splitAtWord s (v.word "holds")
        | throw "expected a scoped question about alternatives"
      let (inputs,reports) ← match splitAtWord scope (v.word "matching") with
        | some (inputs,view) => do pure (inputs, ← v.alignment view)
        | none => pure (scope,[])
      let sources ← if whole then do
          unless inputs == marker do throw "unexpected text after record quantifier"
          pure none
        else some <$> (← v.questions (inputs.drop (marker.length+1)).toString).mapM v.positive
      return .across all sources (← parseCondition v (← ungroup body)) reports
  for (key,all) in [("every",true),("some",false),("none",false)] do
    let marker := v.word key ++ " "
    if s.startsWith marker then
      let ((x,t),tail) ← v.takeRole (s.drop marker.length).toString
      let q := Formula.quantify all x t (← parseCondition v (← v.scopeBody tail all))
      return if key == "none" then .neg q else q
  v.atom s previous

private partial def parseQuantity (v : Vocabulary) (s : String) : Except String Quantity := do
  let plus := splitAtWord s "+"
  let minus := splitAtWord s "−"
  if let some (x,y) := minus then
    if (plus.map (·.1.length)).getD 0 < x.length then
      return .sub (← parseQuantity v x) (← parseQuantity v y)
  if let some (x,y) := plus then
    return .add (← parseQuantity v x) (← parseQuantity v y)
  if let some (x,y) := splitAtWord s "×" then
    return .mul (← parseQuantity v x) (← parseQuantity v y)
  if s.startsWith "(" then return ← parseQuantity v (← ungroup s)
  if let some k := s.toNat? then
    unless s == toString k do throw s!"noncanonical amount {s}"
    return .scalar (.value s)
  for (d,name) in v.sorts do
    let suffix := " ‹" ++ name ++ "›"
    if s.endsWith suffix then
      let n := (s.dropEnd suffix.length).toString
      if let some k := n.toNat? then
        unless n == toString k do throw s!"noncanonical amount {n}"
        return .measured k d
    if s == v.word "size" ++ " ‹" ++ name ++ "›" then return .size d
  for key in ["count","sum"] do
    let marker := v.word key ++ " "
    if s.startsWith marker then
      let ((x,t),tail) ← v.takeRole (s.drop marker.length).toString
      if key == "count" then return .count x t (← parseCondition v (← v.scopeBody tail))
      let over := " " ++ v.word "over" ++ " "
      let mut body := tail
      let mut indices := []
      while body.startsWith over do
        let (index,rest) ← v.takeRole (body.drop over.length).toString
        indices := index :: indices
        body := rest
      return .sumOver indices.reverse x t (← parseCondition v (← v.scopeBody body))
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
  let v := v.underHeading r.roles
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
  let result := {b with relations := rs.reverse, assumptions := assumptions.toList}
  discard <| result.elaborate
  v.checkFields result
  return result

/-- Check the inverse on this publication, including its finite record. -/
def inspect (v : Vocabulary) (book : Book) : Except String (String × List Block) := do
  discard <| book.elaborate
  let blocks ← v.blocks book
  let mut lines := #[]
  for block in blocks do
    if block.kind == "heading" && lines.size > book.assumptions.length then
      lines := lines.push ""
    lines := lines.push block.text
  let full := lines.toList ++ ["","---"] ++ (← Text.declarations book)
  let page := String.intercalate "\n" full ++ "\n"
  Text.checkRecovery book (← v.read page)
  return (page,blocks)

def publish (v : Vocabulary) (book : Book) : Except String String :=
  (v.inspect book).map Prod.fst

/-- For a static reader, check every selection using the complete
    dictionary. Store only blocks that differ from the starting edition. -/
def variants (v : Vocabulary) (book : Book) (base : List Block) :
    Except String (List (List String × List (Nat × Block))) := do
  let selections := Style.rules.foldl (fun sets name => sets ++ sets.map (· ++ [name])) [[]]
  selections.mapM fun names => do
    let key := if names.isEmpty then "explicit" else String.intercalate "," names
    let style ← Style.select key
    let (_,blocks) ← ({v with style}.inspect book).mapError fun e => s!"style {key} — {e}"
    unless blocks.length == base.length do throw "wording changed paragraph count"
    let edits := ((blocks.zip base).zipIdx.filterMap fun ((b,old),i) =>
      if b.text == old.text then none else some (i,b))
    return (names,edits)

end Vocabulary
end Law.Prose
