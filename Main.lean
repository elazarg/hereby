import Law
import LawCLI.Snapshot
import Law.Output
import Law.Explore
import LawSearch
import LawSearch.CLI

open Law Law.CLI

private def binding (xs : List (String × String)) :=
  String.intercalate ", " (xs.map fun (k,v) => k ++ "=" ++ v)

private partial def inquiryText (indent : String) : Choice.Inquiry → List String
  | .act actions => [s!"{indent}choose from {actions}"]
  | .ask name branches =>
    [s!"{indent}ask {name}"] ++ branches.flatMap fun (signal,child) =>
      s!"{indent}  true tuples {signal}" :: inquiryText (indent ++ "    ") child

private partial def inquiryJson : Choice.Inquiry → Lean.Json
  | .act actions => Lean.Json.mkObj [("actions", Lean.toJson (actions.map Atom.text))]
  | .ask name branches =>
    let replies := branches.map fun (signal,child) =>
      Lean.Json.mkObj [("signal", Lean.toJson (signal.map Atom.text)),("then",inquiryJson child)]
    Lean.Json.mkObj [("ask",Lean.toJson name),("branches",Lean.toJson replies)]

private def query (m : Model) (args : List String) : Except String (List String) := do
  match args with
  | ["check"] => return [s!"{m.outputs.length} tuples, {m.grounds.length} clause applications"]
  | ["possible","--json"] => return [← Serialization.text (Output.decisionJson (← m.possible))]
  | ["possible"] => return [(← m.possible).render]
  | ["run"] => m.outputs.mapM fun a => do
    return s!"{a}  {(← m.ask a).render}"
  | "ask" :: q :: flags => do
    if flags.length % 2 == 1 && flags.getLast? == some "--full-json" then
      return [← Serialization.text (Output.answerJson (← m.answer (← Text.atom q) (← options flags.dropLast)))]
    let json := flags.length % 2 == 1 && flags.getLast? == some "--json"
    let d ← m.ask (← Text.atom q) (← options (if json then flags.dropLast else flags))
    return [← if json then Serialization.text (Output.decisionJson d) else pure d.render]
  | "why" :: q :: flags => do
    let a ← Text.atom q
    let json := flags.length % 2 == 1 && flags.getLast? == some "--json"
    let o ← options (if json then flags.dropLast else flags)
    unless o.hide.isEmpty && o.someOf.isEmpty do throw "why shows the grounds before quantification"
    let answer ← m.answer a o
    let hits ← m.why a o
    if json then return [← Serialization.text (Output.answerJson answer (some hits))]
    let rows := hits.filterMap fun (g,d) =>
      if d == .result false then none else
        let extra := if g.witnesses.isEmpty then "" else " [" ++ binding g.witnesses ++ "]"
        some s!"  {g.label}{extra}  {d.render}"
    return s!"{a}  {answer.condition.render}" :: rows
  | "plan" :: action :: reports => do
    let p ← Choice.prepare m action reports
    let rows := p.plan
    let ok := rows.all (!·.actions.isEmpty)
    let header := if ok then "policy exists" else "no policy"
    let fields := if reports.isEmpty then "no reports" else String.intercalate ", " reports
    let body := rows.flatMap fun row =>
      let signal := if reports.isEmpty then "all cases" else s!"true tuples {row.signal}"
      if row.actions.isEmpty then
        s!"  {signal} → blocked" :: row.obstruction.map fun c =>
          let facts := binding (p.parameters.map fun k => (toString k,toString (c.facts.contains k)))
          s!"    [{facts}] allows {c.good}"
      else [s!"  {signal} → {row.actions}"]
    return s!"{header} ({fields})" :: body
  | "inquire" :: action :: names => do
    let json := names.getLast? == some "--json"
    let p ← Choice.prepare m action (if json then names.dropLast else names)
    let some (depth,tree) ← p.inquire | return [if json then "null" else "no policy"]
    if json then
      return [← Serialization.text (Lean.Json.mkObj [("maxRequests",Lean.toJson depth),("tree",inquiryJson tree)])]
    let unit := if depth == 1 then "request" else "requests"
    return s!"minimum worst case {depth} {unit}" :: inquiryText "" tree
  | "reports" :: action :: names => do
    let json := names.getLast? == some "--json"
    let names := if json then names.dropLast else names
    let p ← Choice.prepare m action names
    let d ← p.disclosures names
    return [← if json then Serialization.text (Output.tree (fun k => ("report",Lean.toJson k)) d) else pure d.render]
  | _ => throw usage

