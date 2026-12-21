import Law.Prose.Vocabulary
import Lean.Data.Json

/-! The prose printer keeps the identity of each occurrence. A template
    can split one predicate around its arguments or permute those arguments.
    Node paths follow the rule tree, independently of the language. -/
namespace Law.Prose

structure MentionInfo where
  slots : List Nat
  meaning : String
  deriving Lean.ToJson

/-- The reader recovers the book from the words alone. These annotations
    explain a change at the occurrence that licensed it. -/
structure WordingChange where
  rules : List String
  keys : List String
  expanded : String
  deriving Lean.ToJson

structure Piece where
  text : String
  node : String := ""
  kind : String := ""
  code : String := ""
  target : String := ""
  pattern : String := ""
  slot : Nat := 0
  mention : Option MentionInfo := none
  typing : String := ""
  grammar : String := ""
  change : Option WordingChange := none
  antecedent : String := ""
  deriving Lean.ToJson

abbrev Phrase := List Piece

structure Block where
  origin : String
  kind : String
  parts : Phrase
  deriving Lean.ToJson

def Block.text (b : Block) :=
  let marker := match b.kind with
    | "heading" => "## "
    | "scope" => "> "
    | "assume" => "! "
    | _ => ""
  marker ++ String.join (b.parts.map Piece.text)

def comparisons : List (String × Comparison) :=
  [("lt",.lt),("le",.le),("eq",.eq),("ge",.ge),("gt",.gt)]

private def plain (text : String) : Phrase := [{text}]

private def wrap (yes : Bool) (s : Phrase) :=
  if yes then plain "(" ++ s ++ plain ")" else s

private def token (node kind code text : String) (target := "") (pattern := "") (slot := 0)
    (mention : Option MentionInfo := none) (typing grammar := "") : Phrase :=
  if text.isEmpty then [] else [{text,node,kind,code,target,pattern,slot,mention,typing,grammar}]

/-- A local name points at its binder, even when an adjacent clause or
    count happens to use the same spelling. -/
private structure Context where
  v : Vocabulary
  book : Book
  binders : List (String × String) := []

namespace Context

private def bind (c : Context) (x path : String) : Context :=
  {c with binders := (x,path) :: c.binders}

private def sortOf (c : Context) : Term → String
  | .role x => ((c.v.roles.find? (·.1.1 == x)).map (·.1.2)).getD ""
  | .value _ => ""

private def annotation (c : Context) (sort : String) : String :=
  match c.book.annotation sort with
  | some spec => Text.sortText sort spec
  | none => ""

private def term (c : Context) (path : String) (t : Term) (sort := "") (slot := 0) :
    Except String Phrase := do
  let text ← c.v.term t
  match t with
  | .role x =>
    let some binder := c.binders.lookup x | throw s!"unbound role {x}"
    return token path "role" (x ++ ":" ++ c.sortOf t) text binder "" slot none
      (c.annotation (c.sortOf t)) (c.v.agreement.noun t)
  | .value a =>
    let target := if sort.isEmpty then "" else "type." ++ sort
    return token path "value" ("@" ++ a) text target "" slot none
      (c.annotation sort) (c.v.agreement.noun t)

private def binder (c : Context) (path x d : String) : Except String Phrase := do
  return token path "role" (x ++ ":" ++ d) (← c.v.role (x,d)) path
    (typing := c.annotation d) (grammar := c.v.agreement.noun (.role x))

private def declaration (c : Context) (name : String) : Option (String × String × List String) := do
  if let some i := c.book.inputs.find? (·.name == name) then
    return ("input","input." ++ name,i.sorts)
  let (r,i) ← c.book.relations.zipIdx.find? (·.1.name == name)
  return ("rule",s!"r{i}.head",r.roles.map Prod.snd)

