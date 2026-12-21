import Law.Book

/-! Vocabulary lives at the boundary. The same parser can emit the book
    in another vocabulary while it reads. Only grammar positions change. -/
namespace Law.Text

private def symbols := ["(",")",",",":","=","<",">","+","*"]
private def keys := ["kind","role","unit","point","category","type","extend","input","closed","open","assume","yes","no","vary","define","when","under",
  "for","if","and","or","not","some","every","across","record","matching","with","applies","count","sum","size"]

structure Lexicon where
  words : List (String × String) := []

def Lexicon.spell (l : Lexicon) (key : String) := (l.words.lookup key).getD key

/-- Capture the spaces before each token. Double quotes protect labels
    and unit names, including embedded punctuation and comment marks. -/
private def scan (line : String) (splitSlash := false) : Except String (List (String × String) × String) := do
  let mut tokens := #[]
  let mut space := ""
  let mut token := ""
  let mut quoted := false
  let mut comment := false
  for c in line.toList do
    if comment then
      space := space.push c
    else if c == '"' then
      quoted := !quoted
      token := token.push c
    else if quoted then
      token := token.push c
    else if c.isWhitespace || c == '#' || symbols.contains (toString c) || (splitSlash && c == '/') then
      if !token.isEmpty then
        tokens := tokens.push (space,token)
        space := ""
        token := ""
      if c == '#' then comment := true
      if comment || c.isWhitespace then space := space.push c
      else
        tokens := tokens.push (space,toString c)
        space := ""
    else token := token.push c
  if quoted then throw "unterminated quoted label or unit name"
  if !token.isEmpty then return ((tokens.push (space,token)).toList,"")
  return (tokens.toList,space)

private def tokens (s : String) : Except String (List String) := do
  return (← scan s).1.map Prod.snd

def Lexicon.read (src : String) : Except String Lexicon := do
  let mut words := []
  for line in src.splitOn "\n" do
    let xs ← tokens line
    if xs.isEmpty then continue
    let [key,w] := xs | throw s!"expected keyword and spelling in {line}"
    if w.contains '"' || !keys.contains key || symbols.contains w || w == "-" || w.startsWith "\\" || w.startsWith "@" then
      throw s!"invalid vocabulary entry {line}"
    if (words.lookup key).isSome then throw s!"repeated keyword {key}"
    words := (key,w) :: words
  let l : Lexicon := ⟨words⟩
  unless (keys.map l.spell).Nodup do throw "ambiguous vocabulary"
  return l

private structure Cursor where
  rest : List String
  src : Lexicon
  dst : Lexicon
  out : List String := []
  /-- Only a stand-alone quantity has a complete lexical scope at parse
      time. A clause can also read roles from its enclosing definition. -/
  queryRoles : Option (List String) := none

private abbrev Parse := StateT Cursor (Except String)

private def peek (key : String) : Parse Bool := do
  let st ← get
  return st.rest.head? == some (st.src.spell key)

private def literal (reserved : List String) : Parse String := do
  let st ← get
  let x :: xs := st.rest | throw "unexpected end of line"
  let v := if x.startsWith "\\" then (x.drop 1).toString else x
  let escaped := (x != v && v.startsWith '"') || v.startsWith "\\" || reserved.any (fun k => st.dst.spell k == v)
  let out := if escaped then "\\" ++ v else v
  set {st with rest := xs, out := out :: st.out}
  return v

private def nameIn (reserved : List String) : Parse String := do
  let s ← literal reserved
  if s.isEmpty || s.contains '"' || symbols.contains s then throw s!"expected a name, found {s}"
  return s

private def word := nameIn []

private def eat (key : String) : Parse Bool := do
  unless ← peek key do return false
  let st ← get
  set {st with rest := st.rest.drop 1, out := st.dst.spell key :: st.out}
  return true

private def need (key : String) : Parse Unit := do
  unless ← eat key do throw s!"expected {(← get).src.spell key}"

private def commaList (part : Parse α) : Parse (List α) := do
  let mut xs := [← part]
  while ← eat "," do xs := (← part) :: xs
  return xs.reverse

