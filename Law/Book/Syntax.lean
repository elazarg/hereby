import Law.Actions

/-! One notation for local and final clauses. A heading supplies the
    result roles. A clause names its other roles as existential witnesses.
    References use a predicate's declared argument names, with explicit
    simultaneous substitutions for any non-identity use. -/
namespace Law.Book
open Law.Rel Law.Draft Law.Across

/-- Split only outside quoted names. A name can contain the connective. -/
def split (s sep : String) : List String := Id.run do
  let mut done := #[]
  let mut word := ""
  for (chunk,i) in (s.splitOn "\"").zipIdx do
    if i % 2 == 1 then word := word ++ quote chunk
    else
      for (part,j) in (chunk.splitOn sep).zipIdx do
        if j == 0 then word := word ++ part
        else
          done := done.push word
          word := part
  return (done.push word).toList

/-- A continuation can break a conjunction, never a quoted name. -/
def unflow (input : String) : Except String String := do
  let mut lines : List String := []
  for line in input.splitOn "\n" do
    if line.startsWith "      if " || line.startsWith "      and " then
      let prev :: rest := lines | throw "misplaced continuation"
      unless prev.startsWith "    under " && (prev.splitOn "\"").length % 2 == 1 do
        throw "only a clause can continue at a connective"
      lines := (prev ++ (line.drop 5).toString) :: rest
    else lines := line :: lines
  return String.intercalate "\n" lines.reverse

private def wrapLine (line : String) : String := Id.run do
  unless line.length > 96 && line.startsWith "    under " do return line
  let [title,body] := split line " if " | return line
  let mut out := [title]
  let mut buffer := ""
  for (t,i) in (split body " and ").zipIdx do
    let part := (if i == 0 then "if " else "and ") ++ t
    if !buffer.isEmpty && buffer.length + 1 + part.length > 96 then
      out := out ++ [buffer]
      buffer := ""
    buffer := (if buffer.isEmpty then "      " else buffer ++ " ") ++ part
  return String.intercalate "\n" (out ++ [buffer])

def flow (input : String) := String.intercalate "\n" ((input.splitOn "\n").map wrapLine)

def name (s : String) : Except String String := do
  let ["",x,""] := s.splitOn "\"" | throw ("expected a quoted name in " ++ s)
  unless validName x do throw ("invalid name " ++ s)
  return x

structure Call where
  relation : String
  changes : List (String × String) := [] -- formal role, actual role
  scope : Option Scope := none
  action : Option Action := none
  alreadyBy : Option String := none
  deriving Repr, DecidableEq

def modality : Option Scope → String
  | none => ""
  | some .every => "every reading supports "
  | some .some => "some reading supports "
  | some .majority => "more than half of the listed readings support "

def Call.text (c : Call) :=
  modality c.scope ++ (match c.action with
    | some a => match c.alreadyBy with
      | some t => a.phrase "had already performed" ++ " before " ++ quote t
      | none => a.text
    | none => quote c.relation) ++ String.join (c.changes.map fun (formal,actual) =>
    " using " ++ quote actual ++ " as " ++ quote formal)

inductive Condition where
  | test (positive : Bool) (call : Call)
  | aggregate (measure : Measure) (call : Call)
  | compare (guard : Guard)
  deriving Repr, DecidableEq

@[match_pattern] def Condition.exactly (n : Nat) (k : String) (a : Call) : Condition :=
  .aggregate (.count .equal n k) a

def Condition.text : Condition → String
  | .test b c =>
    if !b && c.scope == some .some then "no reading supports " ++ {c with scope := none}.text
    else (if b then "" else "not ") ++ c.text
  | .aggregate m a => m.text ++ a.text
  | .compare g => g.text

private def namedCall (term : String) : Except String Call := do
  let head :: tail := split term " using " | throw "missing call"
  let changes ← tail.mapM fun entry => do
    let [actual,formal] := split entry " as " | throw "expected a role substitution"
    return (← name formal,← name actual)
  return {relation := ← name head, changes}