private def call (c : Context) (path : String) (a : Call) (neg := false)
    (prior : Option (Term × String) := none) : Except String Phrase := do
  let key := (if neg then "!" else "") ++ a.name
  let some pattern := c.v.predicates.lookup key | throw s!"missing predicate {key}"
  let some (kind,target,sorts) := c.declaration a.name | throw s!"unknown relation {a.name}"
  let args ← a.args.zipIdx.mapM fun (t,i) =>
    c.term s!"{path}.{i+1}" t (sorts[i]?.getD "") (i+1)
  let code := (if neg then "not " else "") ++ Text.callText a
  let full ← c.v.agreement.render pattern args.length (some a.args)
  let direct := neg && (c.v.predicates.lookup a.name).isSome
  let finish := fun (xs : Phrase) (extra : List String) (keys : List String) => do
    let rules := (if direct then ["negatives"] else []) ++ extra
    if rules.isEmpty then return xs
    let expanded ← if direct then do pure (c.v.word "neg" ++ " (" ++ (← c.v.say a) ++ ")")
                   else c.v.say a neg
    let info : WordingChange := ⟨rules,(if direct then [a.name,key] else [key]) ++ keys,expanded⟩
    return xs.map fun p => if p.node == path then {p with change := some info} else p
  let outer := fun (w : Agreement.Wording) (terms : List Phrase) => do
    let mut parts := []
    for (s,note) in w.pieces do
      let mark := fun text => token path kind code text target full.text
        (typing := c.book.category a.name) (grammar := note)
      parts := parts ++ (← Vocabulary.fragment mark s terms)
    pure parts
  unless ((pattern.splitOn "$").length - 1) == args.length do throw s!"wrong arity for {key}"
  let coordinate := fun (hidden parts : Phrase) (rules keys : List String) => do
    if let some (t,source) := prior then
      if let some (u,n) := c.v.subject a then
        if t == u && !neg && c.v.style.coordination then
          let subject :: rest := parts | throw "missing subject"
          unless subject.slot == n do throw s!"unexpected subject of {key}"
          let omitted := {subject with text := "",kind := "implicit",antecedent := source}
          let rest := rest.modifyHead fun p => {p with text := p.text.trimAsciiStart.toString}
          return ← finish (hidden ++ omitted :: rest) (rules ++ ["coordination"]) (keys ++ ["subject " ++ key])
    finish (hidden ++ parts) rules keys
  if let some (bound,short) := c.v.abbreviations.lookup key then
    let fromHead := bound.all fun t => match t with
      | .role x => ((c.binders.lookup x).getD "").contains ".head."
      | _ => false
    if c.v.style.headings && fromHead && a.args.take bound.length == bound then
      let omitted := (args.take bound.length).flatten.map fun p =>
        {p with text := "",kind := "implicit"}
      let rest := a.args.drop bound.length
      let brief ← c.v.agreement.render short rest.length (some rest)
      let entry := String.intercalate " " ("short" :: key :: bound.filterMap fun
        | .role x => some x | _ => none)
      return ← coordinate omitted (← outer brief (args.drop bound.length)) ["headings"] [entry]
  let some m := c.v.mentions.lookup key | return ← coordinate [] (← outer full args) [] []
  -- A mention has its own occurrence. Its terms keep their original binders
  -- and slot numbers, even when the wording moves them into another order.
  let mut innerTerms := #[]
  let mut innerArgs := #[]
  for (n,t) in m.slots.zip m.sorts do
    unless sorts[n-1]? == some t do throw s!"{m.name} expects {t} at slot {n} of {key}"
    let some term := a.args[n-1]? | throw s!"missing slot {n} of {key}"
    let some wording := args[n-1]? | throw s!"missing slot {n} of {key}"
    innerTerms := innerTerms.push term
    innerArgs := innerArgs.push wording
  let mut link := ""
  if let some (_,dest,types) := c.declaration m.name then
    unless types == m.sorts do throw s!"claim signature disagrees with {m.name}"
    link := dest
  let inner : Call := ⟨m.name,innerTerms.toList⟩
  let info := MentionInfo.mk m.slots (← c.v.say inner)
  let quoted := fun s => token (path ++ ".claim") "claim" (Text.callText inner) s link m.pattern 0 (some info)
  let part := fun s => do outer (← c.v.agreement.render s args.length (some a.args)) args
  finish ((← part m.left) ++ (← Vocabulary.fillWith quoted m.pattern innerArgs.toList) ++ (← part m.right)) [] []

private def equality (c : Context) (path : String) (x y : Term) (neg : Bool) :
    Except String Phrase := do
  let key := if neg then "different" else "same"
  let code := (if neg then "not " else "") ++ Text.formulaText (.equal x y)
  let args := [← c.term (path ++ ".1") x (c.sortOf y) 1, ← c.term (path ++ ".2") y (c.sortOf x) 2]
  Vocabulary.fillWith (fun s => token path key code s) (c.v.word key) args

private def box (c : Context) (path kind code : String) (body : Phrase) : Except String Phrase := do
  let [l,r] := (c.v.word kind).splitOn "$" | throw s!"missing slot for {kind}"
  return token path kind code l ++ body ++ token path kind code r

