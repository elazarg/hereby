import Law.Publish
import Law.Prose.Agreement
import Lean.Data.Json

/-! Vocabulary for controlled sentences. A template names one predicate
    and each argument position occurs exactly once. The binding of a role
    includes its sort. Neither the clauses nor their order live here. -/
namespace Law.Prose

/-- A style selects printer rules. Reading always considers all licensed
    forms, so changing the selection cannot disambiguate a sentence. -/
structure Style where
  negatives : Bool := true
  headings : Bool := true
  coordination : Bool := false
  deriving DecidableEq, Lean.ToJson

namespace Style

def rules := ["negatives","headings","coordination"]

def select (s : String) : Except String Style := do
  match s with
  | "explicit" => return ⟨false,false,false⟩
  | "direct" => return ⟨true,false,false⟩
  | "compact" => return ⟨true,true,true⟩
  | _ =>
    let keys := s.splitOn ","
    unless keys.Nodup && keys.all rules.contains do throw s!"invalid wording rules {s}"
    return ⟨keys.contains "negatives",keys.contains "headings",keys.contains "coordination"⟩

end Style

/-- The words of a claim may occur inside a predicate without testing
    that claim. Slots point into the surrounding predicate's arguments. -/
structure Mention where
  name : String
  sorts : List String
  pattern : String
  slots : List Nat
  left : String
  right : String

structure EntrySource where
  file : String
  line : Nat
  key : String
  deriving Lean.ToJson

/-- Hidden fields are in declaration order, with zero-based positions.
    Printing selects the complement. Reading inserts the same roles back
    into those positions after undoing the surface word order. -/
structure ShortForm where
  hidden : List (Nat × String)
  pattern : String
  entry : String

def ShortForm.visible (f : ShortForm) (xs : List α) : List α :=
  xs.zipIdx.filterMap fun (x,i) => if (f.hidden.lookup i).isSome then none else some x

def ShortForm.restore (f : ShortForm) (args : List Term) : List Term :=
  f.hidden.foldl (fun ts (i,x) => ts.insertIdx i (.role x)) args

structure Vocabulary where
  grammar : Words
  roles : List ((String × String) × String)
  values : Words
  sorts : Words
  predicates : Words
  mentions : List (String × Mention) := []
  shortForms : List (String × ShortForm) := []
  headingRoles : List String := []
  agreement : Agreement := {}
  subjects : List (String × Nat) := []
  style : Style := {}
  sources : List (String × EntrySource) := []
  fields : List (String × Binding) := []

def column (lang table : String) : Except String Words := do
  let lines := (table.splitOn "\n").map (·.trimAscii.toString)
    |>.filter fun s => !s.isEmpty && !s.startsWith "#"
  let rows := lines.map fun s => (s.splitOn "|").map (·.trimAscii.toString)
  let ("language" :: langs) :: rows := rows | throw "expected a language header"
  unless langs.Nodup && langs.contains lang do throw s!"missing or duplicated language {lang}"
  let mut entries := #[]
  for row in rows do
    let key :: forms := row | throw "missing key"
    unless forms.length == langs.length do throw s!"wrong number of forms for {key}"
    let some form := forms[langs.idxOf lang]? | throw s!"missing {lang} form for {key}"
    if form.isEmpty || form.contains '‹' || form.contains '›' then throw s!"invalid form for {key}"
    entries := entries.push (key,form)
  unless (entries.toList.map Prod.fst).Nodup do throw "duplicate vocabulary key"
  return entries.toList

/-- Preserve the original line and key even if a library binding qualifies
    the predicate or substitutes a local sort name. -/
def locatedColumn (lang file table : String)
    (rename : String × String → String × String := id) :
    Except String (List ((String × String) × EntrySource)) := do
  let rows ← column lang table
  let lines := (table.splitOn "\n").zipIdx.filterMap fun (line,n) =>
    let s := line.trimAscii
    if s.isEmpty || s.startsWith "#" then none else some (n+1)
  return (rows.zip lines.tail).map fun (entry,line) =>
    (rename entry,⟨file,line,entry.1⟩)

private def positions (pattern : String) : Except String (List Nat) := do
  let slots ← ((pattern.splitOn "$").drop 1).mapM fun s => do
    let some n := (s.takeWhile Char.isDigit).toString.toNat? | throw s!"bad argument in {pattern}"
    return n
  unless slots.mergeSort == (List.range slots.length).map (·+1) do
    throw s!"each argument must occur once in {pattern}"
  return slots

