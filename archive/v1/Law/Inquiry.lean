import Law.Draft

/-! Finite explicit alternatives. Missing, contested and negatively decided
    findings are different. Defaults select a separate procedural view. -/
namespace Law.Inquiry
open Draft

structure File where
  fixed : List (String × Bool) := []
  disputed : List String := []
  days : List (String × Nat) := []
  balances : List (String × Nat) := []
  defaults : List (String × Bool × String) := []
  deriving Repr, DecidableEq

private def number (value : String) : Except String Nat :=
  match (value.dropPrefix " ").toString.toNat? with
  | some n => if value == " " ++ toString n then .ok n else .error "noncanonical number"
  | none => .error "expected a natural number"

def add (f : File) (line : String) : Except String File := do
  let xs := line.splitOn "\""
  let _ :: name :: _ := xs | throw "expected a quoted name"
  if !validName name then throw "empty or invalid name"
  match xs with
  | [tag,_, ""] =>
    if (f.fixed.lookup name).isSome || f.disputed.contains name then throw "duplicate finding"
    if tag == "dispute " then return {f with disputed := f.disputed ++ [name]}
    if tag == "yes " || tag == "no " then
      return {f with fixed := (name,tag == "yes ") :: f.fixed}
    throw "expected yes, no or dispute"
  | ["day ",_,value] =>
    if (f.days.lookup name).isSome then throw "duplicate day"
    return {f with days := (name,← number value) :: f.days}
  | ["balance ",_,value] =>
    if (f.balances.lookup name).isSome then throw "duplicate balance"
    return {f with balances := (name,← number value) :: f.balances}
  | [tag,_, " under ", reason, ""] =>
    if !(tag == "default no " || tag == "default yes ") || !validName reason then
      throw "invalid default"
    if !f.disputed.contains name then throw "default requires an earlier disputed finding"
    if (f.defaults.lookup name).isSome then throw "duplicate default"
    return {f with defaults := (name,tag == "default yes ", reason) :: f.defaults}
  | _ => throw "invalid record entry"

def File.text (f : File) := String.intercalate "\n" <|
  f.fixed.reverse.map (fun (k,b) => (if b then "yes " else "no ") ++ quote k) ++
  f.disputed.map (fun k => "dispute " ++ quote k) ++
  f.days.reverse.map (fun (k,n) => "day " ++ quote k ++ " " ++ toString n) ++
  f.balances.reverse.map (fun (k,n) => "balance " ++ quote k ++ " " ++ toString n) ++
  f.defaults.reverse.map (fun (k,b,r) =>
    (if b then "default yes " else "default no ") ++ quote k ++ " under " ++ quote r)

def decode (input : String) : Except String File := do
  let mut f : File := {}
  if input.isEmpty then return f
  for (s,i) in ((input.dropSuffix "\n").toString.splitOn "\n").zipIdx do
    match add f s with
    | .error e => throw s!"record line {i+1} — {e}"
    | .ok g => f := g
  return f

def parse (input : String) : Except String File := do
  let f ← decode input
  unless (← decode f.text) == f do throw "findings did not round-trip"
  return f

abbrev Answers := List (String × Bool)

def completions : List String → List Answers
  | [] => [[]]
  | x :: xs =>
    let rest := completions xs
    rest.map ((x,false) :: ·) ++ rest.map ((x,true) :: ·)

def world (f : File) (answers : Answers) : World where
  judge q := (f.fixed ++ answers).lookup q
  day q := f.days.lookup q
  balance q := f.balances.lookup q

structure Row where
  values : Answers
  fired : Book

def rows (book : Book) (f : File) : Except String (List Row) := do
  if f.disputed.length > 12 then throw "demo supports up to 12 independent disputes"
  (completions f.disputed).mapM fun a => do return ⟨a,← support book (world f a)⟩

def follows (defaults : List (String × Bool × String)) (row : Row) : Bool :=
  defaults.all fun (key,value,_) => row.values.lookup key == some value

def rulesFor (r : Row) (e : Effect) := (r.fired.filter (·.effect == e)).map Rule.source

def states (r : Row) (e : Effect) := !(rulesFor r e).isEmpty

def common (rs : List Row) (e : Effect) : List String :=
  match rs with
  | [] => []
  | r :: more => (rulesFor r e).filter fun x => more.all fun s => (rulesFor s e).contains x

def verdict (rs : List Row) (e : Effect) : Option Finding :=
  if rs.isEmpty then none
  else if rs.all (states · e) then some .always
  else if rs.any (states · e) then some .varies
  else some .never

def opposed (a b : Effect) : Bool :=
  a.subject == b.subject && a.object == b.object &&
    ((a.mode == .mustNot && (b.mode == .may || b.mode == .must)) ||
     (b.mode == .mustNot && (a.mode == .may || a.mode == .must)))

def conflict (row : Row) (e : Effect) :=
  states row e && row.fired.any fun r => opposed e r.effect

/-- Find a pair differing only in a single finding. A hash map is unnecessary
    for this bound: enumerate the Boolean cube by index, using bit flips. -/
def pivot (rs : List Row) (keys : List String) (e : Effect) (index : Nat) :
    Option (Row × Row) := Id.run do
  let table := rs.toArray
  let offset := 2 ^ (keys.length - 1 - index)
  for i in [0:table.size] do
    if i / offset % 2 == 0 then
      if let (some a, some b) := (table[i]?,table[i+offset]?) then
        if states a e != states b e then return some (a,b)
  return none

def yesNo (x : Bool) := if x then "yes" else "no"

def explain (r : Row) (e : Effect) : String :=
  let answers := r.values.map fun (k,v) => quote k ++ " = " ++ yesNo v
  let sources := rulesFor r e
  String.intercalate ", " answers ++ " → " ++
    (if sources.isEmpty then "no supporting rule" else String.intercalate ", " sources)

def describe (book : Book) (f : File) : Except String String := do
  let rs ← rows book f
  let filtered := rs.filter (follows f.defaults)
  let mut out := [s!"{rs.length} evidential alternatives"]
  for (k,v,reason) in f.defaults do
    out := out ++ [s!"Procedural default under {quote reason} treats {quote k} as {yesNo v}."]
  for e in (book.map Rule.effect).eraseDups do
    let hit := (rs.filter (states · e)).length
    let overlap := (rs.filter (conflict · e)).length
    let shared := common rs e
    out := out ++ ["", effectText e, s!"  Supported in {hit}/{rs.length} alternatives."]
    if !shared.isEmpty then
      out := out ++ ["  Common supporting rules — " ++ String.intercalate ", " shared]
    else if hit == rs.length then out := out ++ ["  Support changes across alternatives. No single common rule."]
    if overlap > 0 then out := out ++ [s!"  Opposed in {overlap} of these alternatives."]
    if hit > 0 && hit < rs.length then
      for (key,i) in f.disputed.zipIdx do
        if let some (x,y) := pivot rs f.disputed e i then
          out := out ++ [s!"  Changing {quote key} alone can matter.", "    " ++ explain x e,
            "    " ++ explain y e]
    if !f.defaults.isEmpty then
      out := out ++ [s!"  After procedural defaults, support in {(filtered.filter (states · e)).length}/{filtered.length} alternatives."]
  return String.intercalate "\n" out

end Law.Inquiry