private def args (part : Parse α) : Parse (List α) := do
  need "("
  if ← eat ")" then return []
  let xs ← commaList part
  need ")"
  return xs

private def role : Parse (String × String) := do
  let x ← word
  need ":"
  return (x,← word)

private def term (x : String) : Parse Term := do
  if x.startsWith "@" then return .value (x.drop 1).toString
  if let some bound := (← get).queryRoles then
    unless bound.contains x do return .value x
  return .role x

private def binding (roles : Binding) (p : Parse α) : Parse α := do
  let before := (← get).queryRoles
  modify fun st => {st with queryRoles := before.map (roles.map Prod.fst ++ ·)}
  let q ← p
  modify fun st => {st with queryRoles := before}
  return q

private def call (name : String) : Parse Call := do
  return ⟨name, ← (← args word).mapM term⟩

private def comparison : Parse Comparison := do
  match ← literal [] with
  | "=" => return .eq
  | "<" => return if ← eat "=" then .le else .lt
  | ">" => return if ← eat "=" then .ge else .gt
  | _ => throw "expected a comparison"

private def reserved := ["not","every","some","across","applies","count","sum","size"]

private def calls (where_ : String) : Parse (List Call) := do
  let xs ← args do call (← word)
  if xs.isEmpty then throw s!"{where_} needs at least one cell"
  return xs

private def alignment : Parse (List (Call × Call)) := do
  let pairs ← args do
    let a ← call (← word)
    if ← eat "with" then return (a, ← call (← word))
    return (a,a)
  if pairs.isEmpty then throw "matching needs at least one cell"
  return pairs

private def unquote (raw kind : String) : Parse String := do
  let name := ((raw.drop 1).dropEnd 1).toString.replace "\"\"" "\""
  unless !name.isEmpty && "\"" ++ name.replace "\"" "\"\"" ++ "\"" == raw do
    throw s!"expected a nonempty quoted {kind}"
  return name

private def quotedLabel : Parse String := do unquote (← literal []) "label"

mutual
private partial def formula : Parse Formula := do
  let mut x ← conjunction
  while ← eat "or" do x := .or x (← conjunction)
  return x

private partial def conjunction : Parse Formula := do
  let mut x ← factor
  while ← eat "and" do x := .and x (← factor)
  return x

private partial def parenthesized : Parse Formula := do
  need "("
  let x ← formula
  need ")"
  return x

private partial def factor : Parse Formula := do
  if ← eat "not" then return .neg (← factor)
  if ← peek "(" then
    -- A grouped quantity can start a comparison. Look past its matching
    -- parenthesis before choosing the grammar, without swallowing errors.
    let mut depth := 0
    let mut rest := (← get).rest
    repeat
      let t :: ts := rest | throw "unclosed parenthesis"
      rest := ts
      if t == "(" then depth := depth + 1
      if t == ")" then depth := depth - 1
      if depth == 0 then break
    unless ["*","+","-","<","=",">"].contains (rest.headD "") do return ← parenthesized
  if ← eat "across" then
    let all ← eat "every"
    unless all do need "some"
    let sources ← if ← eat "record" then pure none else some <$> calls "across"
    let reports ← if ← eat "matching" then alignment else pure []
    return .across all sources (← parenthesized) reports
  if ← eat "applies" then return .applies (← quotedLabel) (← call (← word))
  if (← peek "every") || (← peek "some") then
    let all ← eat "every"
    unless all do need "some"
    let (r,d) ← role
    return .quantify all r d (← binding [(r,d)] parenthesized)
  if (← get).rest[1]? == some "(" then return .call (← call (← nameIn reserved))
  let lhs ← quantity
  let op ← comparison
  let rhs ← quantity
  match op, lhs, rhs with
  | .eq, .scalar (.role x), .scalar (.role y) => return .equal (← term x) (← term y)
  | _, _, _ => return .compare op lhs rhs