/-- A vocabulary may specify the interface it describes. This order is
    part of the contract. The reader of a paragraph must know it even
    before it has recovered the declarations from the text. -/
def fieldKey (key : String) : Except String (String × Option Binding) := do
  unless key.contains '(' || key.contains ')' do return (key,none)
  if key.contains '#' then throw s!"invalid vocabulary signature {key}"
  let (name,fields) ← (Text.namedSignature key).mapError fun e => s!"{key} — {e}"
  unless (fields.map Prod.fst).Nodup do throw s!"duplicate field in {key}"
  return (name,some fields)

-- Compile once. The existing checks on permutations, mentions and
-- agreement then apply to all language columns, including direct negatives.
private def namedSlots (name : String) (fields : Binding) (form : String) : Except String String := do
  let names := fields.map Prod.fst
  let pattern ← Agreement.bindFields form names
  let first :: tail := pattern.splitOn "$(" | throw "missing wording"
  let mut out := first
  for part in tail do
    let field := (part.takeWhile (· != ')')).toString
    if field.length == part.length || !names.contains field then
      throw s!"unknown or unclosed field {field} in wording for {name}"
    let rest := (part.drop (field.length+1)).toString
    if rest.toList.head?.any Char.isDigit then throw s!"digit immediately after {field} in {name}"
    out := out ++ "$" ++ toString (names.idxOf field+1) ++ rest
  unless (← positions out).length == fields.length do
    throw s!"expected {fields.length} fields in wording for {name}"
  return out

/-- A positional short form inherits a prefix. In a named form each
    omitted field must have a heading role of the very same name and sort.
    Neither form can recover a value by looking at a sample record. -/
private def shorten (name : String) (bound : List String) (s : String)
    (fields : List (String × Binding)) (roles : List ((String × String) × String)) :
    Except String ShortForm := do
  let entry := String.intercalate " " ("short" :: name :: bound)
  if !bound.isEmpty then
    for x in bound do
      unless roles.any (·.1.1 == x) do throw s!"unknown heading role {x}"
    return ⟨bound.zipIdx.map (fun (x,i) => (i,x)),s,entry⟩
  let some signature := fields.lookup (name.dropPrefix "!").toString
    | throw s!"{entry} requires a named signature"
  unless ((s.splitOn "$").drop 1).all (·.startsWith "(") do
    throw s!"{entry} requires named fields"
  let shown := fun (x : String) => s.contains ("$(" ++ x ++ ")")
  let visible := signature.filter fun (x,_) => shown x
  if visible.isEmpty || visible.length == signature.length then
    throw s!"{entry} must name some but not all fields"
  let hidden ← signature.zipIdx.filterMapM fun (field,i) => do
    if shown field.1 then return none
    unless (roles.lookup field).isSome do throw s!"missing heading role {field.1}:{field.2} for {entry}"
    return some (i,field.1)
  return ⟨hidden,← namedSlots entry visible s,entry⟩

namespace Vocabulary

/-- A fragment can use a subset of the slots. The full pattern must still
    use every argument exactly once. -/
def fragment [Append α] (literal : String → α) (pattern : String) (args : List α) :
    Except String α := do
  let first :: parts := pattern.splitOn "$" | throw "empty pattern"
  let mut out := literal first
  for part in parts do
    let some (n+1) := (part.takeWhile Char.isDigit).toString.toNat? | throw "bad slot"
    let some arg := args[n]? | throw "missing argument"
    out := out ++ arg ++ literal (part.dropWhile Char.isDigit).toString
  return out

/-- Insertion order belongs to the vocabulary. Callers attach identities
    to arguments before they move into their printed positions. -/
def fillWith [Append α] (literal : String → α) (pattern : String) (args : List α) :
    Except String α := do
  unless (← positions pattern).length == args.length do throw s!"wrong arity for {pattern}"
  fragment literal pattern args

end Vocabulary

private def hasLiteral (s : String) : Bool :=
  let parts := s.splitOn "$"
  !(parts.headD "").trimAscii.isEmpty ||
    (parts.drop 1).any fun p => !(p.dropWhile Char.isDigit).trimAscii.isEmpty

