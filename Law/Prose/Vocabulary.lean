import Law.Publish

/-! Vocabulary for controlled sentences. A template names one predicate
    and each argument position occurs exactly once. The binding of a role
    includes its sort. Neither the clauses nor their order live here. -/
namespace Law.Prose

abbrev Words := List (String × String)

structure Vocabulary where
  grammar : Words
  roles : List ((String × String) × String)
  values : Words
  sorts : Words
  predicates : Words

private def column (lang table : String) : Except String Words := do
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

private def positions (pattern : String) : Except String (List Nat) := do
  let slots ← ((pattern.splitOn "$").drop 1).mapM fun s => do
    let some n := (s.takeWhile Char.isDigit).toString.toNat? | throw s!"bad argument in {pattern}"
    return n
  unless slots.mergeSort == (List.range slots.length).map (·+1) do
    throw s!"each argument must occur once in {pattern}"
  return slots

def vocabularyFrom (lang grammar : String) (tables : List String) : Except String Vocabulary := do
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
  let mut roles := []
  let mut values := []
  let mut sorts := []
  let mut predicates := []
  let terms := (← tables.mapM (column lang)).flatten
  unless (terms.map Prod.fst).Nodup do throw "duplicate vocabulary key across tables"
  for (key,s) in terms do
    match key.splitOn " " with
    | ["role",name,sort] => roles := ((name,sort),s) :: roles
    | ["type",srt] => sorts := (srt,s) :: sorts
    | ["value",v] => values := (v,s) :: values
    | [pred] =>
      if pred == "!" || pred.isEmpty then throw "empty predicate name"
      discard <| positions s
      predicates := (pred,s) :: predicates
    | _ => throw s!"unrecognized entry {key}"
  unless ((roles.map Prod.snd) ++ values.map Prod.snd).Nodup do throw "ambiguous name in vocabulary"
  unless (roles.map fun e => e.1.1).Nodup do throw "each role must have one sort in this vocabulary"
  unless (sorts.map Prod.snd).Nodup do throw "ambiguous type name"
  unless (predicates.map Prod.snd).Nodup do throw "ambiguous predicate in vocabulary"
  return ⟨forms,roles,values,sorts,predicates⟩

def vocabulary (lang grammar terms : String) := vocabularyFrom lang grammar [terms]

namespace Vocabulary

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

/-- Insertion order belongs to the vocabulary. Callers attach identities
    to arguments before they move into their printed positions. -/
def fillWith [Append α] (literal : String → α) (pattern : String) (args : List α) :
    Except String α := do
  let first :: parts := pattern.splitOn "$" | throw "empty pattern"
  let order ← positions pattern
  unless order.length == args.length do throw s!"wrong arity for {pattern}"
  let mut out := literal first
  for (part,n) in parts.zip order do
    let some arg := args[n-1]? | throw "missing argument"
    out := out ++ arg ++ literal (part.dropWhile Char.isDigit).toString
  return out

private def fill := fillWith (α := String) id

def say (v : Vocabulary) (a : Call) (negative := false) : Except String String := do
  let key := (if negative then "!" else "") ++ a.name
  let some pattern := v.predicates.lookup key | throw s!"missing predicate {key}"
  fill pattern (← a.args.mapM v.term)

def equality (v : Vocabulary) (x y : Term) (neg : Bool) : Except String String := do
  fill (v.word (if neg then "different" else "same")) [← v.term x,← v.term y]

/-- Read by matching predicate templates, never by looking up a clause.
    Permutations are inverted here, including for same-sort arguments. -/
def atom (v : Vocabulary) (s : String) : Except String Formula := do
  let parts := (s.splitOn "‹").drop 1
  let names := parts.map fun p => (p.takeWhile (· != '›')).toString
  let args ← names.mapM v.readTerm
  let templates := [("", v.word "same"),("!", v.word "different")] ++ v.predicates
  let mut candidates := []
  for (key,pattern) in templates do
    let order ← positions pattern
    if order.length != args.length then continue
    let ordered := ((order.zip args).mergeSort (fun x y => x.1 ≤ y.1)).map Prod.snd
    unless (← fill pattern (← ordered.mapM v.term)) == s do continue
    let neg := key.startsWith "!"
    let name := if neg then (key.drop 1).toString else key
    let q ← if name.isEmpty then do
        let [x,y] := ordered | throw "equality needs two terms"
        pure (Formula.equal x y)
      else pure (.call ⟨name,ordered⟩)
    candidates := (if neg then .neg q else q) :: candidates
  match candidates with
  | [q] => return q
  | [] => throw s!"unrecognized phrase {s}"
  | _ => throw s!"ambiguous phrase {s}"

end Vocabulary
end Law.Prose
