import Law.Framework
import Law.Protocol
import Law.Groups
import Law.Archive

open Law.Rel
def read (path : String) := IO.FS.readFile ("trials/" ++ path)
def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)
def fails (x : Except String α) := x.toOption.isNone

def lint (files : List String) : IO Unit := do
  let mut programs := 0
  let mut clauses := 0
  let mut unsafeCount := 0
  let mut hidden := 0
  let mut projected := 0
  let mut inputs := 0
  for path in files do
    let text ← IO.FS.readFile path
    if path.endsWith ".record" then
      let r ← get (checkedRecord text)
      expect ((← get (readRecord r.record.text)) == r.record) "record inverse"
      inputs := inputs+1
    else if path.endsWith ".case" then
      let f ← get (Law.Inquiry.parse text)
      expect ((← get (Law.Inquiry.parse f.text)) == f) "case inverse"
      inputs := inputs+1
    else
      let src := if text.startsWith "Use " then String.intercalate "\n" ((text.splitOn "\n").drop 1) else text
      let d ← get (Law.Rel.load src .sorts)
      programs := programs+1
      for r in d.body.rules do
        clauses := clauses+1
        if !r.domainOnly.isEmpty then
          IO.println s!"{path} · {r.scopeReport}"
          unsafeCount := unsafeCount+1
        if !r.hidden.isEmpty then hidden := hidden+1
        if !r.projected.isEmpty then projected := projected+1
  expect ([programs,clauses,unsafeCount,hidden,projected] == [21,80,13,2,53]) "reviewed corpus"
  IO.println s!"{programs} programs · {clauses} clauses · {unsafeCount} range over a domain · {hidden} hide such a role · {projected} omit any role."
  IO.println s!"Parsed, normalized and recovered {inputs} prior evidence files."

def scope : IO Unit := do
  let src ← read "04/desk.rules"
  let d ← get (Law.Rel.load src)
  let one ← read "10/one.record"
  let two ← read "10/two.record"
  let rs ← get (evaluate d (← get (readRecord one)))
  expect (rs.length == 2 && rs.all (·.hits.isEmpty)) "late"
  let .error why := evaluate d (← get (readRecord two)) | throw (IO.userError "appeal leak")
  expect (why.contains "hidden role") "unexpected failure"
  let fixed := (src.replace "Result " "Finding \"controls\" for \"notice\", \"closing\"\nResult ").replace
    "  \"notice\" is no later" "  require \"controls\" for \"notice\", \"closing\"\n  \"notice\" is no later"
  let safe ← get (Law.Rel.load fixed)
  for target in ["end","appeal"] do
    let f ← get (readRecord (two ++ "Complete \"controls\"\nYes \"controls\" for \"letter\", \"" ++ target ++ "\""))
    let rows ← get (evaluate safe f)
    expect (rows.all (fun x => anyFor "delivery credited" x == (target == "appeal"))) "designated date"
  for k in ["\u200b","\u061c","\ufeff","\u00a0","\u0085","\u202e"] do
    expect (fails (Law.Rel.load (src.replace "recipient" ("recipient" ++ k)))) "role"
    expect (fails (readRecord (one.replace "letter" ("letter" ++ k)))) "record"
    expect (fails (Law.Inquiry.parse ("yes \"ok" ++ k ++ "\""))) "case"
    expect (fails (Law.Fields.load (one.replace "letter" ("letter" ++ k)))) "fields"
    expect (fails (Law.Draft.load ((← IO.FS.readFile "examples/grounds.law").replace "Under \"" ("Under \"" ++ k)))) "draft"
    expect ((Law.English.read? ((← read "01/development.law").replace "Under \"" ("Under \"" ++ k))).isNone) "book"
  expect (Law.Draft.validName "נמען" && Law.Draft.validName "Empfänger") "script"
  expect (fails (Law.Rel.load ("Check roles by name\n" ++ src) .sorts)) "policy mismatch"
  expect (fails ((← get (readRecord (one ++ "Exactly 1 of \"A\", \"B\""))).check d.body)) "duplicate"
  IO.println "Hidden deadline rejected. Designated end denies both records, designated appeal credits both."
  IO.println "Six invisible or directional characters rejected across six inputs. Hebrew and German names admitted."

