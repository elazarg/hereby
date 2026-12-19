import Law
import Law.Output
import Law.Explore

open Law

private def usage := "law [--lexicon FILE | --prose LANGUAGE TERMS] COMMAND ...
law publish BOOK LANGUAGE TERMS [--style STYLE]
law inspect BOOK LANGUAGE TERMS [--style STYLE | --styles]
STYLE = explicit, direct, compact or a comma-separated subset of negatives,headings,coordination
law source BOOK
law explore BOOK
law readings BOOK [--json]
law readings BOOK [BOOK ...] --on 'result(args)' [--issue ID ...] [--json]
law trace BOOK RELATION
law audit BOOK [RELATION] [--json]
law reopen BOOK 'result(args)' 'input(args)' ... [--json]
law forget BOOK RESULT INPUT.ROLE ... [--json]
law transcribe BOOK LEXICON
law check BOOK
law types BOOK ['quantity']
law concepts BOOK [BOOK ...]
law verify BOOK [CONTRACT]
law possible BOOK [--json]
law run BOOK
law ask BOOK 'result(args)' [--all finding | --some finding] [--vary label] [--without label] [--json | --full-json]
law value BOOK 'quantity' [--vary label] [--without label] [--into TYPE]
law why BOOK 'result(args)' [--vary label] [--without label] [--json]
law plan BOOK actions [report ...]
law reports BOOK actions [report ...] [--json]
law inquire BOOK actions [report ...] [--json]
law distinguish BOOK OTHER 'result(args)' [--json]
law review BOOK OTHER relation [--json]
law snapshot (ask BOOK 'result(args)' OPTIONS | why BOOK 'result(args)' OPTIONS | review BOOK OTHER relation)"

private def options : List String → Except String Law.Options
  | [] => return {}
  | flag :: name :: rest => do
    let o ← options rest
    match flag with
    | "--all" => return {o with hide := name :: o.hide}
    | "--some" => return {o with someOf := name :: o.someOf}
    | "--vary" => return {o with vary := name :: o.vary}
    | "--without" => return {o with repeal := name :: o.repeal}
    | _ => throw usage
  | _ => throw usage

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
  | ["possible","--json"] => return [(Output.decisionJson (← m.possible)).compress]
  | ["possible"] => return [(← m.possible).render]
  | ["run"] => m.outputs.mapM fun a => do
    return s!"{a}  {(← m.ask a).render}"
  | "ask" :: q :: flags => do
    if flags.length % 2 == 1 && flags.getLast? == some "--full-json" then
      return [(Output.answerJson (← m.answer (← Text.atom q) (← options flags.dropLast))).compress]
    let json := flags.length % 2 == 1 && flags.getLast? == some "--json"
    let d ← m.ask (← Text.atom q) (← options (if json then flags.dropLast else flags))
    return [if json then (Output.decisionJson d).compress else d.render]
  | "why" :: q :: flags => do
    let a ← Text.atom q
    let json := flags.length % 2 == 1 && flags.getLast? == some "--json"
    let o ← options (if json then flags.dropLast else flags)
    unless o.hide.isEmpty && o.someOf.isEmpty do throw "why shows the grounds before quantification"
    let answer ← m.answer a o
    let hits ← m.why a o
    if json then return [(Output.answerJson answer (some hits)).compress]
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
      return [(Lean.Json.mkObj [("maxRequests",Lean.toJson depth),("tree",inquiryJson tree)]).compress]
    let unit := if depth == 1 then "request" else "requests"
    return s!"minimum worst case {depth} {unit}" :: inquiryText "" tree
  | "reports" :: action :: names => do
    let json := names.getLast? == some "--json"
    let names := if json then names.dropLast else names
    let p ← Choice.prepare m action names
    let d ← p.disclosures names
    return [if json then (Output.tree (fun k => ("report",Lean.toJson k)) d).compress else d.render]
  | _ => throw usage

private def compareBooks (m n : Model) (a : Atom) : Except String (List String) := do
  let d ← m.distinguish n a
  let record ← Review.domains m n
  let scope := if record.lost == .result false && record.gained == .result false then [] else
    [s!"shared records only · lost {record.lost.render} · gained {record.gained.render}"]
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