def condition (s : String) : Except String Condition := do
  if let some (m,t) := Measure.parse? s then
    return .aggregate m (← namedCall t)
  if let some g := guard? ("  " ++ s) then
    if let .ask .. := g then throw "use the declared finding name"
    return .compare g
  let s := if s.startsWith "no reading supports " then "not some reading supports " ++
      (s.dropPrefix "no reading supports ").toString else s
  let b := !s.startsWith "not "
  let rest := (s.dropPrefix "not ").toString
  let modes : List (Option Scope) := [some .every,some .some,some .majority,none]
  let some scope := modes.find? (fun m => rest.startsWith (modality m)) | throw "invalid scope"
  let term := (rest.dropPrefix (modality scope)).toString
  let parts ← match split term " had already performed " with
    | [_] => pure [term]
    | [who,rest] => do
      let [what,t] := split rest " before " | throw "already needs a reference time"
      pure [who ++ " did " ++ what,t]
    | _ => throw "expected one dated event"
  if let some a := Action.parse? (parts.headD "") then
    let limit ← match parts with
      | [_] => pure none
      | [_,t] => do
        unless b && scope.isNone && a.status == .did && a.time.isSome do
          throw "already requires a positive dated event in this reading"
        pure (some (← name t))
      | _ => throw "expected a single reference time"
    return .test b ⟨a.atom.name,[],scope,some a,limit⟩
  return .test b { (← namedCall term) with scope }

structure Clause where
  label : String
  witnesses : Names
  tests : List Condition
  deriving Repr, DecidableEq

def Clause.text (c : Clause) :=
  "    under " ++ quote c.label ++
  (if c.witnesses.isEmpty then "" else " for some " ++ namesText c.witnesses) ++
  " if " ++ String.intercalate " and " (c.tests.map Condition.text)

def parseClause (line : String) : Except String Clause := do
  let [head,rest] := split (line.dropPrefix "    under ").toString " if " | throw ("expected a clause in " ++ line)
  let (label,ws) ← match split head " for some " with
    | [l] => pure (l,[])
    | [l,xs] => pure (l,← needSome "invalid witness list" (names? xs))
    | _ => throw "expected one witness list"
  let label ← name label
  match (split rest " and ").mapM condition with
  | .error e => throw ("Under " ++ quote label ++ " — " ++ e)
  | .ok tests => return ⟨label,ws,tests⟩

structure Performance where
  result : String
  routes : List Clause
  deriving Repr, DecidableEq

structure Definition where
  head : Atom
  clauses : List Clause
  performance : Option Performance := none
  gate : Option Call := none
  deriving Repr, DecidableEq

def Definition.text (d : Definition) :=
  String.intercalate "\n" (("  " ++ signatureText d.head) ::
    d.gate.toList.map (fun g => "    only when " ++ g.text) ++ d.clauses.map Clause.text ++
    d.performance.toList.flatMap fun p =>
      ("    fulfilled as " ++ quote p.result) :: p.routes.map Clause.text)

/-- Alternatives share the entire duty tuple, including target and time. -/
def Definition.expand (d : Definition) : List Definition :=
  {d with performance := none} :: d.performance.toList.map fun p =>
    { head := ⟨p.result,d.head.args⟩
      clauses := p.routes.map fun c =>
        {c with tests := .test true {relation := d.head.name, action := Action.ofAtom? d.head} :: c.tests} }

abbrev Block := List Definition

def render (ds : Block) := String.intercalate "\n" (ds.map Definition.text)

def parseBlock (lines : List String) : Except String Block := do
  let mut defs : List Definition := []
  for line in lines do
    if line.startsWith "    " then
      let d :: tail := defs | throw "clause before its result"
      if line.startsWith "    only when " then
        unless d.gate.isNone && d.clauses.isEmpty do
          throw "place one applicability condition before the first clause"
        let g ← namedCall (line.dropPrefix "    only when ").toString
        defs := {d with gate := some g} :: tail
      else if line.startsWith "    fulfilled as " then
        unless (Action.ofAtom? d.head).map (·.status) == some .must &&
            !d.clauses.isEmpty && d.performance.isNone do
          throw "expected one fulfillment block after the conditions of a duty"
        let result ← name (line.dropPrefix "    fulfilled as ").toString
        if Action.reserved result then throw "reserved action name in fulfillment"
        defs := {d with performance := some ⟨result,[]⟩} :: tail
      else
        let c ← parseClause line
        match d.performance with
        | none => defs := {d with clauses := d.clauses ++ [c]} :: tail
        | some p => defs := {d with performance := some {p with routes := p.routes ++ [c]}} :: tail
    else
      let a ← needSome ("expected a result in " ++ line) (signature? (line.dropPrefix "  ").toString)
      defs := {head := a, clauses := []} :: defs
  unless !defs.isEmpty && defs.all (!·.clauses.isEmpty) do throw "each result needs a clause"
  if defs.any (fun d => d.performance.any (·.routes.isEmpty)) then throw "missing fulfillment route"
  return defs.reverse

end Law.Book
