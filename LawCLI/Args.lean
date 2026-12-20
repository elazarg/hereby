import Law.Alignment

/-! Pure decoding of the options shared by live and saved questions. -/
namespace Law.CLI

def usage := "law [--lexicon FILE | --prose LANGUAGE TERMS] COMMAND ...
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

def comparisonOptions : List String → Except String Review.Policy
  | [] => return {}
  | flag :: name :: rest => do
    let p ← comparisonOptions rest
    match flag with
    | "--share" => return {p with share := name :: p.share}
    | "--separate" => return {p with separate := name :: p.separate}
    | _ => throw usage
  | _ => throw usage

end Law.CLI
