import Law.Alignment

/-! Pure decoding of the options shared by live and saved questions. -/
namespace Law.CLI

def usage := "law [--lexicon FILE | --prose LANGUAGE TERMS] COMMAND ...
law publish BOOK LANGUAGE TERMS [--style STYLE]
law inspect BOOK LANGUAGE TERMS [--style STYLE | --styles] [--structure]
STYLE = explicit, direct, compact or a comma-separated subset of negatives,headings,coordination
law source BOOK
law structure BOOK [--origins]
law explore BOOK
law readings BOOK [--json]
law readings BOOK [BOOK ...] --on 'result(args)' [--issue ID ...] [--json]
law trace BOOK RELATION
law audit BOOK [RELATION] [--json]
law reopen BOOK 'result(args)' 'input(args)' ... [--json]
law [BACKEND] forget BOOK RESULT INPUT.ROLE ... [--json]
law [BACKEND] preserve BOOK QUESTION ... --from REPORT ... [--grounds]
law transcribe BOOK LEXICON
law check BOOK
law estimate BOOK ['quantity']
law types BOOK ['quantity']
law concepts BOOK [BOOK ...]
law [BACKEND] verify BOOK [CONTRACT] [--expect FILE] [--json]
BACKEND = --backend reference (default) | --backend diagram | --backend sat [--solver cadical|EXECUTABLE] [--scopes expand|diagram]
Symbolic backends are experimental. Only reference counts records and summaries.
law possible BOOK [--json]
law run BOOK
law ask BOOK 'result(args)' [--all finding | --some finding] [--vary label] [--without label] [--json | --full-json]
law contrast BOOK 'result(args)' 'other(args)' ... [--vary label] [--without label] [--json]
law value BOOK 'quantity' [--vary label] [--without label] [--into TYPE]
law why BOOK 'result(args)' [--vary label] [--without label] [--json]
law plan BOOK actions [report ...]
law reports BOOK actions [report ...] [--json]
law inquire BOOK actions [report ...] [--json]
law distinguish BOOK OTHER 'result(args)' [ALIGNMENT] [--json]
law domains BOOK OTHER relation [ALIGNMENT] [--json]
law review BOOK OTHER relation [ALIGNMENT] [--json]
ALIGNMENT = [--share finding | --separate finding] ...
law snapshot (ask BOOK 'result(args)' OPTIONS | why BOOK 'result(args)' OPTIONS | (review | domains) BOOK OTHER relation [ALIGNMENT])"

def options : List String → Except String Law.Options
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

/-- Ground conditions refer to settings before any question-level projection. -/
def requireGroundOptions (o : Law.Options) : Except String Unit := do
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw "why shows the grounds before quantification"

def splitJson (args : List String) : List String × Bool :=
  if args.getLast? == some "--json" then (args.dropLast,true) else (args,false)

/-- After a paired option, even a literal `--json` names the finding or clause. -/
def pairedJson (args : List String) : List String × Bool :=
  if args.length % 2 == 0 then (args,false) else splitJson args

def comparisonOptions : List String → Except String Review.Policy
  | [] => return {}
  | flag :: name :: rest => do
    let p ← comparisonOptions rest
    match flag with
    | "--share" => return {p with share := name :: p.share}
    | "--separate" => return {p with separate := name :: p.separate}
    | _ => throw usage
  | _ => throw usage

inductive AnswerFormat where
  | text | compact | full

/-- Question options come in pairs. A value such as `--json` in a pair
    is an ordinary name, even at the very end of the argument list. -/
private def answerFormat (flags : List String) : List String × AnswerFormat :=
  if flags.length % 2 == 0 then (flags,.text)
  else match flags.getLast? with
    | some "--json" => (flags.dropLast,.compact)
    | some "--full-json" => (flags.dropLast,.full)
    | _ => (flags,.text)

/-- Decode the target once for both root selection and evaluation.
    As in the text interface, validate the target before its options. -/
inductive ModelQuery where
  | check
  | run
  | possible (json : Bool)
  | ask (a : Atom) (flags : List String) (format : AnswerFormat)
  | contrast (questions : List Atom) (flags : List String) (json : Bool)
  | why (a : Atom) (flags : List String) (json : Bool)
  | plan (action : String) (names : List String)
  | reports (action : String) (names : List String) (json : Bool)
  | inquire (action : String) (names : List String) (json : Bool)

def inBook (file : String) (r : Except String α) : Except String α :=
  r.mapError fun msg => s!"{file} — {msg}"

def ModelQuery.parse (file : String) : List String → Except String ModelQuery
  | ["check"] => return .check
  | ["run"] => return .run
  | ["possible"] => return .possible false
  | ["possible","--json"] => return .possible true
  | "ask" :: q :: flags => do
    let (args,format) := answerFormat flags
    return .ask (← inBook file (Text.atom q)) args format
  | "contrast" :: rest => do
    -- A predicate's name can itself start with two dashes.
    let (atoms,tail) := rest.span fun x => !["--vary","--without","--all","--some","--json"].contains x
    if atoms.length < 2 then throw "contrast needs at least two questions"
    let (flags,json) := pairedJson tail
    return .contrast (← inBook file (atoms.mapM Text.atom)) flags json
  | "why" :: q :: flags => do
    let (args,json) := pairedJson flags
    return .why (← inBook file (Text.atom q)) args json
  | "plan" :: action :: names => return .plan action names
  | "reports" :: action :: flags => do
    let (names,json) := splitJson flags
    return .reports action names json
  | "inquire" :: action :: flags => do
    let (names,json) := splitJson flags
    return .inquire action names json
  | _ => throw usage

end Law.CLI