private partial def quantity : Parse Quantity := do
  let mut q ← summand
  repeat
    if ← eat "+" then q := .add q (← summand)
    else if ← eat "-" then q := .sub q (← summand)
    else break
  return q

private partial def summand : Parse Quantity := do
  let mut q ← unitTerm
  while ← eat "*" do q := .mul q (← unitTerm)
  return q

private partial def unitTerm : Parse Quantity := do
  if ← eat "(" then
    let q ← quantity
    need ")"
    return q
  if ← eat "count" then
    let (r,d) ← role
    return .count r d (← binding [(r,d)] parenthesized)
  if ← eat "sum" then
    let roles ← commaList role
    let (x,unit) :: indices := roles.reverse | throw "sum needs an amount"
    return .sumOver indices.reverse x unit (← binding roles parenthesized)
  if ← eat "size" then return .size (← word)
  let x ← nameIn reserved
  if let some n := x.toNat? then
    unless x == toString n do throw s!"noncanonical amount {x}"
    if ← eat ":" then return .measured n (← word)
    return .scalar (.value x)
  return .scalar (.role x)
end

private def clause : Parse Clause := do
  let label ← if ((← get).rest.headD "").startsWith "\"" then quotedLabel
    else do
      let mut words := #[]
      while !(← peek "if") && !(← peek "for") do
        words := words.push (← literal ["if","for"])
      pure (String.intercalate " " words.toList)
  if label.isEmpty then throw "missing clause label"
  let ws ← if ← eat "for" then commaList role else pure []
  need "if"
  return ⟨label,ws,← formula⟩

/-- Only the unit grammar reserves slash. Preserve a slash in an
    identifier or citation elsewhere, as well as transcription spacing. -/
private def units : Parse UnitExpr := do
  let mut top := #[]
  let mut bottom := #[]
  let mut op := ""
  let mut needName := true
  while !(← get).rest.isEmpty do
    let token ← literal []
    let (parts,_) ← liftM (scan token true)
    if parts.isEmpty then throw "expected a unit name"
    for (_,t) in parts do
      if t == "*" || t == "/" then
        if needName then throw "expected a unit name"
        op := t
      else
        unless needName do throw "expected * or / between units"
        if t.toNat?.isSome then
          unless t == "1" && op.isEmpty do throw "only a leading 1 may be a numeric unit"
        else
          if symbols.contains t then throw "expected a unit name"
          let name ← if t.contains '"' then unquote t "unit name" else pure t
          if op == "/" then bottom := bottom.push name
          else top := top.push name
      needName := !needName
  if needName then throw "expected a unit name"
  return ⟨top.toList,bottom.toList⟩

private def line (b : Book) : Parse Book := do
  for key in ["kind","role","unit","point","category"] do
    if ← eat key then
      let name ← word
      need "="
      if key == "category" then return {b with categories := b.categories ++ [(name,← word)]}
      let spec ← match key with
        | "kind" => pure (SortSpec.kind (← word))
        | "role" => pure (.role (← word))
        | "point" => pure (.point (← word))
        | _ => pure (.unit (← units))
      return {b with sorts := b.sorts ++ [(name,spec)]}
  if (← peek "type") || (← peek "extend") then
    let extending ← eat "extend"
    unless extending do need "type"
    let name ← word
    need "="
    let values ← commaList word
    if extending then return ← b.extendDomain name values
    return {b with domains := b.domains ++ [(name,values)]}
  if ← eat "input" then
    let name ← word
    let fields ← args do
      let x ← word
      if ← eat ":" then return (x,← word)
      return ("",x)
    let mode ← if ← eat "closed" then pure InputMode.closed else do
      let isOpen ← eat "open"
      pure (if isOpen then InputMode.openRows else InputMode.required)
    let i := Input.declare name fields mode
    return {b with inputs := b.inputs ++ [i]}
  if ← eat "assume" then
    return {b with assumptions := b.assumptions ++ [← formula]}
  if ← eat "define" then
    let name ← word
    let roles ← args role
    let gate ← if ← eat "when" then do pure (some (← call (← word))) else pure none
    return {b with relations := ⟨name,roles,[],gate⟩ :: b.relations}
  if ← eat "under" then
    let r :: rs := b.relations | throw "expected a definition before the clause"
    let c ← clause
    return {b with relations := {r with clauses := r.clauses ++ [c]} :: rs}
  let yes ← eat "yes"
  let vary ← if yes then pure false else eat "vary"
  let valid ← if yes || vary then pure true else eat "no"
  if valid then
    let a := Atom.mk (← word) (← args word)
    let v ← if vary then do
        need "="
        let neg ← eat "not"
        let p := Expr.var (Parameter.finding (← nameIn (if neg then [] else ["not"])))
        pure (if neg then .neg p else p)
      else pure (.lit yes)
    return {b with evidence := (a,v) :: b.evidence}
  throw s!"unexpected keyword {← literal []}"