private def expandMention (claims : List (String × List String × String)) (s : String) :
    Except String (String × Option Mention) := do
  if !s.contains '{' && !s.contains '}' then return (s,none)
  let [l,rest] := s.splitOn "{" | throw s!"expected one claim in {s}"
  let [body,r] := rest.splitOn "}" | throw s!"unclosed claim in {s}"
  let name :: args := body.splitOn " " | throw "empty claim"
  let some (sorts,pattern) := claims.lookup name | throw s!"unknown claim {name}"
  let slots ← args.mapM fun arg => do
    let some n := (arg.drop 1).toString.toNat? | throw s!"bad claim argument {arg}"
    unless n > 0 && arg == "$" ++ toString n do throw s!"bad claim argument {arg}"
    pure n
  let inner ← Vocabulary.fillWith id pattern args
  unless (hasLiteral l || hasLiteral r) && !l.contains '}' do throw s!"expected words around a claim in {s}"
  return (l ++ inner ++ r,some ⟨name,sorts,pattern,slots,l,r⟩)

def vocabularyEntries (lang grammar : String) (terms : Words) : Except String Vocabulary := do
  let forms ← column lang grammar
  for key in ["heading","scope","and","or","neg","some","every","witness","same","different",
      "over","none","size","count","sum","where","lt","le","eq","ge","gt","assume"] do
    let some form := forms.lookup key | throw s!"missing grammar entry {key}"
    if ["heading","scope","assume"].contains key && (form.splitOn "$").length != 2 then
      throw s!"expected one slot for {key}"
  for key in ["same","different"] do
    let some form := forms.lookup key | throw s!"missing {key}"
    unless (← positions form).length == 2 do throw s!"{key} needs two arguments"
  unless (forms.map Prod.snd).Nodup do throw "ambiguous grammar"
  let mut agreement : Agreement := {}
  let mut roles := []
  let mut values := []
  let mut sorts := []
  let mut patterns := []
  let mut claims := []
  let mut brief := []
  let mut subjects := []
  let mut fields : List (String × Binding) := []
  unless (terms.map Prod.fst).Nodup do throw "duplicate vocabulary key across tables"
  for (raw,s) in terms do
    let (key,signature) ← fieldKey raw
    let s ← match signature with
      | none => pure s
      | some expected => do
        let name := (key.dropPrefix "!").toString
        if let some other := fields.lookup name then
          unless other == expected do throw s!"conflicting vocabulary signatures for {name}"
        else fields := (name,expected) :: fields
        namedSlots key expected s
    match key.splitOn " " with
    | ["noun",kind,name] =>
      let t ← match kind with
        | "role" => pure (Term.role name)
        | "value" => pure (.value name)
        | _ => throw s!"unknown noun target {kind}"
      agreement := {agreement with nouns := (t,s) :: agreement.nouns}
    | ["type",srt] => sorts := (srt,s) :: sorts
    | ["value",v] => values := (v,s) :: values
    | ["verb",name] | ["adjective",name] =>
      let kind := (key.takeWhile (· != ' ')).toString
      agreement := {agreement with forms := ((kind,name),← Agreement.paradigm s) :: agreement.forms}
    | ["role",name,sort] => roles := ((name,sort),s) :: roles
    | ["subject",name] =>
      if s == "-" then continue
      let some (n+1) := s.toNat? | throw s!"expected subject slot for {name}"
      subjects := (name,n+1) :: subjects
    | "short" :: name :: bound =>
      if !bound.Nodup then throw s!"invalid short form {key}"
      if (brief.lookup name).isSome then throw s!"repeated short form {name}"
      brief := (name,bound,s) :: brief
    | "claim" :: name :: argTypes =>
      unless (← positions s).length == argTypes.length do throw s!"wrong number of slots for claim {name}"
      unless hasLiteral s do throw s!"missing words for claim {name}"
      if s.contains '[' then throw "use fixed wording inside a mentioned claim"
      if s.contains '{' || s.contains '}' then throw "nested claim in vocabulary"
      if (claims.lookup name).isSome then throw s!"duplicate claim {name}"
      claims := (name,argTypes,s) :: claims
    | [pred] =>
      if pred == "!" || pred.isEmpty then throw "empty predicate name"
      if (patterns.lookup pred).isSome then throw s!"duplicate wording for {pred}"
      patterns := (pred,s) :: patterns
    | _ => throw s!"unrecognized entry {key}"
  for (t,_) in agreement.nouns do
    match t with
    | .role x => unless roles.any (·.1.1 == x) do throw s!"unknown noun role {x}"
    | .value x => unless (values.lookup x).isSome do throw s!"unknown noun value {x}"
  let mut predicates := []
  let mut mentions := []
  for (name,raw) in patterns do
    let (pattern,m) ← expandMention claims raw
    discard <| agreement.render pattern (← positions pattern).length
    if let some claim := m then mentions := (name,claim) :: mentions
    predicates := (name,pattern) :: predicates
  let shortForms ← brief.mapM fun (name,bound,raw) => do
    let form ← shorten name bound raw fields roles
    let s := form.pattern
    unless hasLiteral s do throw s!"invalid short form {form.entry}"
    discard <| agreement.render s (← positions s).length
    let some full := predicates.lookup name | throw s!"missing full wording for {name}"
    if (mentions.lookup name).isSome then throw s!"keep mentioned claim explicit in {name}"
    unless (← positions full).length == form.hidden.length + (← positions s).length do
      throw s!"wrong number of slots in short form {name}"
    return (name,form)
  for (name,types,_) in claims do
    let some meaning := predicates.lookup name | throw s!"missing wording for {name}"
    unless (← positions meaning).length == types.length do throw s!"wrong arity for {name}"
  for (name,n) in subjects do
    let some p := predicates.lookup name | throw s!"unknown subject predicate {name}"
    unless !name.startsWith "!" && p.startsWith ("$" ++ toString n ++ " ") &&
        (mentions.lookup name).isNone do
      throw s!"subject {name} needs a leading slot {n} in a full positive phrase without a mention"
    if let some form := shortForms.lookup name then
      let slot := n - (form.hidden.filter (·.1 < n-1)).length
      unless (form.hidden.lookup (n-1)).isNone && form.pattern.startsWith ("$" ++ toString slot ++ " ") do
        throw s!"short form {name} must lead with the same subject slot {n}"
  unless ((roles.map Prod.snd) ++ values.map Prod.snd).Nodup do throw "ambiguous name in vocabulary"
  unless (roles.map fun e => e.1.1).Nodup do throw "each role must have one sort in this vocabulary"
  unless (sorts.map Prod.snd).Nodup do throw "ambiguous type name"
  unless (predicates.map Prod.snd).Nodup do throw "ambiguous predicate in vocabulary"
  return {grammar := forms,roles,values,sorts,predicates,mentions,shortForms,agreement,subjects,fields}

