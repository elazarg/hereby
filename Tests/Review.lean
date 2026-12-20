import Tests.Support
import Law.Evidence
import Law.Interpretation
import Law.Projection

/-! Check which records, answers and grounds change with evidence, readings or amendments. -/
namespace Tests.Review

open Law
open Tests.Support

def records : IO Unit := do
  let src := "type N = 500
input cost(N) open
define current(n:N)
under Charge if cost(n)
define established(n:N)
under Proof if across every (cost(n)) (current(n))"
  let b ← get (Text.read src)
  let m ← get b.build
  check m "current(500)" "awaiting cost(500)"
  check m "established(500)" "never"
  check (← get (parse (src ++ "\nyes cost(500)"))) "established(500)" "always"
  let total ← get (Text.measure "2 * sum i:N, n:N (current(n))")
  let values ← get (b.value total)
  expect ((← get (b.value (← get (Text.measure "2 * sum n:N (current(n))")))) == values)
    "an unindexed sum changed a pending amount"
  expect (values.map Prod.fst == [0,1000]) "omitted an amount outside the input domain"
  let (some (_,zero), some (_,thousand)) := (values[0]?,values[1]?) | throw (IO.userError "totals")
  expect (zero.render == "¬awaiting cost(500)" && thousand.render == "awaiting cost(500)")
    "wrong conditions on totals"
  let fixed ← get (b.value total {repeal := ["Charge"]})
  expect (fixed == [(0,.result true)]) "repeal did not reach the total"
  let count ← get (Text.measure "count x:N (across some (cost(x)) (current(x)))")
  expect ((← get (b.value count)) == [(1,.result true)]) "quantity missed its modal prerequisite"
  let required ← get (Text.read "type N = 500\ninput cost(N)")
  expect (required.value (← get (Text.measure "count x:N (cost(x))"))).toOption.isNone
    "unchecked quantity consumed a missing row"
  let both ← get (Text.read (src ++ "\nextend N = 600"))
  let ledger ← get (Text.read (← IO.FS.readFile "books/ledger.law"))
  let read := fun term => Text.measure term >>= ledger.value
  expect ((← get (read "sum a:Amount (payable(rent,a))")) == [(5,.result true)]) "single item"
  expect ((← get (read "count rent:Item (payable(@rent,5) and rent = fuel) + count a:Amount (payable(rent,a))"))
    == [(2,.result true)]) "quantity shadowing or binder escaped its scope"
  expect ((← get (read "sum a:Amount (some i:Item (payable(i,a)))")).map Prod.fst == [5,7])
    "sum over distinct amounts counted repeated items"
  expect ((← get (read "sum i:Item, j:Item, a:Amount (i = j and payable(i,a))")).map Prod.fst == [5,9])
    "multi-index sum lost an occurrence"
  expect (read "sum a:Amount (payable(missing,a))").toOption.isNone "untyped quantity argument"
  reject "type N = 1\ninput cost(N) closed\ndefine p()\nunder Test if sum n:N (cost(1)) > 0"
    "unbound role"
  let projection ← get (Projection.check both "current" ["cost.1"])
  expect (projection.records == 4 && projection.difference.isSome) "lost pending input projection"
  -- Irrelevant visible bits multiply both counts. Repeated observations
  -- share a bit. A finding tied to an assumption or the result must stay.
  let enlarged ← get (Text.read (src ++ "
extend N = 600
type Extra = a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q
input extra(Extra) open
input mirror(N) closed
vary mirror(500) = same
vary mirror(600) = same"))
  let expanded ← get (Projection.check enlarged "current" ["cost.1"])
  let some diff := expanded.difference | throw (IO.userError "factoring hid a projection difference")
  expect (expanded.records == 4 * 2^18 && expanded.summaries == 2 * 2^18 &&
    diff.first.settings.length == 20 && diff.first.holds != diff.second.holds) "wrong projection multiplicity"
  let shared ← get (Text.read (src ++ "
extend N = 600
vary cost(500) = first
vary cost(600) = not first
input receipt() closed
vary receipt() = first"))
  let preserved ← get (Projection.check shared "current" ["cost.1"])
  expect (preserved.records == 2 && preserved.summaries == 2 && preserved.difference.isNone)
    "a retained receipt distinguishes which amount was charged"
  for (guardFact,counts) in [("assume mirror(@500)",(4,2)),
      ("assume cost(@500) or not mirror(@500)",(6,3))] do
    let linked ← get (Text.read (src ++ "
extend N = 600
input mirror(N) closed
vary mirror(500) = flag
" ++ guardFact))
    let report ← get (Projection.check linked "current" ["cost.1"])
    expect ((report.records,report.summaries) == counts) "discarded constrained input"
  reject (src ++ "\nextend N = 500") "distinct"
  reject (src ++ "\nextend Missing = 1") "unknown domain"
  let record := Compose.Part.mk .record "record" (← get (Text.read "type N = 600"))
  let base := Compose.Part.mk .book "base" b
  let assembled ← get (Compose.assemble [record,base] [] ["N"])
  get (Text.checkRecovery both assembled.book)
  expect (Compose.assemble [record,base] []).toOption.isNone "implicit type extension"
  expect (Compose.assemble [base] [] ["N"]).toOption.isNone "missing extension"
  IO.println "records · pending answers, domain extension, projection and computed amounts"

def jointRecords : IO Unit := do
  let m ← get (parse "input filed()
input note()
input other()
vary filed() = f
vary note() = report
vary other() = not report
define claim()
  under Filing if filed()
define certain()
  under Proof if across every record (claim())")
  let cell := fun name => Wire.cell ⟨name,[]⟩
  let onOnly := fun (bits : List Parameter) (_ : State Wire Bool) => bits
  let (base,rows) ← get (m.enumerate [cell "claim"] onOnly)
  expect (base == [.finding "f"] && rows.length == 2) "unrequested support"
  let extra := Wire.param (.finding "report")
  let (both,more) ← get (m.enumerate [extra,cell "claim"] onOnly)
  expect (both.length == 2 && more.length == 4) "explicit finding was dropped"
  let hit := Wire.ground ⟨"Filing",⟨"claim",[]⟩,[]⟩
  let ports := [cell "claim",hit,cell "certain",cell "note",cell "other",extra]
  let (ps,tests) ← get <| m.enumerate ports (fun bits state =>
    let expected := bits.contains (.finding "f") && bits.contains (.provision "Filing")
    state hit == expected && state (cell "claim") == expected && !state (cell "certain") &&
      state (cell "note") == state extra && state (cell "other") != state extra)
    {vary := ["Filing"]}
  expect (ps.length == 3 && tests.length == 8 && tests.all id)
    "aliases, a provision switch or a modal question were evaluated in different records"
  for k in [Wire.param (.finding "typo"),cell "typo"] do
    expect (m.enumerate [k] onOnly).toOption.isNone "silently substituted false for an unknown port"
  expect (m.enumerate ports onOnly {hide := ["f"]}).toOption.isNone "hidden rows"
  let dispatch ← load "dispatch"
  let (_,allowed) ← get (dispatch.enumerate [] onOnly)
  expect (allowed.length == 3 && allowed.all (·.length == 1)) "ignored assumptions"
  let mandate ← load "mandate"
  let (answers,states) ← get (mandate.enumerate [.cell ⟨"review",["Thu"]⟩] onOnly)
  expect (answers.length == 2 && answers.all (· matches .provider ..) && states.length == 4)
    "uncovered answers share only their coverage key"
  let pending ← get (parse "input item() open")
  let (keys,_) ← get (pending.enumerate [cell "item"] onOnly)
  expect (keys == [.pending ⟨"item",[]⟩]) "open input lost its identity"
  IO.println "joint records · assumptions, extra findings, grounds, reports, pending and provider keys"

def evidenceAudit : IO Unit := do
  let g := (← Compose.load "examples/parts/gift.parts").book
  let target ← get (Text.atom "דחה(טבעת)")
  let reply ← get (Text.atom "response(Noa,Ari,טבעת,reject,3)")
  let due ← get (Text.atom "reasonable(טבעת,1,3)")
  let a ← get (Evidence.audit g (some target.name))
  let some replies := a.tables.find? (·.name == "response") | throw (IO.userError "missing replies")
  expect (replies.omitted == 160 && replies.yes == 1 && replies.varying == 1 &&
    a.boundaries.any (·.kind == "every")) "omission count or assumption"
  for change in [[reply],[due],[reply,due]] do
    let r ← get (Evidence.reopen g target change)
    let [x] := r.results | throw (IO.userError "no comparison")
    expect (x.witness.isSome == (change.length == 2)) "joint default dependence"
  let disputed ← get (Text.atom "reasonable(טבעת,1,2)")
  expect (Evidence.reopen g target [disputed]).toOption.isNone "silently split a finding"
  let record ← get (Text.read "type T = a,b,c
input i(T) closed
no i(a)
yes i(b)
define out()
under Scope if every t:T (not i(t))")
  let [t] := (← get (Evidence.audit record)).tables | throw (IO.userError "missing inventory")
  expect (t.examples == ["i(c)"] && t.no == 1 && t.yes == 1) "explicit no confused with omission"
  let incomplete := {record with inputs := record.inputs.map fun i => {i with mode := .required}}
  discard <| get (Evidence.audit incomplete)
  expect (Evidence.reopen incomplete ⟨"out",[]⟩ [⟨"i",["c"]⟩]).toOption.isNone
    "reopening accepted a missing required input"
  let modal ← get (Text.read "input p() closed
define possible()
under May if across some record (p())")
  let r ← get (Evidence.reopen modal ⟨"possible",[]⟩ [⟨"p",[]⟩])
  let [row] := r.results | throw (IO.userError "no modal comparison")
  expect (row.disagreement.render == "always") "reopening changed only the current value"
  IO.println "evidence · explicit and default negatives, joint reconsideration, required inputs and alternatives"

def readingCatalogues : IO Unit := do
  let loadPart := fun name => Compose.load ("examples/parts/" ++ name ++ ".parts")
  let sentencing ← Compose.load "examples/properties/sentencing.parts"
  let r ← get (Readings.compare [sentencing] ⟨"floor_reversal",["attempt"]⟩)
  expect (r.disagreement.render == "always" && r.every.render == "never" &&
    r.any.render == "always" && r.fixed.isEmpty) "competing minimum readings"
  let overtime ← loadPart "readings"
  let dairy ← loadPart "broad"
  let drivers ← loadPart "drivers"
  let exempt ← get (Readings.compare [overtime] ⟨"exempt",["driver"]⟩)
  let inside ← get (Readings.compare [overtime] ⟨"protected",["driver"]⟩)
  let settled ← get (Readings.compare [dairy,drivers] ⟨"protected",["driver"]⟩)
  expect (exempt.disagreement.render == "always" && inside.every.render == "always" &&
    settled.disagreement.render == "always") "filtering changed an internal across"
  let strict ← loadPart "survival"
  let relaxed ← loadPart "alternative"
  let target := Atom.mk "survived" ["wife","husband"]
  let proof ← get (Readings.compare [strict,relaxed] target)
  expect (proof.disagreement.render == "?letter_admitted" && proof.any.render == "?letter_admitted" &&
    proof.witness.any (fun w => w.fixed.lookup (.finding "letter_admitted") == some true &&
      w.yes == [("proof-standard","unopposed")] && w.no == [("proof-standard","any")]))
    "two proof standards did not share the evidence"
  let changed := {relaxed.book with evidence := relaxed.book.evidence.map fun (a,e) =>
    (a,if a.name == "admitted" then .lit true else e)}
  bad (Readings.compare [strict,{relaxed with book := changed}] target) "evidence changed"
  bad (Readings.compare [strict,strict] target) "overlapping reading profiles"
  bad (Readings.compare [strict,drivers] target) "different passages"
  let [overtimeTopic] := dairy.readings | throw (IO.userError "expected the distribution issue")
  let reversed ← get (Readings.attach [] dairy.book overtimeTopic.issue
    ["by","distribution_separate()","drivers","dairy"])
  bad (Readings.compare [dairy,{dairy with readings := reversed}] ⟨"exempt",["driver"]⟩)
    "different selector meanings"
  bad (Readings.compare [strict] target ["typo"]) "unknown issue"
  let some topic := sentencing.readings.head? | throw (IO.userError "missing reading catalogue")
  let bind := ["by","use_completed()","completed","attempt"]
  bad (Readings.attach [] sentencing.book topic.issue ["by","use_completed()","attempt","attempt"])
    "once each"
  bad (Readings.attach [topic] sentencing.book topic.issue bind) "duplicate issue"
  bad (Readings.attach [] sentencing.book topic.issue ["by","wrong()","completed","attempt"]) "missing reading input"
  let lookups ← get (Text.read "type Name = Ada, Ben
input missing(Name)
input closedList(Name) closed
input openList(Name) open
yes closedList(Ada)
vary openList(Ben) = not seen")
  let lookup ← get lookups.inputLookup
  let rows ← get lookups.record
  let keys := (["missing","closedList","openList","unknown"]).flatMap fun name =>
    (["Ada","Ben","outside"]).map fun x => Atom.mk name [x]
  for k in keys ++ [⟨"closedList",[]⟩] do
    let actual := lookup k
    let expected := rows.lookup k
    let observe := fun (e : Expr Parameter) => (e.vars,e.eval (fun _ => false),e.eval (fun _ => true))
    expect (actual.map observe == expected.map observe) s!"catalogue lookup for {k}"
  let duplicate := {lookups with evidence := lookups.evidence ++ lookups.evidence}
  bad duplicate.inputLookup "duplicate evidence"
  let issue := topic.issue
  let stale := {issue with choices := issue.choices.map fun c => {c with grounds := ["Absent"]}}
  bad (Readings.attach [] sentencing.book stale bind) "unknown ground"
  let malformed := {issue with choices := issue.choices.map fun c => {c with byWhom := ""}}
  bad (Readings.attach [] sentencing.book malformed bind) "incomplete attribution"
  let alias ← get (Text.read "input use_completed()\ninput fact()\nvary use_completed() = x\nvary fact() = not x")
  bad (Readings.attach [] alias issue bind) "also controls another input"
  -- A three-way interpretation, applicability and a fact. Compatibility
  -- comes solely from ordinary assumptions. No catalogue adds a rule.
  let b ← get (Text.read "type Meaning = low, middle, high
input selected(Meaning)
input covered()
input paid()
vary selected(low) = lo
vary selected(middle) = mid
vary selected(high) = hi
vary covered() = not excluded
vary paid() = p
assume count m:Meaning (selected(m)) = 1
assume not selected(@high) or covered()
assume covered() or paid()
define ok()
  under Benefit if paid() or selected(@high)")
  let choice := fun name => Readings.Choice.mk name name "author" "example" "reason" "note" none []
  let rule := {issue with id := "test", choices := ["low","middle","high"].map choice}
  let scope := {rule with id := "scope", kind := "applicability", choices := ["in","out"].map choice}
  let ts ← get (Readings.attach [] b rule ["by","selected"])
  let both ← get (Readings.attach ts b scope ["by","covered()","in","out"])
  let book : Compose.Assembly := {book := b,readings := both}
  let report ← get (Readings.compare [book] ⟨"ok",[]⟩)
  expect (report.outcomes.length == 3 && report.varying == ["test"] &&
    report.fixed.contains (.finding "excluded")) "applicability should stay fixed by default"
  for excluded in [false,true] do
    for paid in [false,true] do
      let w := fun p => if p == .finding "excluded" then excluded else paid
      expect (report.domain.eval w == (!excluded || paid) &&
        report.any.eval w == (!excluded || paid) && report.every.eval w == paid &&
        report.disagreement.eval w == (!excluded && !paid))
        "reading comparison outside its projected domain"
  let joint ← get (Readings.compare [book] ⟨"ok",[]⟩ ["test","scope"])
  expect (joint.outcomes.length == 6 && joint.outcomes.any (fun c =>
    c.profile == [("test","high"),("scope","out")] && c.domain.render == "never") &&
    joint.disagreement.render == "¬?p" && joint.fixed == [.finding "p"]) "incompatible readings"
  bad (Readings.attach [] {b with assumptions := []} rule ["by","selected"]) "count = 1"
  IO.println "readings · attribution, shared facts, admissibility, three-way choice and fixed editions"

def amendments : IO Unit := do
  let head := Atom.mk "ok" []
  let src := "input p()\nvary p() = x\ndefine ok()\nunder Original if p()\n"
  let full ← get (parse src)
  let limited ← get (parse (src ++ "assume p()"))
  let excluded ← get (parse (src ++ "assume not p()"))
  let r ← get (Review.review full limited "ok")
  expect (r.alignment.shared == [.finding "x"] && r.alignment.beforeOnly.isEmpty &&
    r.alignment.afterOnly.isEmpty) "lost a shared finding after reducing the result"
  let independent ← get (parse (src.replace "= x" "= y"))
  let aligned ← get (Review.review full independent "ok")
  expect (aligned.alignment.shared.isEmpty && aligned.alignment.beforeOnly == [.finding "x"] &&
    aligned.alignment.afterOnly == [.finding "y"]) "unrelated findings aligned by position"
  let [different] := aligned.results | throw (IO.userError "no aligned result")
  expect (different.witness.isSome && different.disagreement.eval (· == .finding "x"))
    "different findings compared as one"
  let withRole := fun role => Text.read ("type T = a\ndefine ok(" ++ role ++
    ":T)\nunder Result if " ++ role ++ " = " ++ role)
  let donor ← get (withRole "donor")
  let donee ← get (withRole "donee")
  expect (Review.ofBooks {book := donor} {book := donee} "ok").toOption.isNone
    "different role signatures compared as one output"
  expect (r.domains.lost.render == "¬?x" && r.domains.gained.render == "never") "record loss"
  expect (r.lostWitness.any (fun w => w.settings == [(.finding "x",false)] &&
    w.outcomes == [(head,false)]) && r.gainedWitness.isNone) "missing or invalid lost record"
  let [row] := r.results | throw (IO.userError "missing common target")
  expect (row.witness.isNone && row.grounds.isEmpty && row.after.render == "always") "false disagreement"
  let empty ← get (Review.review limited excluded "ok")
  expect (empty.domains.common.render == "never" && empty.domains.gained.render == "¬?x" &&
    empty.domains.lost.render == "?x") "disjoint domains"
  expect (empty.lostWitness.any (·.outcomes == [(head,true)]) &&
    empty.gainedWitness.any (·.outcomes == [(head,false)])) "disjoint replay"
  expect (limited.distinguish excluded head).toOption.isNone "reported disjoint agreement"
  let renamed ← get (parse (src.replace "Original" "Replacement"))
  let [same] := (← get (Review.review full renamed "ok")).results | throw (IO.userError "no review")
  expect (same.witness.isNone && same.grounds.length == 2 &&
    same.grounds.all (fun (g,c) => c.disagreement.render == "?x" && c.witness.any (fun w =>
      w.before == (g.label == "Original") && w.before != w.after &&
      w.settings == [(.finding "x",true)]))) "ground-only amendment"
  let roster := fun members => parse ("type T = " ++ members ++
    "\ndefine allowed(t:T)\nunder Ordinary if t = t")
  let diff ← get (Review.review (← get (roster "a,b")) (← get (roster "b,c")) "allowed")
  expect (diff.removed == [⟨"allowed",["a"]⟩] && diff.added == [⟨"allowed",["c"]⟩] &&
    diff.results.map (·.target) == [⟨"allowed",["b"]⟩]) "roster change became a verdict"
  let dispatch ← load "dispatch"
  for options in [Law.Options.mk [] [] ["west"] [], {someOf := ["west"]}] do
    let answer ← get (dispatch.answer ⟨"deliver",["West"]⟩ options)
    expect (!answer.free.contains (.finding "west")) "leaked quantified finding"
    for on in Decision.settings answer.free do
      let both := on.contains (.finding "north") && on.contains (.finding "east")
      expect (answer.domain.eval on.contains != both) "wrong projected domain"
      unless both do expect (answer.condition.eval on.contains == on.isEmpty) "wrong projected answer"
  IO.println "amendments · domains, quantifiers, changed reasons, roster and disjoint comparisons"

end Tests.Review
