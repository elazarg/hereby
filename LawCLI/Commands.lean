import LawCLI.Documents
import LawCLI.Query
import Law.Evidence
import Law.Explore

/-! Commands on whole assemblies, typed expressions and pairs of books.
    Queries on a selected model go through `ModelQuery`. -/
namespace Law.CLI

private def estimate (read : Reader) (file : String) (rest : List String) : IO Unit := do
  let b ← IO.ofExcept (← loadSource read file).book.elaborate
  let q ← match rest with
    | [] => pure none
    | [term] => do
      let q ← IO.ofExcept (Text.measure term)
      discard <| IO.ofExcept (b.measure q)
      pure (some q)
    | _ => throw (IO.userError usage)
  let growth ← IO.ofExcept (b.estimate q)
  IO.println growth.render
  -- Below one percent of every limit no clause is worth looking at.
  for (clause,share,limit) in (← IO.ofExcept b.largest) do
    if share ≥ 10 then IO.println s!"{share/10}% of the {limit} allowed · {clause}"
  discard <| IO.ofExcept (b.preflight q)

private def types (read : Reader) (file : String) (rest : List String) : IO Unit := do
  let b ← IO.ofExcept (← loadSource read file).book.elaborate
  match rest with
  | [] => IO.print (← IO.ofExcept (Text.write b.contract))
  | [term] =>
    let q ← IO.ofExcept (Text.measure term)
    IO.println (← IO.ofExcept (b.measure q)).render
  | _ => throw (IO.userError usage)

/-- Two anonymous columns of the same client sort can be exchanged
    without a type error. Show the actual provider positions, even
    when the client added a context in front of the formal columns. -/
private def positional (providers : List Signature) (i : Library.Instance) : List String := Id.run do
  let mut notes := #[]
  for (formal,port) in i.template.rules.inputs.zip i.rules.inputs do
    -- Only fully named inputs can have a field permutation.
    if formal.roles.all (!·.1.isEmpty) then continue
    let some actual := providers.find? (·.name == port.name) | continue
    let offset := port.roles.length - formal.roles.length
    let columns := (formal.roles.zip (actual.roles.drop offset)).zipIdx (offset + 1)
    let anonymous := columns.filterMap fun (((field,source),(name,sort)),n) =>
      if field.isEmpty then some (sort,s!"{n} {source} → {if name.isEmpty then "(unnamed)" else name}")
      else none
    for sort in (anonymous.map Prod.fst).eraseDups do
      let fields := anonymous.filterMap fun (s,label) => if s == sort then some label else none
      if fields.length < 2 then continue
      notes := notes.push (s!"  check positions in {formal.name} → {port.name} ({sort}) · " ++
        String.intercalate ", " fields)
  return notes.toList

private def concepts (read : Reader) (files : List String) : IO Unit := do
  let books ← files.mapM (loadSource read)
  IO.ofExcept (Library.checkIdentities (books.flatMap (·.instances)))
  for (file,a) in files.zip books do
    IO.println file
    if a.instances.isEmpty then IO.println "  no named concepts"
    let providers := a.book.signatures
    for i in a.instances do
      for line in i.describe ++ positional providers i do IO.println ("  " ++ line)

private def value (read : Reader) (file term : String) (flags : List String) : IO UInt32 := do
  let b := (← loadSource read file).book
  let q ← IO.ofExcept (Text.measure term)
  let (flags,destination) := match flags.reverse with
    | name :: "--into" :: rest => (rest.reverse, some name)
    | _ => (flags,none)
  let values ← IO.ofExcept (b.value q (← IO.ofExcept (options flags)))
  let mut missing := false
  let allowed ← destination.mapM fun name => do
    let actual ← IO.ofExcept (b.inferQuantity [] q)
    let wanted ← IO.ofExcept (b.measureOf name)
    unless actual.comparable wanted do
      throw (IO.userError s!"cannot put {actual.render} in {name} ({wanted.render})")
    IO.ofExcept (b.domain name)
  for (n,d) in values do
    let outside := allowed.any (!·.contains (toString n))
    if outside then missing := true
    let mark := if outside then "  outside " ++ destination.getD "" else ""
    IO.println s!"{n}  {d.render}{mark}"
  return if missing then 2 else 0