private def reader (args : List String) : IO (Reader × List String) := do
  match args with
  | "--lexicon" :: file :: rest =>
    return (.notationBook (← vocabulary file),rest)
  | "--prose" :: lang :: terms :: rest => return (.paragraphs (← language lang terms),rest)
  | _ => return (.notationBook {},args)

/-- A snapshot retains the executable revision, including the original
    findings and assumptions. No file lookup is needed to read the record. -/
private def revision (a : Compose.Assembly) (m : Model) : Except String Lean.Json := do
  let b ← a.book.elaborate
  return Lean.Json.mkObj [("source", Lean.toJson (← Text.write a.book)),
    ("program",(← Explore.ofModel a.book m).setObjVal! "provisions" (Lean.toJson m.provisions)),
    ("interface",Lean.toJson (← Text.write b.contract)),
    ("libraries",Lean.toJson (a.instances.map Library.Instance.description))]

-- Only recognize the evaluator's own diagnostic shapes. Arbitrary clause
-- text or a path ending in these words is still an input error.
private def snapshotStatus (message : String) : String := Id.run do
  if message == "no admissible world" || message == "assumptions — no admissible world" then return "inconsistent"
  let msg := match message.splitOn " — " with
    | [context,detail] =>
      if context == "assumptions" || (context.endsWith ")" && context.contains "(" &&
          !context.startsWith "unknown ") then detail else message
    | _ => message
  let count := match msg.splitOn " " with
    | ["query","needs",n,"Boolean","parameters,","enumeration","limit","is",limit]
    | ["across","needs",n,"parameters,","enumeration","limit","is",limit]
    | ["replay","needs",n,"parameters,","enumeration","limit","is",limit]
    | ["comparison","needs",n,"parameters,","enumeration","limit","is",limit] =>
      if limit == toString Decision.maxParameters then n.toNat? else none
    | _ => none
  return if count.any (· > Decision.maxParameters) then "limit" else "invalid"

/-- Independent replay enumerates the joint inputs of each tuple and
    all its applications, even if the reduced answers are identical. -/
private def checkReplay (m n : Model) (report : Review.Report) : Except String Unit := do
  let inputs := fun (book : Model) (a : Atom) =>
    book.parameters (.cell a :: book.grounds.filterMap fun g =>
      if g.head == a then some (.ground g) else none)
  for r in report.results do
    let count := (inputs m r.target ++ inputs n r.target).eraseDups.length
    if count > Decision.maxParameters then
      throw s!"{r.target} — replay needs {count} parameters, enumeration limit is {Decision.maxParameters}"

private def snapshot (read : Reader) (args : List String) : IO UInt32 := do
  let header := [("format",Lean.toJson "law.snapshot/1"),("operation",Lean.toJson args.head?)]
  try
    let (books, result) ← match args with
      | ["review",file,other,name] => do
        let l ← loadSource read file
        let r ← loadSource read other
        let (m,n) ← getResult (Review.models l r name)
        let report ← getResult (Review.review m n name)
        getResult (checkReplay m n report)
        pure ([(l,m),(r,n)],Output.reviewJson report)
      | op :: file :: q :: flags => do
        unless op == "ask" || op == "why" do throw (IO.userError usage)
        let a ← loadSource read file
        let o ← getResult (options flags)
        let target ← getResult (Text.atom q)
        let m ← getResult (a.book.buildFor [target])
        let answer ← getResult (m.answer target o)
        if op == "why" && !(o.hide.isEmpty && o.someOf.isEmpty) then
          throw (IO.userError "why shows the grounds before quantification")
        let grounds ← if op == "why" then some <$> getResult (m.why target o) else pure none
        pure ([(a,m)],Output.answerJson answer grounds)
      | _ => throw (IO.userError usage)
    let sources ← getResult (books.mapM (fun (a,m) => revision a m))
    IO.println (Lean.Json.mkObj (header ++ [("status",Lean.toJson "ok"),
      ("books",Lean.toJson sources),("result",result)])).compress
    return 0
  catch e =>
    let message := e.toString
    IO.println (Lean.Json.mkObj (header ++ [("status",Lean.toJson (snapshotStatus message)),
      ("diagnostic",Lean.toJson message)])).compress
    return 1

