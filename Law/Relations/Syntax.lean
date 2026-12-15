import Law.Draft

/-! Finite nonrecursive rules. Names of roles, names of domains and values
    inside domains are separate. Rule variables are bound per rule. -/
namespace Law.Rel
open Draft

abbrev Names := List String
structure Atom where
  name : String
  args : Names
  deriving DecidableEq, Repr

/-- Compare a role against a natural constant in its declared domain.
    The constant is syntax and does not participate in binding enumeration. -/
inductive Bound where
  | below | atMost | above | atLeast
  deriving DecidableEq, Repr

def Bound.phrase : Bound → String
  | .below => "is below"
  | .atMost => "is at most"
  | .above => "exceeds"
  | .atLeast => "is at least"

def Bound.test (op : Bound) (v n : Nat) : Bool :=
  match op with
  | .below => v < n
  | .atMost => v ≤ n
  | .above => v > n
  | .atLeast => v ≥ n

inductive Guard where
  | ask (positive : Bool) (atom : Atom)
  | exactly (size : Nat) (role : String) (atom : Atom)
  | same (positive : Bool) (x y : String)
  | literal (role item : String)
  | less (x y : String)
  | bound (op : Bound) (role : String) (limit : Nat) (domain : String)
  | before (strict : Bool) (x y : String)
  | within (periods : Nat) (event start : String)
  deriving DecidableEq, Repr

/-- An exact count reads the entire column, even for a positive target.
    Keep the actual argument positions for dependency and coverage checks. -/
inductive ReadMode where
  | positive | negative | count
  deriving DecidableEq, Repr

def Guard.read? : Guard → Option (ReadMode × Atom)
  | .ask b a => some (if b then .positive else .negative, a)
  | .exactly _ _ a => some (.count,a)
  | .same .. | .literal .. | .less .. | .bound .. | .before .. | .within .. => none

structure Rule where
  label : String
  tests : List Guard
  result : Atom
  deriving DecidableEq, Repr

inductive Policy where
  | sorts
  | roles
  deriving DecidableEq, Repr

def Policy.text : Policy → String
  | .sorts => "Check roles by domain"
  | .roles => "Check roles by name"

structure Selection where
  relation : String
  clock : String
  keys : Names
  deriving DecidableEq, Repr

structure Program where
  roles : List (String × String)
  inputs : List Atom
  outputs : List Atom
  rules : List Rule
  views : List Selection := []
  policy : Option Policy := none
  deriving DecidableEq, Repr

def namesText (xs : Names) := String.intercalate ", " (xs.map quote)
def Atom.text (a : Atom) := quote a.name ++ " for " ++ namesText a.args

def Guard.text : Guard → String
  | .ask sign a => (if sign then "require " else "exclude ") ++ a.text
  | .exactly n k a => s!"exactly {n} distinct " ++ quote k ++ " in " ++ a.text
  | .same sign x y => quote x ++ (if sign then " equals " else " differs from ") ++ quote y
  | .literal x v => quote x ++ " has value " ++ quote v
  | .bound op x n d => s!"{quote x} {op.phrase} {n} {quote d}"
  | .less x y => quote x ++ " is less than " ++ quote y
  | .within n x y => quote x ++ s!" is within {n} periods from " ++ quote y
  | .before s x y => quote x ++ (if s then " precedes " else " is no later than ") ++ quote y

def Selection.text (s : Selection) :=
  "In " ++ quote s.relation ++ " keep earliest " ++ quote s.clock ++
    " per " ++ namesText s.keys

def Program.render (p : Program) : String :=
  String.intercalate "\n" <|
    p.policy.toList.map Policy.text ++ p.views.map Selection.text ++
    p.roles.map (fun (r,d) => "Take " ++ quote r ++ " from " ++ quote d) ++
    p.inputs.map (fun a => "Finding " ++ a.text) ++
    p.outputs.map (fun a => "Result " ++ a.text) ++
    p.rules.flatMap fun r => ["Under " ++ quote r.label] ++
      r.tests.map (fun g => "  " ++ g.text) ++ ["  conclude " ++ r.result.text]

