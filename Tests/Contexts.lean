import Tests.Support
import Law.LibraryProse
import Law.Prose
import Law.Projection

/-! Context bindings, shared evidence and links between statutes. -/
namespace Tests.Contexts

open Law
open Tests.Support

/-- Run the original book separately for every context. Extract its local
    input tables from the expanded run and compare all heads and witnesses. -/
private def checkContexts (original expanded : Book) (keys : List (List String))
    (shared : List String := []) : IO Nat := do
  let full ← get expanded.build
  let params := full.parameters (full.outputs.map Wire.cell)
  expect (params.length ≤ 16) "too many settings for context check"
  let mut checks := 0
  for bits in Decision.settings params do
    let world := fun p => Law.Options.base {} p || bits.contains p
    unless full.admissible.eval world do continue
    let actual := full.run world
    for key in keys do
      let extend := fun (a : Atom) => if shared.contains a.name then a else {a with args := key ++ a.args}
      let mut facts := #[]
      for i in original.inputs do
        let mut rows := [[]]
        for s in i.sorts do
          let some xs := original.domains.lookup s | throw (IO.userError "missing domain")
          rows := rows.flatMap fun args => xs.map fun x => args ++ [x]
        for args in rows do
          let a := Atom.mk i.name args
          facts := facts.push (a,Expr.lit (actual (.cell (extend a))))
      let one ← get ({original with evidence := facts.toList} : Book).build
      let old := one.run fun p => match p with
        | .provider gate subject => world (.provider (extend gate) (extend subject))
        | _ => world p
      for a in one.outputs do
        expect (old (.cell a) == actual (.cell (extend a))) s!"answer leaked across {key} for {a}"
      for g in one.grounds do
        expect (old (.ground g) == actual (.ground {g with head := extend g.head}))
          s!"changed grounds in {key} for {g.label}"
      checks := checks + 1
  return checks