private def compareBooks (pair : Review.Pair) (a : Atom) : Except String (List String) := do
  let (m,n) := (pair.left,pair.right)
  let d ← m.distinguish n a
  let record ← Review.domains m n
  let scope := if record.lost == .result false && record.gained == .result false then [] else
    [s!"shared records only · lost {record.lost.render} · gained {record.gained.render}"]
  let scope := pair.binding.findings.map Review.Finding.render ++ scope
  let some w ← Review.replay m n a d | return scope ++ ["agree on " ++ toString a]
  let setup := binding (w.settings.map fun (k,v) => (toString k, toString v))
  return scope ++ [s!"disagree when {d.render}", s!"[{setup}] gives {w.before} vs {w.after}"]

private def getResult (r : Except String α) : IO α :=
  match r with
  | .ok v => pure v
  | .error e => throw (IO.userError e)

private def vocabulary (file : String) : IO Text.Lexicon := do
  if file == "-" then return {}
  getResult (Text.Lexicon.read (← IO.FS.readFile file))

-- The grammar travels with the CLI. Book vocabularies remain client files.
private def grammar : String := include_str "views/grammar"

private def language (lang terms : String) : IO Prose.Vocabulary := do
  if terms.startsWith "@" && terms.endsWith ".parts" then
    let a ← Compose.load (terms.drop 1).toString
    return ← a.vocabulary lang grammar
  let paths := if ← System.FilePath.pathExists terms then [terms] else terms.splitOn ","
  let tables ← paths.mapM fun (file : String) => do
    getResult (Prose.locatedColumn lang file (← IO.FS.readFile file))
  getResult (Prose.fromColumns lang grammar tables.flatten)

private inductive Reader where
  | notationBook (v : Text.Lexicon)
  | paragraphs (v : Prose.Vocabulary)

private def Reader.parse (r : Reader) (s : String) : Except String Book :=
  match r with
  | .notationBook l => Text.read s l
  | .paragraphs v => v.read s

private def loadSource (read : Reader) (file : String) : IO Compose.Assembly := do
  if file.endsWith ".parts" then
    let .notationBook l := read | throw (IO.userError "a manifest specifies its own readers")
    unless l.words.isEmpty do throw (IO.userError "set the lexicon per part in the manifest")
    return ← Compose.load file
  let book ← getResult ((read.parse (← IO.FS.readFile file)).mapError fun msg => s!"{file} — {msg}")
  return {book}

private def loadBook (read : Reader) (file : String) (build : Book → Except String Model) : IO Model := do
  let b := (← loadSource read file).book
  getResult ((build b).mapError fun msg => s!"{file} — {msg}")

private def requested (args : List String) (b : Book) : Except String Model := do
  match args with
  | "ask" :: q :: _ | "why" :: q :: _ => b.buildFor [← Text.atom q]
  | "possible" :: _ => b.buildFor []
  | "plan" :: names => b.buildRelations names
  | "reports" :: names | "inquire" :: names =>
    b.buildRelations (if names.getLast? == some "--json" then names.dropLast else names)
  | _ => b.build

/-- Decide the output protocol before loading a lexicon or vocabulary.
    A missing reader file belongs to the request's load stage. -/
private def reader (args : List String) : IO Reader × List String :=
  match args with
  | "--lexicon" :: file :: rest =>
    ((Reader.notationBook <$> vocabulary file),rest)
  | "--prose" :: lang :: terms :: rest => (Reader.paragraphs <$> language lang terms,rest)
  | _ => (pure (.notationBook {}),args)

private def readingQuery (read : Reader) (args : List String) : IO Unit := do
  let json := args.getLast? == some "--json"
  let (files,flags) := (if json then args.dropLast else args).span (!·.startsWith "--")
  if files.isEmpty then throw (IO.userError usage)
  let books ← files.mapM (loadSource read)
  match flags,books with
  | [],[a] =>
    if json then Serialization.write (Lean.toJson a.readings)
    else
      if a.readings.isEmpty then IO.println "No reading catalogue attached."
      for t in a.readings do
        let q := t.issue
        IO.println s!"{q.passage.id} · {q.passage.citation} · {q.passage.jurisdiction}"
        IO.println s!"  “{q.passage.excerpt}” · {q.passage.source}"
        IO.println s!"{q.kind} {q.id} · {q.question}"
        for v in q.choices do
          let active := t.variants.find? (·.id == v.id)
          let mode : String := match active with
            | none => "other edition"
            | some x => if x.settings.isEmpty then "fixed" else
              String.intercalate ", " (x.settings.map fun pair => s!"?{pair.1}={pair.2}")
          IO.println s!"  {v.id} · {v.title} [{mode}]"
          IO.println s!"    {v.byWhom} · {v.status} · {v.reference}"
          IO.println s!"    {v.reason}"
          if let some dates := v.effective then IO.println s!"    Effective · {dates}"
          for g in v.grounds do IO.println s!"    § {g}"
  | "--on" :: atom :: rest,_ =>
    let mut issues := #[]
    let mut tail := rest
    while !tail.isEmpty do
      let "--issue" :: id :: more := tail | throw (IO.userError usage)
      issues := issues.push id
      tail := more
    let report ← getResult (Readings.compare books (← getResult (Text.atom atom)) issues.toList)
    if json then Serialization.write (Output.readingsJson report)
    else for line in report.lines do IO.println line
  | _,_ => throw (IO.userError usage)

