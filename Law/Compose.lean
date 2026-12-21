import Law.Library
import Law.Context
import Law.Readings

/-! A manifest selects ordinary rule fragments and a record. A definition
    can discharge an input only at a named, signature-checked boundary.
    Evaluation and publication both use the resulting ordinary book. -/
namespace Law

namespace Compose

inductive Layer where
  | book | library | interpretation | record | imported
  deriving DecidableEq

instance : ToString Layer where
  toString
    | .book => "book"
    | .library | .imported => "library"
    | .interpretation => "interpretation"
    | .record => "record"

structure Part where
  layer : Layer
  file : String
  body : Book

/-- Allowed leading arguments on calls from another part. The first
    exposure for a part closes its set of external entry points. -/
structure Exposure where
  name : String
  values : List String
  deriving DecidableEq

def Exposure.text (e : Exposure) := s!"expose {e.name} at {String.intercalate " " e.values}"

structure Assembly where
  book : Book
  -- Keys for relations, types and assumptions match the compact source printer.
  origins : List (String × String) := []
  instances : List Library.Instance := []
  contracts : List (String × Book) := []
  terms : List System.FilePath := []
  readings : List Readings.Topic := []
  exposures : List Exposure := []

private def checkPart (part : Part) : Except String Unit := do
  let b := part.body
  let declared := b.relations.map Relation.name ++ b.inputs.map Input.name
  unless declared.Nodup do throw "duplicate declaration in one part"
  unless (b.sorts.map Prod.fst).Nodup do throw "duplicate sort annotation"
  unless (b.categories.map Prod.fst).Nodup do throw "duplicate predicate category"
  for (name,_) in b.categories do
    unless declared.contains name do throw s!"unknown predicate category target {name}"
  match part.layer with
  | .record =>
    unless declared.isEmpty && b.sorts.isEmpty && b.categories.isEmpty do throw "a record may supply domains, evidence and assumptions only"
  | .library =>
    unless b.evidence.isEmpty && b.assumptions.isEmpty do
      throw "a library cannot supply facts or restrict the record"
    for r in b.relations do
      for name in r.references do
        unless declared.contains name do throw s!"{r.name} needs an explicit input for {name}"
  | .interpretation =>
    unless b.evidence.isEmpty do throw "put observations in the record"
  | .book | .imported => pure ()

/-- A single namespace and one explicit supply per refined input.
    No file wins by load order. Local roles never cross a clause boundary. -/
def assemble (parts : List Part) (supply : List String) (extend : List String := []) :
    Except String Assembly := do
  unless extend.Nodup do throw "repeated extension"
  let mut extra := []
  unless supply.Nodup do throw "repeated supply"
  let mut b : Book := {}
  let mut origins := #[]
  let mut supplied := []
  for part in parts do
    checkPart part |>.mapError fun msg => s!"{part.file} — {msg}"
    let origin := s!"{part.layer} · {part.file}"
    let mut d := part.body
    let mut sorts := b.sorts
    for (name,spec) in d.sorts do
      if let some other := b.sorts.lookup name then
        unless other.normal == spec.normal do throw s!"conflicting sort annotations for {name}"
      else sorts := sorts ++ [(name,spec)]
      let id := (if spec matches .role _ then "type." else "sort.") ++ name
      origins := origins.push (id,origin)
    for (name,_) in d.categories do origins := origins.push ("category." ++ name,origin)
    for (name,_) in d.domains do origins := origins.push ("type." ++ name,origin)
    if part.layer == .record then
      let (add,own) := d.domains.partition fun (name,_) => extend.contains name
      extra := extra ++ add
      d := {d with domains := own}
    for i in d.inputs do
      if supply.contains i.name then
        supplied := (i.name,origin) :: supplied
      else
        origins := origins.push ("input." ++ i.name,origin)
    for name in (d.evidence.map (·.1.name)).eraseDups do
      origins := origins.push ("fact." ++ name,origin)
    for i in [:d.relations.length] do origins := origins.push (s!"r{b.relations.length+i}",origin)
    for i in [:d.assumptions.length] do origins := origins.push (s!"a{b.assumptions.length+i}",origin)
    b := {domains := b.domains ++ d.domains, inputs := b.inputs ++ d.inputs,
          sorts, categories := b.categories ++ d.categories,
          relations := b.relations ++ d.relations, evidence := d.evidence ++ b.evidence,
          assumptions := b.assumptions ++ d.assumptions}
  unless (b.domains.map Prod.fst).Nodup do throw "duplicate domain in assembly"
  unless (extra.map Prod.fst).Nodup do throw "duplicate extension in records"
  for name in extend do
    let some values := extra.lookup name | throw s!"missing record values for {name}"
    b ← b.extendDomain name values
  unless (b.inputs.map Input.name).Nodup do throw "duplicate input in assembly"
  unless (b.relations.map Relation.name).Nodup do throw "duplicate definition in assembly"
  unless (b.relations.flatMap (·.clauses.map Clause.label)).Nodup do throw "duplicate clause label in assembly"
  for name in supply do
    let some i := b.inputs.find? (·.name == name) | throw s!"no input to supply for {name}"
    let some (r,index) := b.relations.zipIdx.find? (·.1.name == name) | throw s!"missing definition for {name}"
    let some source := supplied.lookup name | throw s!"missing origin for {name}"
    let some client := parts.find? (fun p => p.body.inputs.contains i) | throw "missing client"
    let some provider := parts.find? (fun p => p.body.relations.any (·.name == name)) | throw "missing provider"
    if let some expected := client.body.categories.lookup name then
      let actual := provider.body.category name
      unless actual == expected do throw s!"category mismatch for {name}, expected {expected}, got {actual}"
    origins := origins.push (s!"supply.r{index}",source)
    unless i.sorts == r.roles.map Prod.snd do throw s!"signature mismatch for {name}"
    for ((field,_),(role,_)) in i.roles.zip r.roles do
      unless field.isEmpty || field == role do
        throw s!"role mismatch for {name}, expected {field}, got {role}"
    if b.evidence.any (·.1.name == name) then throw s!"cannot replace recorded evidence for {name}"
    if b.assumptions.any (·.references.contains name) then
      throw s!"assumptions on {name} must be restated on the underlying inputs"
  let remaining := b.inputs.filter fun i => !supply.contains i.name
  for i in remaining do
    if b.relations.any (·.name == i.name) then throw s!"explicit supply required for {i.name}"
  return {book := {b with inputs := remaining, categories := b.categories.eraseDups}, origins := origins.toList}

