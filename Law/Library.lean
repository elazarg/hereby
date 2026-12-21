import Law.Context
import Law.Contract

/-! A concept has an identity independent of a file path, a client and
    a language. A client gives each use a local name, binds each parameter
    explicitly and gets ordinary rules. No runtime lookup is involved. -/
namespace Law.Library

structure Template where
  identity : String
  sorts : List String
  rules : Book
  contract : Option Book := none
  terms : List System.FilePath := []

structure Instance where
  template : Template
  mapping : Mapping
  rules : Book
  contract : Option Book
  context : Binding := []
  policy : ContextInputs := .sharing []

def Instance.description (i : Instance) :=
  i.template.identity ++ " as " ++ i.mapping.aliasName ++
    if i.context.isEmpty then "" else " within " ++ Text.rolesText i.context ++ i.policy.suffix

private def identifier (s : String) : Bool :=
  !s.isEmpty && !s.toList.any (fun c => c.isWhitespace || "#(),=<>+*@:\"\\$".contains c)

def validAlias (s : String) : Bool := identifier s && !s.contains '.'

private def validIdentity (s : String) : Bool :=
  match s.splitOn "@" with
  | [name,version] => identifier name && identifier version
  | _ => false

private def Template.validate (t : Template) : Except String Unit := do
  unless validIdentity t.identity do throw "expected a concept name and version such as time.order@1"
  let b := t.rules
  let used := b.sortNames
  let ins := b.inputs.map Input.name
  let names := ins ++ b.relations.map Relation.name
  unless names.Nodup && (t.sorts ++ ins).Nodup do throw "duplicate library declaration or parameter"
  unless (b.categories.map Prod.fst).Nodup && (b.sorts.map Prod.fst).Nodup do
    throw "duplicate library annotation"
  for (name,_) in b.categories do
    unless names.contains name do throw s!"unknown category target {name}"
  let own := b.domains.map Prod.fst ++ b.sorts.filterMap fun (s,k) =>
    if k matches .role _ then some s else none
  unless (t.sorts ++ own).Nodup do throw "a sort cannot be both local and a parameter"
  for name in t.sorts do
    unless used.contains name do throw s!"unused sort parameter {name}"
  for i in b.inputs do i.checkRoles
  if let some spec := t.contract then spec.checkContract
  let spec := t.contract.getD {}
  unless (spec.inputs.map Input.name).Nodup && (spec.categories.map Prod.fst).Nodup do
    throw "duplicate declaration in contract"
  for (name,_) in spec.categories do
    unless spec.inputs.any (·.name == name) || spec.relations.any (fun r => r.name == name && r.clauses.isEmpty) do
      throw s!"declare a signature for {name} in the contract"
  let tests := (spec.relations.filter (!·.clauses.isEmpty)).map Relation.name
  unless (names ++ tests).Nodup do throw "a contract property must have a fresh name"
  for s in (used ++ spec.sortNames).eraseDups do
    unless t.sorts.contains s || own.contains s do throw s!"undeclared library sort {s}"
  for (rs,available) in [(b.relations,names),(spec.relations,names ++ tests)] do
    for r in rs do
      for ref in r.references do
        unless available.contains ref do throw s!"{r.name} needs an explicit input for {ref}"
  -- A client can identify two formal sorts. Compare the ordered sorts
  -- here, before a reversed signature can become indistinguishable.
  -- A contract may still name a port's otherwise anonymous fields.
  for i in spec.inputs do
    let some port := b.inputs.find? (·.name == i.name)
      | throw s!"unknown contract input {i.name}"
    unless i.sorts == port.sorts do throw s!"signature mismatch for contract input {i.name}"
  for r in spec.relations do
    if !r.clauses.isEmpty then continue
    let some port := b.relations.find? (·.name == r.name)
      | throw s!"unknown contract output {r.name}"
    unless r.roles.map Prod.snd == port.roles.map Prod.snd do
      throw s!"signature mismatch for contract output {r.name}"

