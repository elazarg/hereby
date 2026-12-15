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

inductive Guard where
  | ask (positive : Bool) (atom : Atom)
  | exactly (size : Nat) (role : String) (atom : Atom)
  | same (positive : Bool) (x y : String)
  | literal (role item : String)
  | less (x y : String)
  | before (strict : Bool) (x y : String)
  | within (periods : Nat) (event start : String)
  deriving DecidableEq, Repr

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

def Guard.args : Guard → Names
  | .ask _ a => a.args
  | .exactly _ k a => a.args.erase k
  | .literal x _ => [x]
  | .same _ x y | .before _ x y | .less x y | .within _ x y => [x,y]

def Rule.vars (r : Rule) := (r.tests.flatMap Guard.args).eraseDups

def Rule.domainOnly (r : Rule) : Names :=
  let anchored := r.tests.flatMap fun t => match t with
    | .ask true a => a.args
    | .literal x _ => [x]
    | _ => []
  r.vars.filter (!anchored.contains ·)

def Rule.hidden (r : Rule) := r.domainOnly.filter (!r.result.args.contains ·)
def Rule.projected (r : Rule) := r.vars.filter (!r.result.args.contains ·)

def Rule.scopeReport (r : Rule) : String :=
  let showNames := fun ks => if (ks : Names).isEmpty then "none" else namesText ks
  quote r.label ++ " — domain only " ++ showNames r.domainOnly ++
    " · omitted from result " ++ showNames r.projected ++
    " · requires singleton " ++ showNames r.hidden

def unique (xs : Names) := xs.eraseDups == xs

def Program.domain (p : Program) (r : String) : Except String String :=
  needSome s!"unknown role {quote r}" (p.roles.lookup r)

def Program.accept (p : Program) (pol : Policy) (vocab : List Atom) (a : Atom) :
    Except String Unit := do
  let some sig := vocab.find? (·.name == a.name) | throw s!"unknown relation {a.name}"
  unless sig.args.length == a.args.length do throw s!"wrong arity of {a.name}"
  for (expected,actual) in sig.args.zip a.args do
    unless (← p.domain actual) == (← p.domain expected) do
      throw s!"{a.name} expects {expected}, got {actual} of another sort"
    if pol == .roles && expected != actual then
      throw s!"{a.name} expects role {expected}, got {actual}"

def Program.validate (p : Program) (policy := Policy.roles) : Except String Unit := do
  if p.policy.any (· != policy) then throw "checking policy disagrees with the document"
  unless unique (p.views.map Selection.relation) do throw "duplicate view"
  for v in p.views do
    let some a := p.inputs.find? (·.name == v.relation) | throw "unknown relation in view"
    unless a.args.count v.clock == 1 && a.args.erase v.clock == v.keys do
      throw s!"{v.relation} needs one clock and all other roles as ordered keys"
  if p.rules.isEmpty then throw "no rules"
  unless unique (p.roles.map Prod.fst) && unique ((p.inputs ++ p.outputs).map Atom.name) &&
    unique (p.rules.map Rule.label) do throw "duplicate declaration or rule"
  for a in p.inputs ++ p.outputs do
    if a.args.isEmpty then throw "empty signature"
    for k in a.args do discard <| p.domain k
  for r in p.rules do
    if r.tests.isEmpty then throw s!"empty premise list under {r.label}"
    for g in r.tests do
      match g with
      | .ask _ a => p.accept policy p.inputs a
      | .exactly _ k a =>
        p.accept policy p.inputs a
        let some sig := p.inputs.find? (·.name == a.name) | throw "missing count relation"
        unless sig.args.count k == 1 && a.args.count k == 1 &&
            sig.args.idxOf k == a.args.idxOf k do
          throw s!"count one declared column of {a.name} without rebinding {k}"
      | .same _ x y =>
        unless (← p.domain x) == (← p.domain y) do throw "equality across sorts"
      | .literal x _ => discard <| p.domain x
      | .less x y =>
        unless (← p.domain x) == (← p.domain y) do throw "quantity comparison across domains"
      | .before _ x y | .within _ x y =>
        discard <| p.domain x
        discard <| p.domain y
    p.accept policy p.outputs r.result
    for k in r.result.args do
      unless r.vars.contains k do throw s!"unbound result role {k} under {r.label}"

/-- The input syntax records all role declarations, signatures, guards and
    conclusions. The edition of the parser and checking policy are fixed. -/
structure Document (policy : Policy) where
  body : Program
  valid : body.validate policy = .ok ()
  recovers : parse body.render = .ok body

def publish (policy : Policy) (p : Program) : Except String (Document policy) :=
  match hv : p.validate policy with
  | .error msg => .error msg
  | .ok () => match hr : parse p.render with
    | .error msg => .error msg
    | .ok q =>
      if eq : q = p then .ok ⟨p,hv,eq ▸ hr⟩ else .error "program recovery failed"

def load (text : String) (policy := Policy.roles) : Except String (Document policy) := do
  publish policy (← parse (text.dropSuffix "\n").toString)

theorem injective {a b : Document policy} (h : a.body.render = b.body.render) : a = b := by
  have e := a.recovers
  rw [h, b.recovers] at e
  have bodies := (Except.ok.inj e).symm
  cases a
  cases b
  congr

abbrev Env := List (String × String)

structure Frame where
  domains : List (String × Names)
  times : List ((String × String) × Nat) := []
  deriving Repr, DecidableEq

/-- A coordinate is a role name. Different roles may take the same value. -/
def product : List (String × Names) → List Env
  | [] => [[]]
  | (k,xs) :: more =>
    let rest := product more
    xs.flatMap fun x => rest.map ((k,x) :: ·)