private def layer (word : String) : Except String Layer := do
  match word with
  | "book" => return .book
  | "library" => return .library
  | "interpretation" => return .interpretation
  | "record" => return .record
  | _ => throw s!"unknown part kind {word}"

private def checked (file : String) (result : Except String α) : IO α := do
  match result with
  | .ok x => return x
  | .error e => throw (IO.userError s!"{file} — {e}")

private def contextRoles (words : List String) : Except String Binding := do
  if words.isEmpty then return []
  let "within" :: args := words | throw "expected within followed by role:Type"
  if args.isEmpty then throw "expected at least one context role"
  args.mapM fun arg => do
    let [x,t] := arg.splitOn ":" | throw s!"expected role:Type, got {arg}"
    if x.isEmpty || t.isEmpty || arg.toList.any (fun c => "(),=<>+*@\"".contains c) then
      throw s!"invalid context binding {arg}"
    return (x,t)

private def contextOptions (words : List String) : Except String (Binding × ContextInputs) := do
  let (roles,rest) := words.span fun w => w != "sharing" && w != "varying"
  let key ← contextRoles roles
  let mode :: names := rest | return (key,.sharing [])
  if key.isEmpty || names.isEmpty then
    throw s!"{mode} requires a context and a list of input names"
  return (key,if mode == "sharing" then .sharing names else .varying names)

private structure PartOptions where
  scope : Option String := none
  lexicon : Option String := none
  rest : List String := []

private def partOptions (words : List String) (opts : PartOptions := {}) :
    Except String PartOptions := do
  match words with
  | "as" :: name :: more =>
    if opts.scope.isSome then throw "repeated part name"
    unless Library.validAlias name do throw s!"invalid part name {name}"
    partOptions more {opts with scope := some name}
  | "lexicon" :: file :: more =>
    if opts.lexicon.isSome then throw "repeated lexicon"
    partOptions more {opts with lexicon := some file}
  | ["as"] => throw "expected a part name after as"
  | ["lexicon"] => throw "expected a file after lexicon"
  | rest => return {opts with rest}

private structure Fragment where
  part : Part
  scope : Option String
  context : Binding
  policy : ContextInputs
  location : String

private def Fragment.name (f : Fragment) (x : String) :=
  match f.scope with
  | none => x
  | some n => n ++ "." ++ x

/-- A domain can be supplied by a record later in the manifest. Its
    implicit unit follows its name, even in another part's annotation. -/
