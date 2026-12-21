import LawCLI.Structure
import LawCLI.Args
import Law.Output

/-! Projection, inspection and interpretation catalogues use the edition as
    a whole, including the material outside its executable rules. -/
namespace Law.CLI
open Lean (Json toJson)

def readingQuery (read : Reader) (args : List String) : IO Unit := do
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
    let report ← IO.ofExcept (Readings.compare books (← IO.ofExcept (Text.atom atom)) issues.toList)
    if json then Serialization.write (Output.readingsJson report)
    else for line in report.lines do IO.println line
  | _,_ => throw (IO.userError usage)

def project (read : Reader) (file lang terms : String) (flags : List String) (inspect : Bool) :
    IO Unit := do
  let withTree := inspect && flags.getLast? == some "--structure"
  let flags := if withTree then flags.dropLast else flags
  let style ← match flags with
    | [] => pure ({} : Prose.Style)
    | ["--style",name] => IO.ofExcept (Prose.Style.select name)
    | ["--styles"] => if inspect then pure {} else throw (IO.userError usage)
    | _ => throw (IO.userError usage)
  let assembly ← loadSource read file
  let v ← projectionVocabulary assembly lang terms
  let v := {v with style}
  let book := assembly.book
  let (page,blocks) ← IO.ofExcept (v.inspect book)
  unless inspect do return ← IO.print page
  let origins ← IO.ofExcept (Structure.origins assembly)
  let signatures := book.inputs.map (fun i => ("input." ++ i.name,i.roles)) ++
    book.relations.zipIdx.map (fun (r,i) => (s!"r{i}.head",r.roles))
  let refs := book.relations.map fun r => (r.name,r.references)
  let extra ← if withTree then do
    -- A claim can be mentioned without testing it. Keep that lexical
    -- choice alongside the tree, never among the book's actual calls.
    let mentions := v.mentions.map fun (key,m) =>
      (key,Json.mkObj [("name",toJson m.name),("sorts",toJson m.sorts),("slots",toJson m.slots)])
    -- The dictionary locates rows even when this language opts out.
    -- Only a checked subject slot licenses a grammatical omission.
    pure [("structure",← IO.ofExcept (Structure.document book)),("mentions",toJson mentions),
      ("subjects",toJson v.subjects)]
    else pure []
  let variants ← if flags == ["--styles"] then IO.ofExcept (v.variants book blocks) else pure []
  Serialization.write (Json.mkObj ([("page",toJson page),("blocks",toJson blocks),
    ("language",toJson lang),("style",toJson style),("variants",toJson variants),
    ("dictionary",toJson v.sources),("readings",toJson assembly.readings),
    ("contracts",toJson (assembly.contracts.map Prod.fst)),
    ("references",toJson refs),("signatures",toJson signatures)] ++ origins ++ extra))

def transcribe (read : Reader) (file dest : String) : IO Unit := do
  if file.endsWith ".parts" then throw (IO.userError "use source to expand a manifest first")
  let src ← IO.FS.readFile file
  let .notationBook l := read
    | throw (IO.userError "use source or publish for a prose document")
  let (b,s) ← IO.ofExcept (Text.transcribe src l (← vocabulary dest))
  discard <| IO.ofExcept b.build
  IO.print s

end Law.CLI