private def audit (read : Reader) (file : String) (rest : List String) : IO Unit := do
  let (rest,json) := splitJson rest
  let root ← match rest with
    | [] => pure none
    | [name] => pure (some name)
    | _ => throw (IO.userError usage)
  let result ← IO.ofExcept (Evidence.audit (← loadSource read file).book root)
  if json then Serialization.write (Lean.toJson result) else IO.println result.render

private def reopen (read : Reader) (file target : String) (rest : List String) : IO Unit := do
  let (rest,json) := splitJson rest
  let cells ← IO.ofExcept (rest.mapM Text.atom)
  let r ← IO.ofExcept (Evidence.reopen (← loadSource read file).book (← IO.ofExcept (Text.atom target)) cells)
  if json then Serialization.write (Output.reviewJson r)
  else
    for row in r.results do IO.println s!"{row.target}  {row.before.render} → {row.after.render}"
    IO.println (Output.reviewText r)

private inductive Comparison where
  | domains | review | distinguish

private def compareBooks (read : Reader) (mode : Comparison) (file other q : String)
    (flags : List String) : IO Unit := do
  let (flags,json) := pairedJson flags
  let policy ← IO.ofExcept (comparisonOptions flags)
  let l ← loadSource read file
  let r ← loadSource read other
  match mode with
  | .domains =>
    let (_,report) ← IO.ofExcept (Review.admissionChecked l r q policy)
    if json then Serialization.write (Output.admissionJson report) else IO.println (Output.admissionText report)
  | .review =>
    let report ← IO.ofExcept (Review.ofBooks l r q policy)
    if json then Serialization.write (Output.reviewJson report) else IO.println (Output.reviewText report)
  | .distinguish =>
    let a ← IO.ofExcept (Text.atom q)
    let pair ← IO.ofExcept (Review.prepare l r a.name policy (some a))
    if json then Serialization.write (← IO.ofExcept (Output.comparisonJson pair a))
    else for row in ← IO.ofExcept (Render.comparison pair a) do IO.println row

def command (read : Reader) (args : List String) : IO UInt32 := do
  match args with
  | "readings" :: flags => readingQuery read flags
  | "publish" :: file :: lang :: terms :: flags => project read file lang terms flags false
  | "inspect" :: file :: lang :: terms :: flags => project read file lang terms flags true
  | "estimate" :: file :: rest => estimate read file rest
  | "types" :: file :: rest => types read file rest
  | "concepts" :: first :: rest => concepts read (first :: rest)
  | "value" :: file :: term :: flags => return ← value read file term flags
  | ["explore",file] =>
    let a ← loadSource read file
    let program ← IO.ofExcept (Explore.ofBook a.book)
    Serialization.write (program.setObjVal! "readings" (Lean.toJson a.readings))
  | "audit" :: file :: rest => audit read file rest
  | "reopen" :: file :: target :: rest => reopen read file target rest
  | ["structure",file] => Serialization.write (← IO.ofExcept (Structure.document (← loadSource read file).book))
  | ["structure",file,"--origins"] =>
    let a ← loadSource read file
    Serialization.write (← IO.ofExcept do Structure.document a.book (← Structure.origins a))
  | ["source",file] => IO.print (← IO.ofExcept (Text.write (← loadSource read file).book))
  | ["trace",file,name] =>
    for line in ← IO.ofExcept ((← loadSource read file).trace name) do IO.println line
  | ["transcribe",file,dest] => transcribe read file dest
  | "domains" :: l :: r :: q :: flags => compareBooks read .domains l r q flags
  | "review" :: l :: r :: q :: flags => compareBooks read .review l r q flags
  | "distinguish" :: l :: r :: q :: flags => compareBooks read .distinguish l r q flags
  | cmd :: file :: rest => modelQuery read file (cmd :: rest)
  | _ => throw (IO.userError usage)
  return 0

end Law.CLI