private def declarations (files : List Fragment) : Book.Declarations :=
  if files.all (·.scope.isNone) then ⟨[],[],[]⟩ else
  let domains := files.flatMap fun f => f.part.body.domains.map (Prod.map f.name id)
  let annotations := files.flatMap fun f => f.part.body.sorts.map (f.name ·.1)
  let implicitUnits := ({domains} : Book).annotations.map Prod.fst |>.filter (!annotations.contains ·)
  let preds := files.flatMap fun f =>
    (f.part.body.inputs.map Input.name ++ f.part.body.relations.map Relation.name).map f.name
  ⟨preds,domains.map Prod.fst ++ annotations,implicitUnits⟩

private def Fragment.resolve (decls : Book.Declarations) (f : Fragment) : IO Part := do
  let b := match f.scope with
    | none => f.part.body
    | some n => f.part.body.qualify n decls
  -- Context sorts belong to the outer manifest. Shared inputs are local.
  let shared ← checked f.location (f.policy.shared f.part.body.inputs)
  let body ← checked f.location (b.inContext f.context (shared.map f.name))
  return {f.part with body}

/-- Resolve after reading all parts, so the order of declarations,
    uses and bindings has no significance. Only explicit dependencies
    can cross a library boundary. -/
def withLibraries (parts : List Part) (supply extend : List String)
    (instances : List Library.Instance) (attached : List (String × Book) := []) :
    Except String Assembly := do
  unless (instances.map (·.mapping.aliasName)).Nodup do throw "duplicate instance name"
  Library.checkIdentities instances
  for i in instances do
    let localName := fun (s : String) => s.startsWith (i.mapping.aliasName ++ ".")
    for part in parts do
      let b := part.body
      for name in (b.domains.map Prod.fst ++ b.sorts.map Prod.fst ++ b.relations.map Relation.name) do
        if localName name then throw s!"{part.file} cannot declare {name} inside {i.description}"
      for port in b.inputs do
        if localName port.name && !supply.contains port.name then
          throw s!"{part.file} needs an explicit supply for {port.name} inside {i.description}"
      for r in b.relations do
        for c in r.clauses do
          if localName c.label then throw s!"{part.file} cannot declare a label inside {i.description}"
  let imports := instances.map fun i => Part.mk .imported i.description i.body
  let a ← assemble (parts ++ imports) supply extend
  for i in instances do
    (i.check a.book).mapError fun e => s!"{i.description} — {e}"
  let contracts := (instances.filterMap fun i => i.contract.map (i.description,·)) ++ attached
  -- Check each contract in isolation against the final interface. None
  -- of its relations can supply a fact, guard or test for another.
  if !instances.isEmpty || !attached.isEmpty then
    let checked ← a.book.elaborate
    for (name,spec) in contracts do
      let validate := do
        let c ← checked.prepareContract spec
        discard <| c.combined.elaborate
      validate.mapError fun e => s!"contract for {name} — {e}"
  return {a with instances, contracts}

def Assembly.verify (a : Assembly) : Except String (List (String × Verification)) := do
  if a.contracts.isEmpty then throw "no attached contracts, specify a contract file"
  let b ← a.book.elaborate
  let mut results := #[]
  for (name,spec) in a.contracts do
    let report ← (b.verify spec).mapError fun e => s!"{name} — {e}"
    results := results.push (name,report)
  return results.toList

private structure Request where
  file : String
  aliasName : String
  expected : Option String
  context : Binding
  policy : ContextInputs
  location : String

/-- Check references in the expanded parts, while their boundaries are
    still known. Within the defining part every local call already carries
    the key. Input facts, diagnostic queries and contracts remain visible. -/
private def checkExposures (book : Book) (parts : List (Binding × Part))
    (requests : List (String × Exposure)) : Except String Unit := do
  let mut seen := []
  let mut restricted : Std.HashSet String := {}
  for (loc,e) in requests do
    let some (key,part) := parts.find? fun (_,p) => p.body.relations.any (·.name == e.name)
      | throw s!"{loc} — unknown output {e.name}"
    if key.isEmpty then throw s!"{loc} — {e.name} has no context"
    if seen.contains e then throw s!"{loc} — repeated {e.text}"
    seen := e :: seen
    unless key.length == e.values.length do
      throw s!"{loc} — {e.name} expects context {Text.rolesText key}"
    for (role,sort) in key, v in e.values do
      unless (← book.domain sort).contains v do
        throw s!"{loc} — unknown {role} value {v} for {sort}"
    for r in part.body.relations do restricted := restricted.insert r.name
  for (_,part) in parts do
    let own := Std.HashSet.ofList (part.body.relations.map Relation.name)
    let check := fun (site : String) (a : Call) => do
      if !restricted.contains a.name || own.contains a.name then return
      let allowed := seen.filter (·.name == a.name)
      let here := s!"{part.file} — {site} calls {Text.callText a}"
      if allowed.isEmpty then throw s!"{here}, an unexposed output"
      unless allowed.any (fun e => a.args.take e.values.length == e.values.map Term.value) do
        throw s!"{here}, expected a literal context from {String.intercalate " or " (allowed.map Exposure.text)}"
    for r in part.body.relations do
      if let some a := r.coverage then check s!"coverage of {r.name}" a
      for c in r.clauses do c.body.checkCalls (check c.label)
    for (p,n) in part.body.assumptions.zipIdx do p.checkCalls (check s!"assumption {n+1}")