private def readingQuery (read : Reader) (args : List String) : IO Unit := do
  let json := args.getLast? == some "--json"
  let (files,flags) := (if json then args.dropLast else args).span (!·.startsWith "--")
  if files.isEmpty then throw (IO.userError usage)
  let books ← files.mapM (loadSource read)
  match flags,books with
  | [],[a] =>
    if json then IO.println (Lean.toJson a.readings).compress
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
    if json then IO.println (Output.readingsJson report).compress
    else for line in report.lines do IO.println line
  | _,_ => throw (IO.userError usage)

def main (args : List String) : IO UInt32 := do
  try
    if args == ["--help"] then IO.println usage; return 0
    let (read,args) ← reader args
    if let "snapshot" :: rest := args then return ← snapshot read rest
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
          IO.println (Lean.Json.mkObj [("page",Lean.toJson page),("blocks",Lean.toJson blocks),
            ("language",Lean.toJson lang),("style",Lean.toJson style),("variants",Lean.toJson variants),
            ("dictionary",Lean.toJson v.sources),("readings",Lean.toJson assembly.readings),
            ("contracts",Lean.toJson (assembly.contracts.map Prod.fst)),
            ("concepts",Lean.toJson concepts),("references",Lean.toJson refs),
            ("signatures",Lean.toJson signatures),("source",Lean.toJson source),("origins",Lean.toJson assembly.origins)]).compress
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
    if let ["verify",file] := args then
      let results ← getResult (← loadSource read file).verify
      for (name,result) in results do
        IO.println name
        for line in result.lines do IO.println ("  " ++ line)
      return if results.all (·.2.passed) then 0 else 2
    if let ["verify",file,spec] := args then
      let b ← getResult (← loadSource read file).book.elaborate
      let contract ← getResult (Text.read (← IO.FS.readFile spec))
      let result ← getResult (b.verify contract)
      for line in result.lines do IO.println line
      return if result.passed then 0 else 2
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
      IO.println (program.setObjVal! "readings" (Lean.toJson a.readings)).compress
      return 0
    if let "audit" :: file :: rest := args then
      let json := rest.getLast? == some "--json"
      let root ← match (if json then rest.dropLast else rest) with
        | [] => pure none
        | [name] => pure (some name)
        | _ => throw (IO.userError usage)
      let result ← getResult (Evidence.audit (← loadSource read file).book root)
      IO.println (if json then (Lean.toJson result).compress else result.render)
      return 0
    if let "reopen" :: file :: target :: rest := args then
      let json := rest.getLast? == some "--json"
      let cells ← getResult ((if json then rest.dropLast else rest).mapM Text.atom)
      let r ← getResult (Evidence.reopen (← loadSource read file).book (← getResult (Text.atom target)) cells)
      if json then IO.println (Output.reviewJson r).compress
      else
        for row in r.results do IO.println s!"{row.target}  {row.before.render} → {row.after.render}"
        IO.println (Output.reviewText r)
      return 0
    if let ["source",file] := args then
      IO.print (← getResult (Text.write (← loadSource read file).book))
      return 0
    if let "forget" :: file :: result :: columns := args then
      let json := columns.getLast? == some "--json"
      let b := (← loadSource read file).book
      let report ← getResult (Projection.check b result (if json then columns.dropLast else columns))
      IO.println (if json then (Lean.toJson report).compress else report.render)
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
    if let "review" :: file :: other :: name :: flags := args then
      unless flags.isEmpty || flags == ["--json"] do throw (IO.userError usage)
      let r ← getResult (Review.ofBooks (← loadSource read file) (← loadSource read other) name)
      IO.println (if flags.isEmpty then Output.reviewText r else (Output.reviewJson r).compress)
      return 0
    if let "distinguish" :: file :: other :: q :: flags := args then
      unless flags.isEmpty || flags == ["--json"] do throw (IO.userError usage)
      let a ← getResult (Text.atom q)
      let (m,n) ← getResult (Review.forTarget (← loadSource read file) (← loadSource read other) a)
      if flags.isEmpty then
        for row in ← getResult (compareBooks m n a) do IO.println row
      else IO.println (← getResult (Output.comparisonJson m n a)).compress
      return 0
    let cmd :: file :: rest := args | throw (IO.userError usage)
    let m ← loadBook read file (requested (cmd :: rest))
    for row in ← getResult (query m (cmd :: rest)) do IO.println row
    return 0
  catch e =>
    IO.eprintln e
    return 1