/-- A name cannot pick up a declaration in a surrounding client by accident. -/
def Template.useAs (t : Template) (aliasName : String) (bindings : Binding)
    (context : Binding := []) (policy : ContextInputs := .sharing []) (fields : FieldMaps := []) :
    Except String Instance := do
  t.validate
  unless validAlias aliasName do throw s!"invalid instance name {aliasName}"
  unless (bindings.map Prod.fst).Nodup do throw s!"duplicate binding in {aliasName}"
  let names := t.sorts ++ t.rules.inputs.map Input.name
  for (param,target) in bindings do
    unless names.contains param do throw s!"unknown parameter {aliasName}.{param}"
    unless identifier target && !target.startsWith (aliasName ++ ".") do
      throw s!"invalid binding target {target} for {aliasName}.{param}"
  for name in names do
    if (bindings.lookup name).isNone then throw s!"missing binding for {aliasName}.{name}"
  let (sorts,inputs) := bindings.partition fun (k,_) => t.sorts.contains k
  let m : Mapping := {aliasName,sorts,inputs,fields}
  -- Sharing is specified on formal ports, even when two ports have
  -- the same provider. Only keyed ports gain arguments in properties.
  let common ← policy.shared t.rules.inputs
  let shared := (common.map m.predicate).eraseDups
  for (formal,actual) in inputs do
    if !common.contains formal && shared.contains actual then
      throw s!"cannot both share and vary {actual} in {aliasName}"
  let rules ← (← m.instantiate t.rules).inContext context shared
  let ports := (rules.inputs.map Input.name).filter (!shared.contains ·) ++ rules.relations.map Relation.name
  let contract ← t.contract.mapM fun spec => do
    let spec ← m.instantiate spec t.rules.inputs
    -- Two distinct formal ports can become exactly one client
    -- signature. Keep conflicting declarations for the usual check.
    let spec := {spec with inputs := spec.inputs.eraseDups, categories := spec.categories.eraseDups}
    spec.inContext context (shared.filter (spec.inputs.map Input.name).contains) ports
  return ⟨t,m,rules,contract,context,policy⟩

/-- Formal annotations constrain the client. Only local declarations
    are added to its book. In particular a binding adds no new facts. -/
def Instance.body (i : Instance) : Book :=
  {i.rules with
    inputs := [],
    sorts := i.rules.sorts.filter fun (s,_) => !(i.mapping.sorts.map Prod.snd).contains s,
    categories := i.rules.categories.filter fun (n,_) => !(i.mapping.inputs.map Prod.snd).contains n}

/-- Substitution may identify distinct formal sorts. In that case
    check the original binders too, so a client with A = B cannot
    accidentally make a reversed argument in the template well typed. -/
private def Instance.checkBeforeIdentification (i : Instance) (b : Book) : Except String Unit := do
  let bindings := i.mapping.sorts
  if (bindings.map Prod.snd).Nodup then return
  let spec := i.template.contract.getD {}
  let rules := i.template.rules
  let mut domains := rules.domains
  let mut sorts := rules.sorts
  for (formal,actual) in bindings do
    domains := (formal,← b.domain actual) :: domains
    if (sorts.lookup formal).isNone then
      if let some annotation := b.annotation actual then
        let s := match annotation with
          | .role _ => SortSpec.kind "Role"
          | k => k
        sorts := (formal,s) :: sorts
  let tests := spec.relations.filter (!·.clauses.isEmpty)
  discard <| {rules with domains, sorts, relations := rules.relations ++ tests}.elaborate