private structure Directive where
  base : Option System.FilePath
  location : String
  words : List String

private def Directive.relative (d : Directive) (file : String) : String :=
  match d.base with
  | none => file
  | some dir => (dir / file).toString

/-- Include directives before resolving any part. Paths retain the declaring
    file's directory. Real paths are used only for detecting cycles. -/
private partial def directives (path : System.FilePath) (base : Option System.FilePath := none)
    (stack : List System.FilePath := []) : IO (Array Directive) := do
  let real ← IO.FS.realPath path
  if stack.contains real then throw (IO.userError s!"{path} — circular manifest inclusion")
  let mut result := #[]
  for (raw,i) in (← IO.FS.readFile path).splitOn "\n" |>.zipIdx do
    let d : Directive := ⟨base,s!"{path}:{i+1}",Library.words raw⟩
    match d.words with
    | [] => continue
    | ["include",file] =>
      let child : System.FilePath := d.relative file
      result := result ++ (← directives (path.parent.getD "." / file) child.parent (real :: stack))
    | "include" :: _ => throw (IO.userError s!"{d.location} — expected include PATH")
    | _ => result := result.push d
  return result

/-- Only the manifest loader reads files. Rule fragments remain ordinary text. -/
def load (path : System.FilePath) : IO Assembly := do
  let dir := path.parent.getD "."
  let mut files : Array Fragment := #[]
  let mut requests : Array Request := #[]
  let mut bindings : Array (String × String × String) := #[]
  let mut fieldMaps : Array (String × String × Binding) := #[]
  let mut terms := #[]
  let mut contracts := #[]
  let mut catalogues := #[]
  let mut supply := #[]
  let mut extend := #[]
  let mut exposures := #[]
  for d in (← directives path) do
    let loc := d.location
    match d.words with
    | "use" :: file :: "as" :: name :: tail =>
      let (expected,rest) := match tail with
        | "expect" :: identity :: more => (some identity,more)
        | _ => (none,tail)
      let (context,policy) ← checked loc (contextOptions rest)
      requests := requests.push ⟨d.relative file,name,expected,context,policy,loc⟩
    | "bind" :: key :: target :: tail =>
      let owner :: param := key.splitOn "." | throw (IO.userError s!"{loc} — expected instance.parameter")
      if owner.isEmpty || param.isEmpty then throw (IO.userError s!"{loc} — expected instance.parameter")
      let name := String.intercalate "." param
      bindings := bindings.push (owner,name,target)
      if !tail.isEmpty then
        let "fields" :: first :: rest := tail
          | throw (IO.userError s!"{loc} — expected fields FORMAL:LOCAL ... in provider order")
        let fields ← (first :: rest).mapM fun word => do
          let [formal,actual] := word.splitOn ":" | throw (IO.userError s!"{loc} — expected FORMAL:LOCAL, got {word}")
          if formal.isEmpty || actual.isEmpty then
            throw (IO.userError s!"{loc} — expected FORMAL:LOCAL, got {word}")
          return (formal,actual)
        fieldMaps := fieldMaps.push (owner,name,fields)
    | "readings" :: file :: args =>
      let data ← checked loc (Lean.Json.parse (← IO.FS.readFile (dir / d.relative file)))
      let issue ← checked loc (Lean.fromJson? data : Except String Readings.Issue)
      catalogues := catalogues.push (loc,issue,args)
    | ["terms",file] => terms := terms.push (dir / d.relative file)
    | ["extend",name] => extend := extend.push name
    | ["supply",name] => supply := supply.push name
    | "expose" :: name :: "at" :: v :: vs => exposures := exposures.push (loc,Exposure.mk name (v :: vs))
    | "expose" :: _ => throw (IO.userError s!"{loc} — expected expose OUTPUT at VALUE ...")
    | kind :: file :: rest =>
      let file := d.relative file
      let opts ← checked loc (partOptions rest)
      let lex ← match opts.lexicon with
        | some f => checked f (Text.Lexicon.read (← IO.FS.readFile (dir / d.relative f)))
        | none => pure ({} : Text.Lexicon)
      if kind == "contract" then
        if opts.scope.isSome || !opts.rest.isEmpty then
          throw (IO.userError s!"{loc} — expected contract PATH [lexicon PATH]")
        let spec ← checked file (Text.readContract (← IO.FS.readFile (dir / file)) lex)
        contracts := contracts.push (file,spec)
        continue
      let category ← checked loc (layer kind)
      let (key,policy) ← checked loc (contextOptions opts.rest)
      if category == .record && !key.isEmpty then throw (IO.userError s!"{loc} — records use explicit keys")
      let body ← checked file (Text.read (← IO.FS.readFile (dir / file)) lex)
      let origin := String.intercalate " " ([file] ++ opts.scope.toList.flatMap (fun n => ["as",n]) ++ opts.rest)
      files := files.push ⟨⟨category,origin,body⟩,opts.scope,key,policy,loc⟩
    | _ => throw (IO.userError s!"{loc} — expected a part file or supply name")
  if files.isEmpty && requests.isEmpty then throw (IO.userError s!"{path} — no parts")
  for (owner,_,_) in bindings do
    unless requests.any (·.aliasName == owner) do throw (IO.userError s!"{path} — unknown instance {owner}")
  let instances ← requests.toList.mapM fun r => do
    if files.any (·.scope == some r.aliasName) then
      throw (IO.userError s!"{r.location} — {r.aliasName} names both a part and a library instance")
    let t ← Library.load (dir / r.file)
    if let some expected := r.expected then
      unless t.identity == expected do throw (IO.userError s!"{r.location} — expected {expected}, got {t.identity}")
    let args := bindings.toList.filterMap fun (name,pair) => if name == r.aliasName then some pair else none
    let fields := fieldMaps.toList.filterMap fun (name,pair) => if name == r.aliasName then some pair else none
    checked r.location (t.useAs r.aliasName args r.context r.policy fields)
  let parts ← files.toList.mapM (Fragment.resolve (declarations files.toList))
  let a ← checked path.toString (withLibraries parts supply.toList extend.toList instances contracts.toList)
  if !exposures.isEmpty then
    let sources := (files.toList.map Fragment.context).zip parts
    let imports := instances.map fun i => (i.context,Part.mk .imported i.description i.body)
    checked path.toString (checkExposures a.book (sources ++ imports) exposures.toList)
  let mut readings := []
  for (loc,issue,args) in catalogues do
    readings ← checked loc (Readings.attach readings a.book issue args)
  return {a with terms := terms.toList, readings, exposures := exposures.toList.map Prod.snd}