mutual
private def condition (c : Context) (path : String) (level : Nat) (q : Formula)
    (lines := false) : Except String Phrase := do
  let op := fun key => token path key (Text.formulaText q) (c.v.word key)
  let left := path ++ ".l"
  let right := path ++ ".r"
  match q with
  | .call a => c.call path a
  | .applies label a =>
    let some (r,i) := c.book.relations.zipIdx.find? (·.1.name == a.name)
      | throw s!"unknown relation {a.name}"
    let some (_,j) := r.clauses.zipIdx.find? (·.1.label == label)
      | throw s!"no clause {label} for {a.name}"
    let link := token left "application" label ("“" ++ label ++ "”") s!"r{i}.c{j}.label"
    return op "clause" ++ plain " " ++ link ++ plain " " ++ op "supports" ++
      plain " (" ++ (← c.call right a) ++ plain ")"
  | .across all sources body reports =>
    let questions := fun (id kind : String) (xs : List (Call × Call)) => do
      let keys ← xs.zipIdx.mapM fun ((a,b),i) => do
        let key := s!"{id}.{i}"
        let marker := token key kind (Text.callText a) (c.v.word "whether")
        let here := marker ++ plain " " ++ (← c.call (key ++ ".test") a)
        if a == b then return here
        let join := token key "counterpart" (Text.alignmentText [(a,b)]) (c.v.word "counterpart")
        return here ++ plain " " ++ join ++ plain " " ++ (← c.call (key ++ ".other") b)
      return plain " (" ++ (keys.intersperse (plain ", ")).flatten ++ plain ")"
    let range ← match sources with
      | some inputs => do pure (op (if all then "allCases" else "someCases") ++ (← questions left "whether" (inputs.map fun a => (a,a))))
      | none => pure (op (if all then "allRecords" else "someRecords"))
    let view ← if reports.isEmpty then pure [] else do
      let id := path ++ ".view"
      let marker := token id "matching" ("matching " ++ Text.alignmentText reports) (c.v.word "matching")
      pure (plain " " ++ marker ++ (← questions id "report" reports))
    return range ++ view ++ plain " " ++ op "holds" ++
      plain " (" ++ (← condition c right 0 body) ++ plain ")"
  | .equal a b => c.equality path a b false
  | .neg (.equal a b) => c.equality path a b true
  | .neg (.quantify false x d body) | .quantify _ x d body =>
    let key := match q with
      | .quantify all .. => if all then "every" else "some"
      | _ => "none"
    let inner := c.bind x left
    let scope := if key == "every" && c.v.word "holds" != "" then "holds" else "where"
    return op key ++ plain " " ++ (← c.binder left x d) ++ plain " " ++ token path "where" (Text.formulaText q) (c.v.word scope) ++
      plain " (" ++ (← condition inner right 0 body) ++ plain ")"
  | .neg body =>
    if let .call a := body then
      if (c.v.predicates.lookup ("!" ++ a.name)).isSome then
        if c.v.style.negatives || (c.v.predicates.lookup a.name).isNone then return ← c.call path a true
        -- Keep the predicate and its slots aligned with the direct negative.
        return token (path ++ ".not") "neg" (Text.formulaText q) (c.v.word "neg") ++
          plain " (" ++ (← c.call path a) ++ plain ")"
    return op "neg" ++ plain " (" ++ (← condition c left 0 body) ++ plain ")"
  | .and x y | .or x y =>
    let chain := q matches .and ..
    let prior := (c.v.lastSubject x chain).map fun (t,n) =>
      (t, (if x matches .and .. then left ++ ".r" else left) ++ "." ++ toString n)
    let rhs ← match y with
      | .call a => c.call right a false prior
      | _ => condition c right 3 y
    let joined := rhs.any (!·.antecedent.isEmpty)
    let gap := if chain && lines && !joined then "\n  " else " "
    let lhs ← condition c left (if chain then 2 else 3) x (chain && lines)
    return wrap (level > (if chain then 2 else 1))
      (lhs ++ plain gap ++ op (if chain then "and" else "or") ++ plain " " ++ rhs)
  | .compare cmp l r =>
    let some (key,_) := comparisons.find? (·.2 == cmp) | throw "unknown comparison"
    return (← quantity c left 0 l) ++ plain " " ++ op key ++ plain " " ++ (← quantity c right 0 r)