def bind (p : Program) (f : Frame) (r : Rule) : Except String (List Env) := do
  let mut n := 1
  let mut columns := []
  for k in r.vars do
    let d ← p.domain k
    let some xs := f.domains.lookup d | throw s!"missing domain {d}"
    n := n * xs.length
    if n > 65536 then throw s!"too many assignments in {r.label}"
    columns := columns ++ [(k,xs)]
  return product columns

def value (env : Env) (k : String) : Except String String :=
  needSome s!"unbound role {k}" (env.lookup k)

def ground (env : Env) (a : Atom) : Except String Atom := do
  return ⟨a.name,← a.args.mapM (value env)⟩

def moment (p : Program) (f : Frame) (env : Env) (k : String) : Except String Nat := do
  let key := (← p.domain k, ← value env k)
  needSome s!"missing time for {key}" (f.times.lookup key)

abbrev Lookup := Atom → Except String Bool

/-- Fix every other argument. Query the whole column, even after exceeding
    a bound, so an undecided tuple can never be treated as absent. -/
def countColumn (ask : Lookup) (values : Names) (env : Env) (role : String) (a : Atom) :
    Except String Nat := do
  let mut n := 0
  for x in values.eraseDups do
    if ← ask (← ground ((role,x) :: env) a) then n := n+1
  return n

def keep (t : Nat) (times : List Nat) := times.all (fun u => decide (t ≤ u))

def viewed (p : Program) (frame : Frame) (raw : Lookup) (a : Atom) : Except String Bool := do
  if !(← raw a) then return false
  let some v := p.views.find? (·.relation == a.name) | return true
  let some sig := p.inputs.find? (·.name == a.name) | throw "missing relation"
  let i := sig.args.idxOf v.clock
  let some x := a.args[i]? | throw "missing clock"
  let dom ← p.domain v.clock
  let some xs := frame.domains.lookup dom | throw "missing clock domain"
  let now ← moment p frame [(v.clock,x)] v.clock
  let mut times := []
  for other in xs do
    if ← raw {a with args := a.args.set i other} then
      times := (← moment p frame [(v.clock,other)] v.clock) :: times
  return keep now times

def quantity (s : String) : Except String Nat := do
  let some n := s.toNat? | throw "expected a natural quantity"
  unless toString n == s do throw "use canonical decimal quantities"
  return n

def checkGuard (p : Program) (f : Frame) (ask : Lookup) (env : Env) :
    Guard → Except String Bool
  | .ask sign a => do return (← ask (← ground env a)) == sign
  | .exactly n k a => do
    let domain ← p.domain k
    let xs ← needSome ("missing column domain " ++ domain) (f.domains.lookup domain)
    return (← countColumn ask xs env k a) == n
  | .same sign x y => do return ((← value env x) == (← value env y)) == sign
  | .literal x v => do
    let d ← p.domain x
    unless ((f.domains.lookup d).getD []).contains v do throw s!"{v} outside {d}"
    return (← value env x) == v
  | .less x y => do return (← quantity (← value env x)) < (← quantity (← value env y))
  | .within n event start => do
    let t ← moment p f env event
    let a ← moment p f env start
    return a ≤ t && t ≤ a + n
  | .before strict x y => do
    let u ← moment p f env x
    let v ← moment p f env y
    return if strict then u < v else u ≤ v

structure Hit where
  label : String
  binding : Env
  conclusion : Atom
  deriving DecidableEq, Repr

/-- Deliberately eager. A missing input cannot silently become a negative
    finding, even on a path blocked by a different test. -/
private def runBindings (doc : Document pol) (f : Frame) (ask : Lookup) : Except String (List Hit) := do
  let p := doc.body
  let mut hits := #[]
  for r in p.rules do
    for env in ← bind p f r do
      let tests ← r.tests.mapM (checkGuard p f ask env)
      if tests.all id then hits := hits.push ⟨r.label,env,← ground env r.result⟩
  return hits.toList

/-- A witness chosen by a comparison or exclusion alone must either be
    visible in the conclusion or come from a singleton parameter domain. -/
def Program.singleton (p : Program) (f : Frame) (k : String) :=
  ((p.roles.lookup k).bind (fun d => f.domains.lookup d)).map List.length == some 1

def Program.scoped (p : Program) (f : Frame) :=
  p.rules.all fun r => r.hidden.all (p.singleton f)

private def rangeError (p : Program) (f : Frame) := Id.run do
  for r in p.rules do
    for k in r.hidden do
      unless p.singleton f k do
        return "Under " ++ quote r.label ++ ", hidden role " ++ quote k ++
          " needs a singleton domain, a positive finding or a place in the result"
  return "invalid role scope"

def run (doc : Document pol) (f : Frame) (ask : Lookup) : Except String (List Hit) :=
  if doc.body.scoped f then runBindings doc f (viewed doc.body f ask)
  else .error (rangeError doc.body f)

theorem run_hidden_singleton {doc : Document pol} {f : Frame} {ask : Lookup} {hits : List Hit}
    (ok : run doc f ask = .ok hits) {r : Rule} (hr : r ∈ doc.body.rules)
    {k : String} (hk : k ∈ r.hidden) :
    ((doc.body.roles.lookup k).bind (fun d => f.domains.lookup d)).map List.length = some 1 := by
  unfold run at ok
  split at ok
  next h =>
    exact beq_iff_eq.mp (List.all_eq_true.mp (List.all_eq_true.mp h r hr) k hk)
  next => contradiction

end Law.Rel