def contexts : IO Unit := do
  let gift := (← Compose.load "examples/contexts/gifts.parts").book
  let hearing := (← Compose.load "examples/contexts/hearings.parts").book
  let lex ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let g ← get (Text.read (← IO.FS.readFile "cases/il-gift/rules.law") lex)
  let h := (← Compose.load "cases/us-hearsay/assessment.parts").book
  let people := (gift.domains.lookup "Person").getD []
  let pairs := people.flatMap fun x => people.map fun y => [x,y]
  let ng ← checkContexts g gift pairs ["בלי_דין_מיוחד","בכתב"]
  let nh ← checkContexts h hearing [["first"],["second"]]
  expect (ng == 48 && nh > 0) "empty slice comparison"
  let m ← get gift.build
  check m "הסכמה(Bo,Ari,מלגה)" "never"
  check m "completed(טבעת)" "?ari_to_noa"
  check m "handed_over(טבעת)" "always"
  check m "הקניה(Ari,Dan,טבעת)" "?ari_to_dan"
  check m "נגמרה(Ari,Dan,טבעת)" "never"
  check m "נמסר(Bo,Noa,טבעת)" "never"
  check m "due(Ari,Dan,טבעת,2)" "always"
  check m "דחה(Ari,Dan,טבעת)" "always"
  check m "דחה(Dan,Ari,טבעת)" "never"
  check m "דחה(Ari,Noa,טבעת)" "never"
  check m "רשאי_לחזור(Ari,Noa,מלגה)" "always"
  for promise in ["ראשונה","שנייה"] do
    check m s!"טעונה_מסמך(Ari,Noa,{promise},מלגה)" "always"
    let answer := if promise == "ראשונה" then "always" else "never"
    check m s!"מקיימת_דרישת_כתב(Ari,Noa,{promise},מלגה)" answer
    check m s!"רשאי_לחזור_בו(Ari,Noa,{promise},מלגה)" answer
  check m "תועדה(Ari,Dan,ראשונה)" "never"
  check m "תועדה(Bo,Noa,ראשונה)" "never"
  check m "ויתר_בכתב(Ari,Noa,ראשונה)" "never"
  let docs := (← Compose.load "examples/contexts/documents.parts").book
  for (field,common) in [("ה","מכתב"),("ס","שנייה")] do
    let report ← get (Projection.check docs "רשאי_לחזור" ["מעגן." ++ field])
    let some pair := report.difference | throw (IO.userError s!"lost the need for {field}")
    expect (report.records == 3 && report.summaries == 2 && pair.summary == [s!"מעגן({common})"] &&
      pair.question == "רשאי_לחזור(מלגה)" && pair.first.holds != pair.second.holds)
      s!"wrong witness after dropping {field}"
  check m "כלפי_הנותן(Ari,Noa,ראשון)" "never"
  check m "כלפי_הנותן(Dan,Noa,ראשון)" "always"
  check m "כלפי_בן_משפחה(Ari,Noa,ראשון)" "always"
  check m "כלפי_בן_משפחה(Bo,Noa,ראשון)" "never"
  check m "כלפי_בן_משפחה(Ari,Bo,ראשון)" "never"
  check m "כלפי_בן_משפחה(Ari,Noa,שני)" "never"
  let cols := ["delivered.sender","delivered.receiver"]
  for dropped in [cols,[cols.head!],[cols.getLast!]] do
    let r ← get (Projection.check gift "completed" dropped)
    expect (r.records == 3 && r.difference.isSome) "missed the participant"
  let keep ← get (Projection.check gift "handed_over" cols)
  expect (keep.records == 3 && keep.summaries == 1 && keep.difference.isNone) "lost a handover"
  let request ← get (Projection.check hearing "instruct" ["timely_request.hearing"])
  let some d := request.difference | throw (IO.userError "lost the hearing")
  expect (d.summary == ["timely_request(warning)"] && d.question == "instruct(first, warning)" &&
    d.first.holds != d.second.holds) "bad hearing witness"
  let safe ← get (Projection.check hearing "hearsay" ["timely_request.1"])
  expect (safe.difference.isNone && safe.summaries == 4) "the request changed hearsay"
  expect (Projection.check hearing "outside" ["timely_request.typo"]).toOption.isNone "unknown role"
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let terms ← ["parties","delivery","order","brief-gifts"].mapM fun f => IO.FS.readFile ("views/" ++ f : String)
  for lang in ["en","he"] do
    let v ← get (Prose.vocabularyFrom lang grammar terms)
    let (page,blocks) ← get (v.inspect gift)
    let full ← get (Prose.vocabularyFrom lang grammar (terms.take 3))
    expect (page != (← get (full.publish gift))) "short wording had no effect"
    let ps := blocks.flatMap (·.parts)
    let some hand := ps.find? (·.code == "delivered(donor, donee, ד)") | throw (IO.userError "no handover")
    let inherited := ps.filter fun p => p.node.startsWith (hand.node ++ ".") && p.kind == "implicit"
    expect (inherited.map (·.slot) == [1,2] && inherited.all (·.target.contains ".head."))
      "implicit arguments lost their binders"
    let compact := {v with style := ← get (Prose.Style.select "compact")}
    let (reading,short) ← get (compact.inspect gift)
    discard <| get (Text.checkRecovery gift (← get (v.read reading)))
    let some branch := short.find? (fun b => b.parts.any (·.code == "5ג התנהגות מחפירה"))
      | throw (IO.userError "missing conduct ground")
    let some op := branch.parts.find? (·.kind == "or") | throw (IO.userError "lost disjunction")
    let edited := reading.replace (" " ++ op.text ++ " ") (" " ++ v.word "and" ++ " ")
    let amended ← get (v.read edited)
    check (← get amended.build) "רשאי_לחזור(Ari,Noa,מלגה)" "never"
    let rhs := branch.parts.filter (·.node.startsWith (op.node ++ ".r"))
    -- Both alternatives name the donor. Only the actor comes from the
    -- heading and the incident from the other side of the disjunction.
    for side in [".l", ".r"] do
      expect (branch.parts.any fun p => p.node == op.node ++ side ++ ".1" &&
        p.kind == "role" && p.code == "donor:Person" && p.target.endsWith ".head.1")
        "a direction lost its explicit donor"
    expect (rhs.any (fun p => p.change.any fun e => e.rules == ["headings","coordination"]) &&
      rhs.any (fun p => p.slot == 3 && p.antecedent == op.node ++ ".l.3") &&
      (rhs.filter (·.kind == "implicit")).map (·.slot) == [2,3]) "lost shared incident or actor"
    let testBook ← get (Text.read "type Person = Ada, Bo
type דבר = טבעת
input delivered(sender:Person,receiver:Person,item:דבר) closed
define completed(ד:דבר)
under Witness for donor:Person,donee:Person if delivered(donor,donee,ד)
define נמסר(donor:Person,donee:Person,ד:דבר)
under Reversed if delivered(donee,donor,ד)")
    let (_,explicit) ← get (v.inspect testBook)
    expect (!(explicit.flatMap (·.parts)).any (·.kind == "implicit")) "captured a witness or reversed pair"
  reject "type T = x\ninput r(a:T,a:T) closed" "duplicate role"
  let localBook ← get (Text.read "type T = x\ninput r(T) closed\nyes r(x)")
  expect (localBook.inContext [("who","T")]).toOption.isNone "silently copied evidence across contexts"
  IO.println s!"contexts · {ng} gift and {nh} hearing slices, projections and both readings"

def contextInterfaces : IO Unit := do
  IO.FS.withTempDir fun dir => do
    let load := fun (manifest client : String) => do
      IO.FS.writeFile (dir / "client.law") client
      IO.FS.writeFile (dir / "test.parts") (manifest ++ "\ninterpretation client.law")
      Compose.load (dir / "test.parts")
    let rejectUse := fun (manifest client msg : String) => do
      let err ← try
        discard <| load manifest client
        pure ""
      catch e => pure e.toString
      expect (err.contains msg) s!"expected {msg}, received {err}"
    IO.FS.writeFile (dir / "rules.law") "input report() open
input admitted() closed
define eligible()
under Accepted if admitted() and report()
define result()
under Adopt if eligible()"
    IO.FS.writeFile (dir / "record.law") "type Stage = trial, appeal
type Use = truth, notice
yes act.admitted(trial,notice)
yes act.admitted(appeal,notice)"
    let plan := "book rules.law as act within stage:Stage use:Use varying admitted
record record.law"
    let limited := plan ++ "\nexpose act.result at trial notice"
    let good := "define usable()\nunder Client if act.result(@trial,@notice)"
    let wrong := good.replace "@trial" "@appeal"
    let a ← load limited good
    let m ← get a.book.build
    check m "usable()" "awaiting act.report()"
    check m "act.eligible(appeal,notice)" "awaiting act.report()"
    check m "act.result(trial,truth)" "never"
    expect ((← get (a.trace "usable")).any (·.contains "expose act.result at trial notice"))
      "trace lost the context restriction"
    -- Both stages give the very same answer. Only the boundary distinguishes them.
    check (← get (← load plan wrong).book.build) "usable()" "awaiting act.report()"
    rejectUse limited wrong "Client calls act.result(@appeal, @notice)"
    rejectUse limited (good.replace "result" "eligible") "unexposed output"
    rejectUse limited "define test(s:Stage)\nunder Dynamic if act.result(s,@notice)" "literal context"
    rejectUse limited "define test() when act.result(@trial,@truth)\nunder Guard if act.report()" "coverage of test"
    rejectUse limited "assume act.result(@trial,@truth)" "assumption 1"
    rejectUse limited "define count_test()\nunder T if count s:Stage (act.result(s,@notice)) > 0" "T calls"
    rejectUse limited "define ground()\nunder G if applies \"act.Adopt\" act.result(@appeal,@notice)" "G calls"
    rejectUse limited "define test()\nunder View if across some record matching (act.result(@trial,@notice) with act.result(@appeal,@notice)) (act.report())" "View calls"
    for (row,msg) in [("act.report at trial notice","unknown output"),("act.result at trial","expects context"),
        ("act.result at trial sale","unknown use value"),("act.result at trial notice","repeated expose"),
        ("usable at trial","has no context"),("act.result at","expected expose")] do
      rejectUse (limited ++ "\nexpose " ++ row) good msg
    let both ← load (limited ++ "\nexpose act.result at appeal notice") wrong
    get (Text.checkRecovery (← load plan wrong).book both.book)
    -- An imported contract refers to shared ports both directly and via
    -- library outputs. A binding cannot give one provider two policies.
    for f in ["evidence.lib","evidence.law","evidence.contract"] do
      IO.FS.writeFile (dir / f) (← IO.FS.readFile ("library/" ++ f))
    let lib := "use evidence.lib as proof within stage:Stage sharing reports disputes
bind proof.Source Source
bind proof.Issue Issue
bind proof.reports supports
bind proof.disputes denies
bind proof.admitted accepted
expose proof.supported at trial"
    let data := "type Source = log
type Issue = notice
type Stage = trial, appeal
input supports(Source,Issue) closed
input denies(Source,Issue) closed
input accepted(stage:Stage,Source) closed
define found()
under Source if proof.supported(@trial,@notice)"
    let inst ← load lib data
    expect ((← get inst.verify).all (·.2.passed)) "shared ports in a library contract"
    let inverse ← load (lib.replace "sharing reports disputes" "varying admitted") data
    get (Text.checkRecovery inst.book inverse.book)
    rejectUse lib (data.replace "@trial" "@appeal") "literal context"
    rejectUse (lib.replace "sharing reports disputes" "varying accepted") data "unknown varying input accepted"
    rejectUse (lib.replace "admitted accepted" "admitted supports") data "cannot both share and vary"
    let aliasPlan := lib.replace "disputes denies" "disputes supports"
    let contract ← IO.FS.readFile (dir / "evidence.contract")
    let port := "input reports(Source,Issue) closed"
    let headers := port ++ "\ninput disputes(Source,Issue) closed\n"
    IO.FS.writeFile (dir / "evidence.contract") (headers ++ contract)
    let aliased ← load aliasPlan data
    let [(_,report)] ← get aliased.verify | throw (IO.userError "expected one contract")
    expect (report.passed && report.signatures == 4) "identical mapped signatures should coincide"
    IO.FS.writeFile (dir / "evidence.contract") (port ++ "\n" ++ headers ++ contract)
    rejectUse aliasPlan data "duplicate declaration in contract"
    IO.FS.writeFile (dir / "evidence.contract") (contract ++ "\ndefine leak()\nunder Leak if stage = @trial")
    rejectUse lib data "capture role stage"
    -- Adding a key cannot rescue an unbound role in the original source.
    for text in ["define p()\nunder E if stage = @trial", "define p()\nunder N if stage > 1",
        "define p() when q(stage)\nunder C if q(@trial)", "assume q(stage)"] do
      let b ← get (Text.read text)
      let .error msg := b.inContext [("stage","Stage")] | throw (IO.userError "context captured stage")
      expect (msg.contains "capture role stage") msg
  IO.println "context interfaces · shared evidence, literal entry points and library contracts"

def statutes : IO Unit := do
  let independent ← Compose.load "examples/statutes/independent.parts"
  let m ← get independent.book.build
  let first := Atom.mk "first.effective" []
  let second := Atom.mk "second.effective" []
  check m first.text "always"
  check m second.text "?order"
  check m first.text "always" {repeal := ["second.1 commencement"]}
  check m second.text "?order" {repeal := ["first.1 commencement"]}
  let [(g,hit)] ← get (m.why first) | throw (IO.userError "expected exactly one ground")
  expect (g.label == "first.1 commencement" && hit == .result true) "lost the first ground"
  let linked ← Compose.load "examples/statutes/linked.parts"
  for lang in ["en","he"] do
    let v ← linked.vocabulary lang (← IO.FS.readFile "lexicons/grammar")
    discard <| get (v.publish linked.book)
    discard <| get (v.publish independent.book)
  let n ← get linked.book.build
  check n second.text "?first.gazetted"
  check n second.text "never" {repeal := ["first.1 commencement"]}
  check n first.text "?first.gazetted" {repeal := ["second.1 commencement"]}
  let trace ← get (linked.trace second.name)
  for file in ["first.law as first","second.law as second","link.law","publication.law as first"] do
    expect (trace.any (·.contains file)) s!"lost origin {file}"
  IO.FS.withTempDir fun dir => do
    let assemble := fun (src : String) => do
      IO.FS.writeFile (dir / "test.parts") src
      Compose.load (dir / "test.parts")
    let invalid := fun (src msg : String) => do
      let result ← try
        let a ← assemble src
        pure (a.book.build.map fun _ => ())
      catch e => pure (.error e.toString)
      let .error e := result | throw (IO.userError s!"expected {msg}")
      expect (e.contains msg) e
    IO.FS.writeFile (dir / "rule.law") "type Person = Ada
role Applicant = Person
input seen(Applicant)
input disputed(Applicant)
input confirmed(Applicant)
input registered(Applicant) closed
input missing(Applicant) open
vary seen(Ada) = vote
vary disputed(Ada) = not vote
vary confirmed(Ada) = report
assume count x:Applicant (disputed(x) or confirmed(x)) = 1
define effective(x:Applicant) when registered(x)
under \"1. commencement\" if seen(x)
category effective = Status
define reason(x:Applicant)
under Ground if applies \"1. commencement\" effective(x)
define possible()
under Possible if across some (seen(@Ada)) (some x:Applicant (reason(x)))"
    IO.FS.writeFile (dir / "record.law") "yes registered(Ada)"
    IO.FS.createDir (dir / "rules")
    IO.FS.writeFile (dir / "rules" / "module.parts") "include inner.parts"
    IO.FS.writeFile (dir / "rules" / "inner.parts") "book ../rule.law as x"
    let nested ← assemble "include rules/module.parts\nrecord record.law as x"
    check (← get nested.book.build) "x.effective(Ada)" "?x.vote"
    expect ((← get (nested.trace "x.effective")).any (·.contains "rules/../rule.law as x"))
      "lost origin of included part"
    invalid "include rules/module.parts\ninclude rules/module.parts" "duplicate domain"
    invalid "include rules/module.parts as z" "expected include PATH"
    IO.FS.writeFile (dir / "rules" / "inner.parts") "include ../test.parts"
    invalid "include rules/module.parts" "circular manifest inclusion"
    let a ← assemble "book rule.law as x\nbook rule.law as y\nrecord record.law as x"
    let both ← get a.book.build
    let domain ← get both.possible
    for on in Decision.settings (["x.vote","x.report","y.vote","y.report"].map Parameter.finding) do
      let valid := fun (owner : String) => !on.contains (.finding (owner ++ ".vote")) ||
        on.contains (.finding (owner ++ ".report"))
      expect (domain.eval on.contains == (valid "x" && valid "y")) "assumptions leaked across books"
    check both "x.effective(Ada)" "?x.vote"
    check both "x.reason(Ada)" "never" {repeal := ["x.1. commencement"]}
    -- Only the vote varies. A positive vote still needs its own report.
    check both "x.possible()" "?x.report"
    check both "y.effective(Ada)" "y.effective(Ada) awaiting y.registered(Ada)"
    expect (a.book.category "x.effective" == "Status" && a.book.carrier "y.Applicant" == "y.Person")
      "lost category or role carrier"
    let source ← get (Text.write a.book)
    get (Text.checkRecovery a.book (← get (Text.read source)))
    expect (source.contains "vary y.disputed(Ada) = not y.vote" && source.contains "input x.missing")
      "lost finding, sign or input"
    invalid "book rule.law\nbook rule.law" "duplicate domain"
    invalid "book rule.law as a.b" "invalid part name"
    invalid "book rule.law as a as b" "repeated part name"
    IO.FS.writeFile (dir / "audit.law") "define supported(x:x.Applicant)
under Test if applies \"x.1. commencement\" x.effective(x)
define missing(x:x.Applicant)
under Pending if x.missing(x)
define section.one()
under Local if some x:x.Applicant (supported(x))
define via_section()
under Link if applies \"Local\" section.one()"
    let audit ← assemble "book audit.law as z\nrecord record.law as x\nbook rule.law as x"
    let shared ← get audit.book.build
    check shared "z.via_section()" "?x.vote"
    check shared "z.via_section()" "never" {repeal := ["z.Local"]}
    check shared "z.missing(Ada)" "awaiting x.missing(Ada)"
    IO.FS.writeFile (dir / "fees.law") "type Fees = 10
unit Fees = Amount
define enough(a:Amount, f:Fees)
under Test if a < f"
    IO.FS.writeFile (dir / "amount.law") "type Amount = 5"
    let money ← assemble "book fees.law as fund\nrecord amount.law as fund"
    check (← get money.book.build) "fund.enough(5,10)" "always"
    invalid "book fees.law as fund\nrecord amount.law" "fund.Amount"
    IO.FS.writeFile (dir / "clock.law") "type Day = 1, 2
point Day = day
input listed(Day) closed
input active() closed
define valid(t:Day)
under Later if active() and listed(t) and clock.before(@1,t)"
    IO.FS.writeFile (dir / "people.law") "type Person = Ada, Bo
yes act.active(Ada)
yes act.listed(2)"
    for f in ["order.lib","order.law","order.contract"] do
      IO.FS.writeFile (dir / f) (← IO.FS.readFile ("library/" ++ f))
    invalid "book clock.law as clock\nuse order.lib as clock" "both a part and a library"
    let plan := "book clock.law as act within owner:Person sharing listed
record people.law
use order.lib as clock
bind clock.Time act.Day"
    let calendar ← assemble plan
    let inverse ← assemble (plan.replace "sharing listed" "varying active")
    get (Text.checkRecovery calendar.book inverse.book)
    for (option,msg) in [("varying","requires a context"),("varying active active","repeated varying"),
        ("varying act.active","unknown varying input"),("varying valid","unknown varying input"),
        ("sharing active listed","expects 0 arguments")] do
      invalid (plan.replace "sharing listed" option) msg
    invalid "book clock.law varying active" "requires a context"
    let clock ← get calendar.book.build
    check clock "act.valid(Ada,2)" "always"
    check clock "act.valid(Bo,2)" "never"
    expect (calendar.book.annotation "act.Day" == some (.point "day")) "renamed an external axis"
  IO.println "statutes · namespace isolation, links, attribution, coverage, units and recovery"

end Tests.Contexts