private def parse (p : Parse α) (xs : List String) (src dst : Lexicon)
    (queryRoles : Option (List String) := none) :
    Except String (α × List String) := do
  let (x,st) ← p.run ⟨xs,src,dst,[],queryRoles⟩
  unless st.rest.isEmpty do throw ("trailing text " ++ String.intercalate " " st.rest)
  return (x,st.out.reverse)

def measure (s : String) : Except String Quantity := do
  return (← parse quantity (← tokens s) {} {} (some [])).1

def atom (s : String) : Except String Atom := do
  let p := do return Atom.mk (← word) (← args word)
  return (← parse p (← tokens s) {} {}).1

/-- Read a predicate and its named fields without introducing a rule or
    an input policy. Vocabulary keys use the same syntax as a heading. -/
def namedSignature (s : String) : Except String (String × Binding) := do
  let p := do return (← word, ← args role)
  return (← parse p (← tokens s) {} {}).1

private def parseLines (s : String) (src dst : Lexicon) : Except String (Book × String) := do
  let mut b : Book := {}
  let mut lines := #[]
  for (raw,i) in (s.splitOn "\n").zipIdx do
    let (parts,tail) ← (scan raw).mapError fun msg => s!"line {i+1} — {msg}"
    let xs := parts.map Prod.snd
    if xs.isEmpty then
      lines := lines.push raw
      continue
    match parse (line b) xs src dst with
    | .error e => throw s!"line {i+1} — {e}"
    | .ok (next,ys) =>
      b := next
      let line := String.join (parts.zipWith (fun p y => p.1 ++ y) ys)
      lines := lines.push (line ++ tail)
  return ({b with relations := b.relations.reverse}, String.intercalate "\n" lines.toList)

def read (s : String) (src : Lexicon := {}) : Except String Book :=
  (parseLines s src src).map Prod.fst

private def finding : Expr Parameter → Except String (Bool × Option String)
  | .lit b => return (b,none)
  | .var (.finding n) => return (true,some n)
  | .neg (.var (.finding n)) => return (false,some n)
  | _ => throw "this evidence expression has no written form"

def facts (b : Book) :=
  b.evidence.mapM fun (a,e) => do pure (a,← finding e)

/-- Compare the actual source objects, including roles, quantifier scope,
    provision labels, evidence polarity and shared finding names. -/
def checkRecovery (b recovered : Book) : Except String Unit := do
  unless b.domains == recovered.domains do throw "domains changed on publication"
  unless b.sorts == recovered.sorts && b.categories == recovered.categories do
    throw "type annotations changed on publication"
  unless b.inputs == recovered.inputs do throw "input declarations changed on publication"
  unless b.assumptions == recovered.assumptions do throw "assumptions changed on publication"
  unless b.relations == recovered.relations do throw "rules changed on publication"
  unless (← facts b) == (← facts recovered) do throw "evidence changed on publication"

/-- A transcription must preserve clause labels as well as formulas.
    Plain reading uses parseLines directly, without a second parse. -/
def transcribe (s : String) (src dst : Lexicon) : Except String (Book × String) := do
  let (b,text) ← parseLines s src dst
  checkRecovery b (← read text dst)
  return (b,text)

end Law.Text