private def quantity (c : Context) (path : String) (level : Nat) (q : Quantity) :
    Except String Phrase := do
  let env := c.binders.map fun (x,_) => (x,c.sortOf (.role x))
  let unit := (← c.book.inferQuantity env q).render
  let symbol := fun key s => token path key (Text.quantityText q) s (typing := unit)
  let op := fun key => symbol key (c.v.word key)
  let left := path ++ ".l"
  let right := path ++ ".r"
  match q with
  | .measured n d =>
    let some s := c.v.sorts.lookup d | throw s!"missing type name {d}"
    return symbol "number" (toString n) ++ plain " " ++
      token left "type" d ("‹" ++ s ++ "›") ("type." ++ d) (typing := c.annotation d)
  | .scalar (.value n) => return token path "number" n n
  | .scalar t => c.term path t
  | .size d =>
    let some s := c.v.sorts.lookup d | throw s!"missing type name {d}"
    return op "size" ++ plain " " ++ token left "type" d ("‹" ++ s ++ "›") ("type." ++ d) (typing := c.annotation d)
  | .mul p r =>
    return wrap (level > 1) ((← quantity c left 1 p) ++ symbol "mul" " × " ++
      (← quantity c right 2 r))
  | .sub p r =>
    return wrap (level > 0) ((← quantity c left 0 p) ++ symbol "sub" " − " ++
      (← quantity c right 1 r))
  | .add p r =>
    return wrap (level > 0) ((← quantity c left 0 p) ++ symbol "add" " + " ++
      (← quantity c right 1 r))
  | .count x d body =>
    return op "count" ++ plain " " ++ (← c.binder left x d) ++ plain " " ++ op "where" ++
      plain " (" ++ (← condition (c.bind x left) right 0 body) ++ plain ")"
  | .sumOver indices a unit body =>
    let amount := path ++ ".amount"
    let mut inner := c
    let mut phrase := op "sum" ++ plain " " ++ (← c.binder amount a unit)
    for ((x,t),i) in indices.zipIdx do
      let id := if i == 0 then left else s!"{left}.{i}"
      inner := inner.bind x id
      phrase := phrase ++ plain " " ++ op "over" ++ plain " " ++ (← c.binder id x t)
    return phrase ++ plain " " ++ op "where" ++ plain " (" ++
      (← condition (inner.bind a amount) right 0 body) ++ plain ")"
end

private def clause (c : Context) (id : String) (cl : Clause) : Except String Block := do
  let mut inner := c
  let mut xs := token (id ++ ".label") "label" cl.label ("[" ++ cl.label ++ "]")
  if !cl.witnesses.isEmpty then
    xs := xs ++ plain " " ++ token (id ++ ".w") "witness"
      ("for " ++ Text.rolesText cl.witnesses) (c.v.word "witness")
    for ((x,d),i) in cl.witnesses.zipIdx do
      let binder := s!"{id}.w.{i}"
      inner := inner.bind x binder
      xs := xs ++ plain " " ++ (← c.binder binder x d) ++ plain ","
  let body ← inner.condition (id ++ ".body") 2 cl.body true
  return ⟨id,"clause",xs ++ plain " " ++ body ++ plain "."⟩

private def paragraph (c : Context) (id : String) (r : Relation) : Except String (List Block) := do
  let a := Call.mk r.name (r.roles.map fun (x,_) => .role x)
  let mut inner := c
  for ((x,_),i) in r.roles.zipIdx do inner := inner.bind x s!"{id}.head.{i+1}"
  let signature := r.name ++ "(" ++ Text.rolesText r.roles ++ ")"
  let header ← c.box id "heading" ("define " ++ signature) (← inner.call (id ++ ".head") a)
  let mut blocks := #[Block.mk id "heading" header]
  inner := {inner with v := c.v.underHeading r.roles}
  if let some gate := r.coverage then
    let parts ← c.box (id ++ ".scope") "scope" ("when " ++ Text.callText gate)
      (← inner.call (id ++ ".scope.test") gate)
    blocks := blocks.push ⟨id,"scope",parts⟩
  for (cl,i) in r.clauses.zipIdx do blocks := blocks.push (← inner.clause s!"{id}.c{i}" cl)
  return blocks.toList

end Context

def Vocabulary.blocks (v : Vocabulary) (book : Book) : Except String (List Block) := do
  v.checkFields book
  let c : Context := {v,book}
  let assumptions ← book.assumptions.zipIdx.mapM fun (q,i) => do
    let id := s!"a{i}"
    let parts ← c.box id "assume" ("assume " ++ Text.formulaText q)
      (← c.condition (id ++ ".body") 0 q)
    return Block.mk id "assume" parts
  let rules ← book.relations.zipIdx.mapM fun (r,i) => c.paragraph s!"r{i}" r
  return assumptions ++ rules.flatten

end Law.Prose
