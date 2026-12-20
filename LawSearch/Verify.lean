import LawSearch.Challenges
import Law.Output

/-! Select once, check the requested inventory before starting any search,
    and render completed results for the chosen backend. -/
namespace Law.Scale.Verify
open Lean (Json toJson)

private def usage := "expected verify BOOK [CONTRACT] [--expect FILE] [--json]"

private structure Request where
  contract : Option String := none
  expected : Option String := none
  json : Bool := false

private def parse (args : List String) : Except String Request := do
  let (files,flags) := args.span (!·.startsWith "--")
  unless files.length ≤ 1 do throw usage
  let mut r : Request := {contract := files.head?}
  let mut rest := flags
  while !rest.isEmpty do
    match rest with
    | "--json" :: tail =>
      if r.json then throw "repeated --json"
      r := {r with json := true}
      rest := tail
    | "--expect" :: path :: tail =>
      if r.expected.isSome then throw "repeated --expect"
      if path.isEmpty || path.startsWith "--" then throw usage
      r := {r with expected := some path}
      rest := tail
    | _ => throw usage
  return r

private def prepare (a : Compose.Assembly) (r : Request) : IO (List (String × PreparedContract)) := do
  let b ← IO.ofExcept a.book.elaborate
  let contracts ← match r.contract with
    | none => pure a.contracts
    | some path => do
      let spec := Text.readContract (← IO.FS.readFile path)
      pure [(path,← IO.ofExcept (spec.mapError fun e => s!"{path} — {e}"))]
  if contracts.isEmpty then throw (IO.userError "no attached contracts, specify a contract file")
  contracts.mapM fun (name,spec) => do
    return (name,← IO.ofExcept ((b.prepareContract spec).mapError fun e => s!"{name} — {e}"))

/-- File names and evaluation methods may change. Keep the partition
    into contracts because properties only share a scope within a file. -/
private def inventory (c : PreparedContract) : Json :=
  let properties := (c.properties.mergeSort (·.name ≤ ·.name)).map fun p =>
    Json.mkObj [("name",toJson p.name),("roles",toJson p.roles),("tuples",toJson p.tuples)]
  Json.mkObj [("declarations",toJson c.declarations.mergeSort),("observed",toJson c.observed.mergeSort),
    ("properties",toJson properties)]

/-- A changed head or unit is easier to find than the same change in
    a complete dump of every roster. Retain contract multiplicity below. -/
private def difference (row : Json) (others : List Json) : String := Id.run do
  for field in ["properties","declarations","observed"] do
    let items := fun (r : Json) =>
      ((r.getObjVal? field >>= Json.getArr?).toOption.getD #[]).toList
    let available := others.flatMap items
    if let some item := (items row).find? (!available.contains ·) then
      return s!"{field} — {item.compress}"
  return "check contract boundaries, extra obligations and repeated attachments"

private def expect (expected : Json) (actual : List Json) : Except String Unit := do
  let rows ← match expected with
    | .arr xs => pure xs
    | _ => do (← expected.getObjVal? "obligations").getArr?
  let mut rest := actual
  for row in rows do
    unless rest.contains row do
      throw s!"missing or changed contract obligations — {difference row rest}"
    rest := rest.erase row
  if let extra :: _ := rest then throw s!"unexpected contract obligations — {difference extra []}"

private def resultJson (source : String) (v : Verification) : Json :=
  let properties := v.checks.map fun c =>
    let failure := c.failure.map fun (a,on) =>
      let settings := on.map fun (x : Parameter × Bool) => Json.mkObj [Output.parameter x.1,("value",toJson x.2)]
      Json.mkObj [("tuple",toJson a.text),("settings",toJson settings),("replayed",toJson true)]
    Json.mkObj [("name",toJson c.name),("tuples",toJson c.tuples),("checked",toJson c.checked),
      ("failure",toJson failure)]
  Json.mkObj [("source",toJson source),("signatures",toJson v.signatures),
    ("declarations",toJson v.declarations.length),("properties",toJson properties)]

private def symbolicLines (engine : Engine) (v : Verification) : List String := Id.run do
  let mut lines := v.interfaceLines
  for c in v.checks do
    if let some (a,on) := c.failure then
      lines := lines ++ [s!"contract failed at {a} · replayed · tuple {c.checked} of {c.tuples}"] ++
        on.map fun (p,b) => s!"  {p} = {b}"
    else
      let unit := if c.tuples == 1 then "tuple" else "tuples"
      lines := lines ++ [s!"{c.name} · {c.tuples} {unit} · no counterexample"]
  if v.passed && v.refutations > 0 then
    lines := lines ++ [s!"No counterexample in the encoding · {engine.refutation v.refutations}"]
  return lines

private structure Completed where
  request : Request
  obligations : List Json
  results : List (String × Verification)
  skipped : List String

private def execute (engine : Option Engine) (load : String → IO Compose.Assembly)
    (book : String) (args : List String) : Execution Completed := do
  let r ← EIO.ofExcept (Evaluation.validate .arguments (parse args))
  let a ← Execution.load .load (load book)
  let selected ← Execution.load .contract (prepare a r)
  let obligations := selected.map fun (_,c) => inventory c
  if let some path := r.expected then
    let src ← Execution.load .contract (IO.FS.readFile path)
    let check := (Json.parse src).bind (expect · obligations)
    EIO.ofExcept ((Evaluation.validate .contract check).mapError (Failure.under path))
  let results ← selected.mapM fun (source,c) => do
    let report ← try
      match engine with
      | none => EIO.ofExcept c.verifyChecked
      | some e => e.verifyChecked c
    catch err => throw (err.under source)
    return (source,report)
  let skipped := if r.contract.isSome then a.contracts.map Prod.fst else []
  return ⟨r,obligations,results,skipped⟩

def run (id : String) (engine : Option Engine) (load : String → IO Compose.Assembly)
    (args : List String) : IO UInt32 := do
  let book := args.head?.filter fun s => !s.isEmpty && !s.startsWith "--"
  let method := (engine.map Engine.name).getD "reference"
  let header := [("format",toJson "law.verify/1"),("book",toJson book),
    ("backend",toJson id),("method",toJson method)]
  let result ← match book with
    | none => pure (.error (Failure.invalid .arguments usage))
    | some file => (execute engine load file (args.drop 1)).toBaseIO
  if args.contains "--json" then
    let response := result.map fun c =>
      let passed := c.results.all (·.2.passed)
      let status := if passed then "verified" else "counterexample"
      let selection := if c.request.contract.isSome then "explicit" else "attached"
      let reports := c.results.map fun (src,v) => resultJson src v
      (if passed then (0 : UInt32) else 2,
        [("status",toJson status),("selection",toJson selection),("skipped",toJson c.skipped),
          ("obligations",toJson c.obligations),("contracts",toJson reports)])
    return ← Output.send header response (fun _ => "error")
  let ⟨r,_,results,skipped⟩ ← IO.ofExcept (Evaluation.text result)
  for (source,v) in results do
    let scope := if r.contract.isSome then " · explicit contract only" else ""
    let label := if engine.isSome then " · " ++ method else ""
    IO.println (source ++ scope ++ label)
    let lines := match engine with
      | none => v.lines
      | some e => symbolicLines e v
    let indent := if r.contract.isSome then "" else "  "
    for line in lines do IO.println (indent ++ line)
  for source in skipped do IO.println s!"skipped attached contract · {source}"
  return if results.all (·.2.passed) then 0 else 2

end Law.Scale.Verify
