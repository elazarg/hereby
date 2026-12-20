import LawCLI.Args
import Law.Output
import Law.Explore

/-! Saved queries. Preserve typed evaluation failures through I/O and
    render the envelope once, after the entire request succeeds or fails. -/
namespace Law.CLI
open Lean (Json toJson)

/-- A snapshot retains the executable revision, including the original
    findings and assumptions. No file lookup is needed to read the record. -/
private def revision (a : Compose.Assembly) (m : Model)
    (comparison : Option (String × Book) := none) : Except String Lean.Json := do
  let b ← a.book.elaborate
  let extra := comparison.toList.map fun (name,_) => ("declarations",Output.declarations a.book name)
  let program ← Explore.ofModel ((comparison.map Prod.snd).getD a.book) m
  return Lean.Json.mkObj (extra ++ [("source", Lean.toJson (← Text.write a.book)),
    ("program",program.setObjVal! "provisions" (Lean.toJson m.provisions)),
    ("interface",Lean.toJson (← Text.write b.contract)),
    ("libraries",Lean.toJson (a.instances.map Library.Instance.description))])

/-- The independent checker enumerates the joint inputs of each tuple
    and all its applications, even if the reduced answers are identical. -/
private def checkReplay (m n : Model) (report : Review.Report) : Evaluation Unit := do
  let inputs := fun (book : Model) (a : Atom) =>
    book.parameters (.cell a :: book.grounds.filterMap fun g =>
      if g.head == a then some (.ground g) else none)
  for r in report.results do
    let count := (inputs m r.target ++ inputs n r.target).eraseDups.length
    (Decision.checkSize count .replay).mapError (Failure.under r.target.text)

private def saved (load : String → IO Compose.Assembly) (args : List String) :
    Execution (List Json × Json) := do
  match args with
  | "review" :: file :: other :: name :: flags
  | "domains" :: file :: other :: name :: flags => do
    let policy ← EIO.ofExcept (Evaluation.validate .arguments (comparisonOptions flags))
    let l ← Execution.load .load (load file)
    let r ← Execution.load .load (load other)
    EIO.ofExcept do
      if args.head? == some "domains" then
        let (pair,report) ← Review.admissionChecked l r name policy
        let left ← Evaluation.validate .output (revision l pair.left (some (name,l.book)))
        let right ← Evaluation.validate .output (revision r pair.right (some (name,pair.afterBook)))
        return ([left.setObjVal! "roster" (toJson report.beforeRoster.columns),
          right.setObjVal! "roster" (toJson report.afterRoster.columns)],Output.admissionJson report)
      let pair ← Review.prepareChecked l r name policy
      let report ← pair.reportChecked
      checkReplay pair.left pair.right report
      let left ← Evaluation.validate .output (revision l pair.left (some (name,l.book)))
      let right ← Evaluation.validate .output (revision r pair.right (some (name,pair.afterBook)))
      return ([left,right],Output.reviewJson report)
  | op :: file :: q :: flags => do
    unless op == "ask" || op == "why" do throw (Failure.invalid .arguments usage)
    let a ← Execution.load .load (load file)
    EIO.ofExcept <| (do
      let o ← Evaluation.validate .arguments (options flags)
      let target ← Evaluation.validate .arguments (Text.atom q)
      if op == "why" && !(o.hide.isEmpty && o.someOf.isEmpty) then
        throw (Failure.invalid .arguments "why shows the grounds before quantification")
      let m ← a.book.buildForChecked [target]
      let answer ← m.answerChecked target o
      let grounds ← if op == "why" then some <$> m.whyChecked target o else pure none
      return ([← Evaluation.validate .output (revision a m)],Output.answerJson answer grounds)
    : Evaluation (List Json × Json)) |>.mapError (Failure.under q)
  | _ => throw (Failure.invalid .arguments usage)

def snapshot (load : String → IO Compose.Assembly) (args : List String) : IO UInt32 := do
  let format := if ["review","domains"].contains (args.head?.getD "") then "law.snapshot/2" else "law.snapshot/1"
  let header := [("format",toJson format),("operation",toJson args.head?)]
  match ← (saved load args).toBaseIO with
  | .ok (books,result) =>
    IO.println (Json.mkObj (header ++ [("status",toJson "ok"),
      ("books",toJson books),("result",result)])).compress
    return 0
  | .error e =>
    IO.println (Json.mkObj (header ++ [("status",toJson e.reason.name)] ++ Output.failureFields e)).compress
    return 1

end Law.CLI