def Instance.check (i : Instance) (b : Book) : Except String Unit := do
  i.checkBeforeIdentification b
  for (_,s) in i.mapping.sorts do
    discard <| b.domain s
  for (s,expected) in i.rules.sorts do
    if (i.mapping.sorts.map Prod.snd).contains s then
      unless (b.annotation s).map SortSpec.normal == some expected.normal do
        throw s!"expected {Text.sortText s expected}"
  for (formal,port) in i.template.rules.inputs.zip i.rules.inputs do
    let name := port.name
    let some actual := b.signatures.find? (·.name == name)
      | throw s!"no provider {name} for {formal.name}"
    unless port.sorts == actual.roles.map Prod.snd do
      throw s!"signature mismatch for {formal.name} bound to {name}, expected {Text.rolesText port.roles}"
    for ((field,_),(role,_)) in port.roles.zip actual.roles do
      unless field.isEmpty || field == role do
        throw s!"role mismatch for {name}, expected {field}, got {if role.isEmpty then "(unnamed)" else role}"
    if let some kind := i.template.rules.categories.lookup formal.name then
      unless actual.category == kind do throw s!"expected {kind} for {name}, got {actual.category}"
    unless port.mode == .required || actual.mode == some port.mode do
      throw s!"input mode mismatch for {name}"

/-- Compare the actual formal declarations and rules, including the
    contract. Local aliases, paths, wording and comments do not identify
    a definition. This is syntactic agreement, stronger than agreement
    on a particular selection of records. -/
def checkIdentities (instances : List Instance) : Except String Unit := do
  let mut seen : List (String × Template) := []
  for i in instances do
    let t := i.template
    if let some prev := seen.lookup t.identity then
      let same := do
        unless prev.sorts == t.sorts do throw "sort parameters changed"
        Text.checkRecovery prev.rules t.rules
        match prev.contract,t.contract with
        | none,none => pure ()
        | some a,some b => Text.checkRecovery a b
        | _,_ => throw "contract changed"
      same.mapError fun e => s!"conflicting definitions of {t.identity} — {e}"
    else seen := (t.identity,t) :: seen

def Instance.describe (i : Instance) : List String :=
  let bindings := i.mapping.sorts ++ i.mapping.inputs
  let exports := i.rules.relations.map fun r => "  defines " ++ r.name ++ "(" ++ Text.rolesText r.roles ++ ")"
  let checks := (i.contract.getD {}).relations.filterMap fun r =>
    if r.clauses.isEmpty then none else some ("  checks " ++ r.name)
  let describe := fun (k,v) => s!"  {k} → {v}" ++
    match i.mapping.fields.lookup k with
    | some fields => " fields " ++ String.intercalate " " (fields.map fun (x,y) => x ++ ":" ++ y)
    | none => ""
  [i.description] ++ bindings.map describe ++ exports ++ checks

def words (raw : String) : List String :=
  ((raw.takeWhile (· != '#')).toString.split Char.isWhitespace).toList.map (·.toString) |>.filter (!·.isEmpty)

def load (path : System.FilePath) : IO Template := do
  let dir := path.parent.getD "."
  let mut fields : List (String × List String) := []
  for (line,n) in (← IO.FS.readFile path).splitOn "\n" |>.zipIdx do
    let key :: args := words line | continue
    unless ["concept","sorts","rules","contract","terms"].contains key && !args.isEmpty &&
        (["sorts","terms"].contains key || args.length == 1) do
      throw (IO.userError s!"{path}:{n+1} — malformed library field {key}")
    if (fields.lookup key).isSome then throw (IO.userError s!"{path}:{n+1} — duplicate {key}")
    fields := (key,args) :: fields
  let some [identity] := fields.lookup "concept" | throw (IO.userError s!"{path} — missing concept")
  let some [file] := fields.lookup "rules" | throw (IO.userError s!"{path} — missing rules")
  let read := fun (parse : String → Except String Book) (f : String) => do
    match parse (← IO.FS.readFile (dir / f)) with
    | .ok b => pure b
    | .error e => throw (IO.userError s!"{dir / f} — {e}")
  let contract ← ((fields.lookup "contract").bind List.head?).mapM (read (Text.readContract ·))
  let terms := ((fields.lookup "terms").getD []).map fun (f : String) => dir / f
  return ⟨identity,(fields.lookup "sorts").getD [],← read (Text.read ·) file,contract,terms⟩

end Law.Library