def main (args : List String) : IO UInt32 := do
  try
    if args == ["--help"] then IO.println usage; return 0
    let (input,args) := reader args
    let parsed ← input.toBaseIO
    let getReader : IO Reader := match parsed with
      | .ok r => pure r
      | .error e => throw e
    let load := fun file => do loadSource (← getReader) file
    if args.head?.any (["--solver","--scopes"].contains ·) then
      throw (IO.userError "solver and scope options require --backend sat")
    if let "--backend" :: _ := args then
      let (backend,args) ← Scale.select args
      return ← Scale.check backend load args
    if args.head?.any (["verify","forget","preserve"].contains ·) then
      return ← Scale.check .reference load args
    if let "snapshot" :: rest := args then return ← snapshot load rest
    let read ← getReader
    if let "readings" :: flags := args then
      readingQuery read flags
      return 0
    if let cmd :: file :: lang :: terms :: flags := args then
      if cmd == "publish" || cmd == "inspect" then
        let style ← match flags with
          | [] => pure ({} : Prose.Style)
          | ["--style",name] => getResult (Prose.Style.select name)
          | ["--styles"] => if cmd == "inspect" then pure {} else throw (IO.userError usage)
          | _ => throw (IO.userError usage)
        let assembly ← loadSource read file
        let v ← if terms == "@" then
            assembly.vocabulary lang grammar
          else language lang terms
        let v := {v with style}
        let book := assembly.book
        let (page,blocks) ← getResult (v.inspect book)
        if cmd == "publish" then IO.print page
        else
          let source ← getResult (Text.sourceLines book)
          let signatures := book.inputs.map (fun i => ("input." ++ i.name,i.roles)) ++
            book.relations.zipIdx.map (fun (r,i) => (s!"r{i}.head",r.roles))
          let refs := book.relations.map fun r => (r.name,r.references)
          let concepts := assembly.instances.map fun i =>
            let tests := (i.contract.getD {}).relations.filter (!·.clauses.isEmpty)
            Lean.Json.mkObj [("identity",Lean.toJson i.template.identity),
              ("name",Lean.toJson i.mapping.aliasName),("sorts",Lean.toJson i.mapping.sorts),
              ("inputs",Lean.toJson i.mapping.inputs),("context",Lean.toJson i.context),("exports",Lean.toJson (i.rules.relations.map Relation.name)),
              ("properties",Lean.toJson (tests.map Relation.name))]
          let variants ← if flags == ["--styles"] then getResult (v.variants book blocks) else pure []
          Serialization.write (Lean.Json.mkObj [("page",Lean.toJson page),("blocks",Lean.toJson blocks),
            ("language",Lean.toJson lang),("style",Lean.toJson style),("variants",Lean.toJson variants),
            ("dictionary",Lean.toJson v.sources),("readings",Lean.toJson assembly.readings),
            ("contracts",Lean.toJson (assembly.contracts.map Prod.fst)),
            ("concepts",Lean.toJson concepts),("references",Lean.toJson refs),
            ("signatures",Lean.toJson signatures),("source",Lean.toJson source),("origins",Lean.toJson assembly.origins)])
        return 0
    if let "estimate" :: file :: rest := args then
      let b ← getResult (← loadSource read file).book.elaborate
      let q ← match rest with
        | [] => pure none
        | [term] => do
          let q ← getResult (Text.measure term)
          discard <| getResult (b.measure q)
          pure (some q)
        | _ => throw (IO.userError usage)
      let growth ← getResult (Evaluation.text (b.estimate q))
      IO.println growth.render
      discard <| getResult (Evaluation.text (b.preflight q))
      return 0
    if let "types" :: file :: rest := args then
      let b ← getResult (← loadSource read file).book.elaborate
      match rest with
      | [] => IO.print (← getResult (Text.write b.contract))
      | [term] =>
        let q ← getResult (Text.measure term)
        IO.println (← getResult (b.measure q)).render
      | _ => throw (IO.userError usage)
      return 0
    if let "concepts" :: first :: rest := args then
      let books ← (first :: rest).mapM (loadSource read)
      getResult (Library.checkIdentities (books.flatMap (·.instances)))
      for (file,a) in (first :: rest).zip books do
        IO.println file
        if a.instances.isEmpty then IO.println "  no named concepts"
        for i in a.instances do
          for line in i.describe do IO.println ("  " ++ line)
      return 0
    if let "value" :: file :: term :: flags := args then
      let b := (← loadSource read file).book
      let q ← getResult (Text.measure term)
      let (flags,destination) := match flags.reverse with
        | name :: "--into" :: rest => (rest.reverse, some name)
        | _ => (flags,none)
      let values ← getResult (b.value q (← getResult (options flags)))
      let mut missing := false
      let allowed ← destination.mapM fun name => do
        let actual ← getResult (b.inferQuantity [] q)
        let wanted ← getResult (b.measureOf name)
        unless actual.comparable wanted do
          throw (IO.userError s!"cannot put {actual.render} in {name} ({wanted.render})")
        getResult (b.domain name)
      for (n,d) in values do
        let outside := allowed.any (!·.contains (toString n))
        if outside then missing := true
        let mark := if outside then "  outside " ++ destination.getD "" else ""
        IO.println s!"{n}  {d.render}{mark}"
      return if missing then 2 else 0
    if let ["explore", file] := args then
      let a ← loadSource read file
      let program ← getResult (Explore.ofBook a.book)
      Serialization.write (program.setObjVal! "readings" (Lean.toJson a.readings))
      return 0
    if let "audit" :: file :: rest := args then
      let json := rest.getLast? == some "--json"
      let root ← match (if json then rest.dropLast else rest) with
        | [] => pure none
        | [name] => pure (some name)
        | _ => throw (IO.userError usage)
      let result ← getResult (Evidence.audit (← loadSource read file).book root)
      if json then Serialization.write (Lean.toJson result) else IO.println result.render
      return 0
    if let "reopen" :: file :: target :: rest := args then
      let json := rest.getLast? == some "--json"
      let cells ← getResult ((if json then rest.dropLast else rest).mapM Text.atom)
      let r ← getResult (Evidence.reopen (← loadSource read file).book (← getResult (Text.atom target)) cells)
      if json then Serialization.write (Output.reviewJson r)
      else
        for row in r.results do IO.println s!"{row.target}  {row.before.render} → {row.after.render}"
        IO.println (Output.reviewText r)
      return 0
    if let ["source",file] := args then
      IO.print (← getResult (Text.write (← loadSource read file).book))
      return 0
    if let ["trace",file,name] := args then
      for line in ← getResult ((← loadSource read file).trace name) do IO.println line
      return 0
    if let ["transcribe",file,dest] := args then
      if file.endsWith ".parts" then throw (IO.userError "use source to expand a manifest first")
      let src ← IO.FS.readFile file
      let .notationBook l := read
        | throw (IO.userError "use source or publish for a prose document")
      let (b,s) ← getResult (Text.transcribe src l (← vocabulary dest))
      discard <| getResult b.build
      IO.print s
      return 0
    if let cmd :: file :: other :: q :: flags := args then
      if ["review","domains","distinguish"].contains cmd then
        let json := flags.getLast? == some "--json"
        let policy ← getResult (comparisonOptions (if json then flags.dropLast else flags))
        let l ← loadSource read file
        let r ← loadSource read other
        if cmd == "domains" then
          let (_,report) ← getResult (Evaluation.text (Review.admissionChecked l r q policy))
          if json then Serialization.write (Output.admissionJson report) else IO.println (Output.admissionText report)
        else if cmd == "review" then
          let report ← getResult (Review.ofBooks l r q policy)
          if json then Serialization.write (Output.reviewJson report) else IO.println (Output.reviewText report)
        else
          let a ← getResult (Text.atom q)
          let pair ← getResult (Review.prepare l r a.name policy (some a))
          if json then Serialization.write (← getResult (Output.comparisonJson pair a))
          else for row in ← getResult (compareBooks pair a) do IO.println row
        return 0
    let cmd :: file :: rest := args | throw (IO.userError usage)
    let m ← loadBook read file (requested (cmd :: rest))
    for row in ← getResult (query m (cmd :: rest)) do IO.println row
    return 0
  catch e =>
    IO.eprintln e
    return 1
