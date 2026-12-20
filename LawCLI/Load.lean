import LawCLI.Args
import Law.LibraryProse
import Law.Prose

/-! Interpret global reader options and load the same assemblies for queries,
    comparison, verification and projection. -/
namespace Law.CLI

def vocabulary (file : String) : IO Text.Lexicon := do
  if file == "-" then return {}
  IO.ofExcept (Text.Lexicon.read (← IO.FS.readFile file))

-- The grammar travels with the CLI. Book vocabularies remain client files.
private def grammar : String := include_str "../lexicons/grammar"

private def language (lang terms : String) : IO Prose.Vocabulary := do
  if terms.startsWith "@" && terms.endsWith ".parts" then
    let a ← Compose.load (terms.drop 1).toString
    return ← a.vocabulary lang grammar
  let paths := if ← System.FilePath.pathExists terms then [terms] else terms.splitOn ","
  let tables ← paths.mapM fun (file : String) => do
    IO.ofExcept (Prose.locatedColumn lang file (← IO.FS.readFile file))
  IO.ofExcept (Prose.fromColumns lang grammar tables.flatten)

def projectionVocabulary (a : Compose.Assembly) (lang terms : String) : IO Prose.Vocabulary :=
  if terms == "@" then a.vocabulary lang grammar else language lang terms

inductive Reader where
  | notationBook (v : Text.Lexicon)
  | paragraphs (v : Prose.Vocabulary)

private def Reader.parse (r : Reader) (s : String) : Except String Book :=
  match r with
  | .notationBook l => Text.read s l
  | .paragraphs v => v.read s

def loadSource (read : Reader) (file : String) : IO Compose.Assembly := do
  if file.endsWith ".parts" then
    let .notationBook l := read | throw (IO.userError "a manifest specifies its own readers")
    unless l.words.isEmpty do throw (IO.userError "set the lexicon per part in the manifest")
    return ← Compose.load file
  let book ← IO.ofExcept (inBook file (read.parse (← IO.FS.readFile file)))
  return {book}

/-- Decide the output protocol before loading a lexicon or vocabulary.
    A missing reader file belongs to the request's load stage. -/
private def selectReader (args : List String) : IO Reader × List String :=
  match args with
  | "--lexicon" :: file :: rest =>
    ((Reader.notationBook <$> vocabulary file),rest)
  | "--prose" :: lang :: terms :: rest => (Reader.paragraphs <$> language lang terms,rest)
  | _ => (pure (.notationBook {}),args)

/-- Try the chosen reader once. Re-raise a failed load inside the command
    so structured commands can report the error in their own protocol. -/
def inputs (args : List String) : BaseIO (IO Reader × List String) := do
  let (read,rest) := selectReader args
  let result ← read.toBaseIO
  return (EIO.ofExcept result,rest)

end Law.CLI