def names? (s : String) : Option Names := do
  let xs := (s.splitOn "\", \"").map fun x => ((x.dropPrefix "\"").dropSuffix "\"").toString
  guard (xs.all validName && namesText xs == s)
  return xs

def selection? (line : String) : Option Selection := do
  let ["In ",rel," keep earliest ",clk," per "] := (line.splitOn "\"").take 5 | none
  let pre := "In " ++ quote rel ++ " keep earliest " ++ quote clk ++ " per "
  let s : Selection := ⟨rel,clk,← names? (line.dropPrefix pre).toString⟩
  guard (s.text == line)
  return s

def atom? (s : String) : Option Atom := do
  let [name, rest] := s.splitOn "\" for " | none
  let n := (name.dropPrefix "\"").toString
  let a := Atom.mk n (← names? rest)
  guard (validName n && a.text == s)
  return a

def countParts? (s : String) : Option (Nat × String × String) := do
  let head :: k :: " in " :: _ := s.splitOn "\"" | none
  let ["exactly",n,"distinct",""] := head.splitOn " " | none
  guard (validName k)
  return (← n.toNat?,k,(s.dropPrefix (head ++ quote k ++ " in ")).toString)

def guard? (s : String) : Option Guard := do
  if s.startsWith "  exactly " then
    let (n,k,t) ← countParts? (s.drop 2).toString
    return .exactly n k (← atom? t)
  for (pre,sign) in [("  require ", true),("  exclude ",false)] do
    if s.startsWith pre then return .ask sign (← atom? (s.dropPrefix pre).toString)
  let ["  ",x,op,y,""] := s.splitOn "\"" | none
  guard (validName x && validName y)
  for cmp in [Bound.below,.atMost,.above,.atLeast] do
    let marker := " " ++ cmp.phrase ++ " "
    if op.startsWith marker then
      let tail := (op.dropPrefix marker).toString
      if tail.endsWith " " then
        return .bound cmp x (← (tail.dropEnd 1).toString.toNat?) y
  if let ["","is","within",n,"periods","from",""] := op.splitOn " " then
    return .within (← n.toNat?) x y
  match op with
  | " equals " => return .same true x y
  | " differs from " => return .same false x y
  | " has value " => return .literal x y
  | " is less than " => return .less x y
  | " precedes " => return .before true x y
  | " is no later than " => return .before false x y
  | _ => none

def needSome (msg : String) (x : Option α) : Except String α :=
  match x with
  | some t => .ok t
  | none => .error msg

def parse (s : String) : Except String Program := do
  let mut p : Program := ⟨[],[],[],[],[],none⟩
  let mut active : Option String := none
  let mut tests := []
  for (line,i) in (s.splitOn "\n").zipIdx do
    let err := s!"invalid line {i+1}"
    if let some label := active then
      if line.startsWith "  conclude " then
        let a ← needSome err (atom? (line.dropPrefix "  conclude ").toString)
        p := { p with rules := p.rules ++ [⟨label, tests, a⟩] }
        active := none
        tests := []
      else tests := tests ++ [← needSome err (guard? line)]
    else if line == Policy.roles.text || line == Policy.sorts.text then
      p := {p with policy := some (if line == Policy.roles.text then .roles else .sorts)}
    else if line.startsWith "In " then
      p := {p with views := p.views ++ [← needSome err (selection? line)]}
    else
      match line.splitOn "\"" with
      | ["Take ",k," from ",d,""] =>
        unless validName k && validName d do throw err
        p := {p with roles := p.roles ++ [(k,d)]}
      | ["Under ",label,""] =>
        unless validName label do throw err
        active := some label
      | _ =>
        if line.startsWith "Finding " then
          let a ← needSome err (atom? (line.dropPrefix "Finding ").toString)
          p := {p with inputs := p.inputs ++ [a]}
        else if line.startsWith "Result " then
          let a ← needSome err (atom? (line.dropPrefix "Result ").toString)
          p := {p with outputs := p.outputs ++ [a]}
        else throw err
  if active.isSome then throw "unfinished rule"
  unless p.render == s do throw "use canonical order and spacing"
  return p

end Law.Rel