def vocabularyFrom (lang grammar : String) (tables : List String) : Except String Vocabulary := do
  vocabularyEntries lang grammar (← tables.mapM (column lang)).flatten

def vocabulary (lang grammar terms : String) := vocabularyFrom lang grammar [terms]

def fromColumns (lang grammar : String) (rows : List ((String × String) × EntrySource)) :
    Except String Vocabulary := do
  let v ← vocabularyEntries lang grammar (rows.map Prod.fst)
  let sources ← rows.mapM fun (entry,source) => do return ((← fieldKey entry.1).1,source)
  return {v with sources}

namespace Vocabulary

/-- A printer and its inverse can agree on the same obsolete order.
    Compare with the actual declarations independently of recovery. -/
def checkFields (v : Vocabulary) (book : Book) : Except String Unit := do
  if v.fields.isEmpty then return
  for sig in book.signatures do
    if let some expected := v.fields.lookup sig.name then
      unless expected == sig.roles do
        let source := [sig.name, "!" ++ sig.name].findSome? fun name =>
          (v.sources.lookup name).filter fun row => row.key.contains '('
        let loc := (source.map fun row => s!"{row.file}:{row.line} — ").getD ""
        let actual := Text.inputText (.declare sig.name sig.roles .required)
        throw s!"{loc}wording expects {sig.name}({Text.rolesText expected}), book declares {actual}"

/-- Only a rule heading supplies omitted arguments. A nearby witness,
    a default value or a matching type is insufficient. -/
def underHeading (v : Vocabulary) (roles : Binding) :=
  {v with headingRoles := roles.map Prod.fst}

def abbreviations (v : Vocabulary) :=
  v.shortForms.filter fun (_,form) => form.hidden.all fun (_,x) => v.headingRoles.contains x

/-- Only an adjacent positive call may supply a subject. A name
    shared across two different scopes is never a licence for omission. -/
