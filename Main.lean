import Law

open Law

private def usage := "law [--lexicon FILE | --prose LANGUAGE TERMS] COMMAND ...
law publish BOOK LANGUAGE TERMS
law inspect BOOK LANGUAGE TERMS
law source BOOK
law trace BOOK RELATION
law forget BOOK RESULT INPUT.ROLE ... [--json]
law transcribe BOOK LEXICON
law check BOOK
law types BOOK ['quantity']
law concepts BOOK [BOOK ...]
law verify BOOK [CONTRACT]
law possible BOOK
law run BOOK
law ask BOOK 'result(args)' [--all finding | --some finding] [--vary label] [--without label] [--json]
law value BOOK 'quantity' [--vary label] [--without label]
law why BOOK 'result(args)' [--vary label] [--without label]
law plan BOOK actions [report ...]
law reports BOOK actions [report ...]
law inquire BOOK actions [report ...] [--json]
law distinguish BOOK OTHER 'result(args)'"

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

/-- Preserve the tree so clients can evaluate an answer at a particular
    setting without replacing open evidence in the book. -/
private def decisionJson : Decision Parameter → Lean.Json
  | .result b => Lean.toJson b
  | .split k l r =>
    let key := match k with
      | .pending a => ("pending", Lean.toJson a.text)
      | .finding name => ("finding", Lean.toJson name)
      | .provision label => ("provision", Lean.toJson label)
      | .provider key subject => ("provider", Lean.Json.mkObj
          [("key", Lean.toJson key.text), ("subject", Lean.toJson subject.text)])
    Lean.Json.mkObj [key, ("no", decisionJson l), ("yes", decisionJson r)]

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
  | ["possible"] => return [(← m.possible).render]
  | ["run"] => m.outputs.mapM fun a => do
    return s!"{a}  {(← m.ask a).render}"
  | "ask" :: q :: flags => do
    let json := flags.length % 2 == 1 && flags.getLast? == some "--json"
    let d ← m.ask (← Text.atom q) (← options (if json then flags.dropLast else flags))
    return [if json then (decisionJson d).compress else d.render]
  | "why" :: q :: flags => do
    let a ← Text.atom q
    let o ← options flags
    unless o.hide.isEmpty && o.someOf.isEmpty do throw "why shows the grounds before quantification"
    let answer ← m.ask a o
    let hits ← m.why a o
    let rows := hits.filterMap fun (g,d) =>
      if d == .result false then none else
        let extra := if g.witnesses.isEmpty then "" else " [" ++ binding g.witnesses ++ "]"
        some s!"  {g.label}{extra}  {d.render}"
    return s!"{a}  {answer.render}" :: rows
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
    let p ← Choice.prepare m action names
    return [(← p.disclosures names).render]
  | _ => throw usage

private def compareBooks (m n : Model) (q : String) : Except String (List String) := do
  let a ← Text.atom q
  let d ← m.distinguish n a
  let some path := d.witness | return ["agree on " ++ toString a]
  let w := fun k => (path.lookup k).getD (Law.Options.base {} k)
  let setup := binding (path.map fun (k,v) => (toString k, toString v))
  return [s!"disagree when {d.render}", s!"[{setup}] gives {m.run w (.cell a)} vs {n.run w (.cell a)}"]

private def getResult (r : Except String α) : IO α :=
  match r with
  | .ok v => pure v
  | .error e => throw (IO.userError e)

private def vocabulary (file : String) : IO Text.Lexicon := do
  if file == "-" then return {}
  getResult (Text.Lexicon.read (← IO.FS.readFile file))

private def language (lang terms : String) : IO Prose.Vocabulary := do
  if terms.startsWith "@" && terms.endsWith ".parts" then
    let a ← Compose.load (terms.drop 1).toString
    return ← a.vocabulary lang (← IO.FS.readFile "views/grammar")
  let paths := if ← System.FilePath.pathExists terms then [terms] else terms.splitOn ","
  let tables ← paths.mapM fun (file : String) => IO.FS.readFile file
  getResult (Prose.vocabularyFrom lang (← IO.FS.readFile "views/grammar") tables)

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

private def loadBook (read : Reader) (file : String) : IO Model := do
  let b := (← loadSource read file).book
  getResult (b.build.mapError fun msg => s!"{file} — {msg}")

private def reader (args : List String) : IO (Reader × List String) := do
  match args with
  | "--lexicon" :: file :: rest =>
    return (.notationBook (← vocabulary file),rest)
  | "--prose" :: lang :: terms :: rest => return (.paragraphs (← language lang terms),rest)
  | _ => return (.notationBook {},args)

def main (args : List String) : IO UInt32 := do
  try
    if args == ["--help"] then IO.println usage; return 0
    let (read,args) ← reader args
    if let [cmd,file,lang,terms] := args then
      if cmd == "publish" || cmd == "inspect" then
        let assembly ← loadSource read file
        let v ← if terms == "@" then
            assembly.vocabulary lang (← IO.FS.readFile "views/grammar")
          else language lang terms
        let book := assembly.book
        let (page,blocks) ← getResult (v.inspect book)
        if cmd == "publish" then IO.print page
        else
          let source ← getResult (Text.sourceLines book)
          let signatures := book.inputs.map (fun i => ("input." ++ i.name,i.roles)) ++
            book.relations.zipIdx.map (fun (r,i) => (s!"r{i}.head",r.roles))
          let concepts := assembly.instances.map fun i =>
            let tests := (i.contract.getD {}).relations.filter (!·.clauses.isEmpty)
            Lean.Json.mkObj [("identity",Lean.toJson i.template.identity),
              ("name",Lean.toJson i.mapping.aliasName),("sorts",Lean.toJson i.mapping.sorts),
              ("inputs",Lean.toJson i.mapping.inputs),("exports",Lean.toJson (i.rules.relations.map Relation.name)),
              ("properties",Lean.toJson (tests.map Relation.name))]
          IO.println (Lean.Json.mkObj [("page",Lean.toJson page),("blocks",Lean.toJson blocks),
            ("concepts",Lean.toJson concepts),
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
      let values ← getResult (b.value (← getResult (Text.measure term)) (← getResult (options flags)))
      for (n,d) in values do IO.println s!"{n}  {d.render}"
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
    let cmd :: file :: rest := args | throw (IO.userError usage)
    let m ← loadBook read file
    let result ← match cmd :: rest with
      | ["distinguish",other,q] => do pure (compareBooks m (← loadBook read other) q)
      | _ => pure (query m (cmd :: rest))
    match result with
    | .ok rows => for row in rows do IO.println row
    | .error e => throw (IO.userError e)
    return 0
  catch e =>
    IO.eprintln e
    return 1