/-- Report structural dependencies, including inactive alternatives and
    coverage, without needing a complete scenario or grounding any tuple. -/
def Assembly.trace (a : Assembly) (root : String) : Except String (List String) := do
  let mut todo := [(root,"")]
  let mut seen := []
  let mut lines := #[]
  repeat
    let (name,indent) :: rest := todo | break
    todo := rest
    let (id,signature,refs) ←
      if let some (r,i) := a.book.relations.zipIdx.find? (·.1.name == name) then
        pure (s!"r{i}",s!"{r.name}({Text.rolesText r.roles})",r.references)
      else do
        let some i := a.book.inputs.find? (·.name == name) | throw s!"undeclared relation {name}"
        let mode := match i.mode with
          | .required => "required input"
          | .closed => "closed input"
          | .openRows => "open input"
        pure ("input." ++ name,s!"{Text.inputText i}  {mode}",[])
    let origin := (a.origins.lookup id).map ("  ·  " ++ ·) |>.getD ""
    let visited := seen.contains name
    let records := a.origins.filterMap fun (key,src) =>
      if key == "fact." ++ name then some src else none
    let suffix := if visited then "  ↩" else ""
    lines := lines.push (indent ++ signature ++ origin ++ suffix)
    unless visited do
      for e in a.exposures do
        if e.name == name then lines := lines.push (indent ++ "  " ++ e.text)
      if let some src := a.origins.lookup ("supply." ++ id) then
        lines := lines.push (indent ++ "  supplies input  ·  " ++ src)
      for src in records do lines := lines.push (indent ++ "  rows  ·  " ++ src)
      seen := name :: seen
      todo := (refs.map fun x => (x,indent ++ "  ")) ++ todo
  return lines.toList

end Compose
end Law