def subject (v : Vocabulary) (a : Call) : Option (Term × Nat) := do
  let n ← v.subjects.lookup a.name
  let t ← a.args[n-1]?
  guard (t matches .role _)
  return (t,n)

/-- A disjunction can coordinate two calls. A conjunction can also
    continue a chain. Never carry a subject between compound alternatives. -/
def lastSubject (v : Vocabulary) (q : Formula) (chain := true) : Option (Term × Nat) :=
  match q with
  | .call a => v.subject a
  | .and _ (.call a) => if chain then v.subject a else none
  | _ => none

def word (v : Vocabulary) (k : String) := (v.grammar.lookup k).getD ""

def enclose (v : Vocabulary) (key s : String) := (v.word key).replace "$" s

def enclosed? (v : Vocabulary) (key s : String) : Option String := do
  let [left,right] := (v.word key).splitOn "$" | none
  guard (s.startsWith left && s.endsWith right && s.length > left.length + right.length)
  return ((s.drop left.length).dropEnd right.length).toString

def role (v : Vocabulary) (key : String × String) : Except String String := do
  let some s := v.roles.lookup key | throw s!"missing role {key.1} in {key.2}"
  return "‹" ++ s ++ "›"

def term (v : Vocabulary) : Term → Except String String
  | .role x => do
    let some (key,_) := v.roles.find? (·.1.1 == x) | throw s!"unknown role {x}"
    v.role key
  | .value a => do
    let some name := v.values.lookup a | throw s!"missing term for {a}"
    return "‹" ++ name ++ "›"

def readRole (v : Vocabulary) (s : String) : Except String (String × String) := do
  let some (key,_) := v.roles.find? (fun (_,name) => s == "‹" ++ name ++ "›")
    | throw s!"expected a named role, found {s}"
  return key

private def readTerm (v : Vocabulary) (s : String) : Except String Term := do
  if let some (a,_) := v.values.find? (·.2 == s) then return .value a
  return .role (← v.readRole ("‹" ++ s ++ "›")).1

private def fill := fillWith (α := String) id

def say (v : Vocabulary) (a : Call) (negative := false) : Except String String := do
  let key := (if negative then "!" else "") ++ a.name
  let some pattern := v.predicates.lookup key | throw s!"missing predicate {key}"
  let w ← v.agreement.render pattern a.args.length (some a.args)
  fill w.text (← a.args.mapM v.term)

def equality (v : Vocabulary) (x y : Term) (neg : Bool) : Except String String := do
  fill (v.word (if neg then "different" else "same")) [← v.term x,← v.term y]

/-- Read by matching predicate templates, never by looking up a clause.
    Permutations are inverted here, including for same-sort arguments. -/
private def matchesOf (v : Vocabulary) (s : String) : Except String (List Formula) := do
  let parts := (s.splitOn "‹").drop 1
  let names := parts.map fun p => (p.takeWhile (· != '›')).toString
  let args ← names.mapM v.readTerm
  let full := [("", v.word "same"),("!", v.word "different")] ++ v.predicates
  let templates := full.map (fun (k,p) => (k,ShortForm.mk [] p k)) ++ v.abbreviations
  let mut candidates := []
  for (key,form) in templates do
    let pattern := form.pattern
    let order ← positions pattern
    if order.length != args.length then continue
    let ordered := ((order.zip args).mergeSort (fun x y => x.1 ≤ y.1)).map Prod.snd
    let .ok w := v.agreement.render pattern ordered.length (some ordered) | continue
    unless (← fill w.text (← ordered.mapM v.term)) == s do continue
    let neg := key.startsWith "!"
    let name := if neg then (key.drop 1).toString else key
    let q ← if name.isEmpty then do
        let [x,y] := ordered | throw "equality needs two terms"
        pure (Formula.equal x y)
      else pure (.call ⟨name,form.restore ordered⟩)
    candidates := (if neg then .neg q else q) :: candidates
  return candidates

def atom (v : Vocabulary) (s : String) (previous : Option Term := none) : Except String Formula := do
  let mut candidates ← v.matchesOf s
  if let some t := previous then
    for q in ← v.matchesOf ((← v.term t) ++ " " ++ s) do
      if (v.lastSubject q).map Prod.fst == some t then candidates := q :: candidates
  match candidates with
  | [q] => return q
  | [] => throw s!"unrecognized phrase {s}"
  | _ => throw s!"ambiguous phrase {s}"

end Vocabulary
end Law.Prose