def compose : IO Unit := do
  let raw ← read "04/revised.rules"
  let recText ← read "04/il.record"
  let recd ← get (readRecord recText)
  let ordinary ← get (Law.Rel.load (← read "04/il.rules"))
  let d ← get (Law.Rel.load raw)
  let expected := (← get (evaluate d recd)).map Row.hits
  expect (expected == [[]] && (← get (evaluate ordinary recd)).any (!·.hits.isEmpty)) "earliest"
  let f := (← get (Law.Fields.load recText)).file
  let fields ← get (Law.Fields.evaluate d f)
  let (_,operative) ← get (Law.Review.run (← get (Law.Review.load raw recText)))
  let query := "Determine tuples for \"may withdraw by this notice\""
  let (_,start) ← get (Law.Procedure.prepare raw recText query)
  let office := "Show presence of \"may withdraw by this notice\""
  let desk ← get (Law.Office.load raw recText office)
  expect (fields.map Law.Fields.Case.hits == expected && operative == fields &&
    desk.rows.map Row.hits == expected && start.records == fields) "entry point drift"
  IO.println "Trial 04 earliest example agrees through Rel, Fields, Review, Procedure and Office."
  let source ← read "10/desk.framework"
  let combined ← get (Law.Framework.load source)
  let raw := source.replace "In \"receipt\" keep earliest \"arrival\" per \"file\"\n" ""
  let other ← get (Law.Framework.load raw)
  let complete ← get (combined.run 2 2)
  let gap ← get (combined.run 2 1)
  let early ← get (combined.run 1 1)
  let unfiltered ← get (other.run 2 2)
  expect (complete.length == 8 && gap.length == 8 && early.length == 8 && unfiltered.length == 8) "all subsets"
  for (((a,b),c),d) in ((complete.zip gap).zip early).zip unfiltered do
    let ids := (a.evidence.selected.lookup "copies").getD []
    let matched := ids.contains "C" || (!ids.contains "A" && ids.contains "B")
    let result := (a.results.getD []).map Hit.label
    expect (result == (if matched then [] else ["Review on silence"])) "ties or coverage"
    expect (b.results.isSome == matched && c.results == some []) "open period"
    expect (((d.results.getD []).map Hit.label != result) == (ids == ["A","B"])) "filter mutant"
  IO.println "One framework · 8 subsets × 3 review cutoffs. Only A and B together distinguish the missing selection."
  expect (fails (Law.Framework.load (source.replace "Check roles by name" "Check roles by domain"))) "domain policy"
  expect (fails (Law.Framework.load (source.replace "In \"receipt\" keep earliest \"arrival\" per \"file\""
      "In \"period\" keep earliest \"closes\" per \"file\", \"opens\""))) "anchor view"

def parties : IO Unit := do
  let src ← read "06b/default.rules"
  let window ← read "06b/default.window"
  let f ← read "06b/competing.fields"
  let g := f.replace "\"first\", \"D\", \"P\"" "\"first\", \"D\", \"X\""
  let answer := fun r x => do
    let rs ← get (Law.Handoff.study r x window 30 30)
    pure ((rs.flatMap fun row => (row.results.getD []).filterMap fun h =>
      if h.conclusion.name == "conclusive as admitted" then some h.conclusion.args else none).eraseDups)
  let result := "\"conclusive as admitted\" for \"action\", \"matter\""
  let extended := src.replace result (result ++ ", \"requester\", \"respondent\"")
  expect ((← answer src f) == [["A","delivery"]] && (← answer src g) == [["A","delivery"]]) "old view"
  expect ((← answer extended f) == [["A","delivery","X","D"]] &&
    (← answer extended g) == [["A","delivery","P","D"]]) "party view"
  IO.println "Trial 06b · two requesters collapse in one result. Retaining party roles recovers X versus P."

#print axioms Law.Rel.run_hidden_singleton
#print axioms Law.Rel.record_injective
#print axioms Law.Framework.injective

def main (args : List String) : IO Unit := do
  lint args
  scope
  compose
  parties
