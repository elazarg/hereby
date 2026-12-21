import Tests.Support
import Law.LibraryProse
import Law.Prose

/-! Supplying a book with definitions and checking every original answer and ground. -/
namespace Tests.Composition

open Law
open Tests.Support

/-- Feed the old book just the answers to its original questions. Its
    conclusions and its clause applications must still agree, including
    their witnesses, for every admissible setting of this example. -/
private def projection (book detailed : Book) (supply : String) (interfaceOnly := false) : IO Nat := do
  let expanded ← get detailed.build
  let names := book.inputs.map Input.name
  let external := detailed.evidence.filter fun row => names.contains row.1.name
  let supplied := expanded.outputs.filter fun a => names.contains a.name
  expect (supplied.any (·.name == supply)) s!"missing {supply}"
  -- The interface includes original conclusions, direct grounds, and
  -- answers supplied to the old book. Private library queries can have
  -- independent coverage cells that none of these observations reads.
  let publicNames := book.relations.map Relation.name
  let answers := expanded.outputs.filter (publicNames.contains ·.name)
  let grounds := expanded.grounds.filter (publicNames.contains ·.head.name)
  let ports := if interfaceOnly then (supplied ++ answers).map Wire.cell ++ grounds.map Wire.ground
    else expanded.outputs.map Wire.cell
  let parameters := expanded.parameters ports
  -- A library may expose one outside answer per pair of dates. In a
  -- covered period none is reachable. Check each distinct guard over
  -- all admissible records before omitting its inactive fallback bits.
  let mut covered := []
  if interfaceOnly then
    let guards := parameters.filterMap fun
      | .provider gate _ => some gate
      | _ => none
    for gate in guards.eraseDups do
      if expanded.outputs.contains gate then
        if (← get (expanded.ask gate)) == .result true then covered := gate :: covered
  let ps := parameters.filter fun
    | .provider gate _ => !covered.contains gate
    | _ => true
  expect (ps.length ≤ 16) s!"too many settings for projection of {supply} ({ps.length} parameters)"
  let mut checked := 0
  for bits in Decision.settings ps do
    let w := fun p => Law.Options.base {} p || bits.contains p
    unless expanded.admissible.eval w do continue
    let actual := expanded.run w
    unless covered.isEmpty do
      let flip := expanded.run fun p => match p with
        | .provider gate _ => covered.contains gate || w p
        | _ => w p
      for port in ports do
        expect (flip port == actual port) s!"covered fallback changed {repr port}"
    let evidence := external ++ supplied.map fun a => (a,Expr.lit (actual (.cell a)))
    let old ← get ({book with evidence} : Book).build
    let expected := old.run w
    let ports := old.outputs.map Wire.cell ++ old.grounds.map Wire.ground
    for port in ports do
      expect (actual port == expected port) s!"{supply} changed {repr port}"
    checked := checked + 1
  expect (checked > 0) s!"empty comparison for {supply}"
  return checked

def parts : IO Unit := do
  let lex ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let loadPart := fun (name : String) => Compose.load ("examples/parts/" ++ name ++ ".parts")
  let mut checks := 0
  for (name,folder,provided) in [("survival","survivorship","established"),
      ("alternative","survivorship","established"),("gift","il-gift","דחה"),("deadline","il-gift","דחה"),
      ("charges","uk-land-charges","registered_before_completion"),("flight","eu-flight","extraordinary")] do
    let path := "cases/" ++ folder ++ "/rules.law"
    let book ← get (Text.read (← IO.FS.readFile path) (if folder == "il-gift" then lex else {}))
    let assembly ← loadPart name
    expect ((← get assembly.verify).all (·.2.passed)) s!"failed library contract for {name}"
    checks := checks + (← projection book assembly.book provided)
    discard <| get (Text.write assembly.book)
    let rows ← get (assembly.trace provided)
    for kind in ["supplies input  ·  book","interpretation","library","record"] do
      expect (rows.any (·.contains (kind ++ " · "))) s!"missing {kind} for {name}"
  expect (checks == 39) "changed number of example projections"
  let m ← get (← loadPart "survival").book.build
  check m "actually_survived(wife,husband)" "?wife_later"
  check m "correct(HusbandLast)" "¬?wife_later"
  check m "evidence.contested(HusbandLast)" "?letter_admitted"
  check m "proof.found(HusbandLast)" "¬?letter_admitted"
  check m "proof.found(WifeLast)" "never"
  check m "evidence.opposed(WifeLast)" "never"
  check m "survived(wife,husband)" "?letter_admitted"
  let alt ← get (← loadPart "alternative").book.build
  let diff ← get (m.distinguish alt ⟨"survived",["wife","husband"]⟩)
  expect (diff.render == "?letter_admitted") "standard should matter only on contested evidence"
  let proof ← get (m.distinguish alt ⟨"proof.found",["HusbandLast"]⟩)
  expect (proof == diff) "change in proof failed to reach the provision"
  let support ← get (m.distinguish alt ⟨"evidence.supported",["HusbandLast"]⟩)
  expect (support.render == "never") "policy changed the underlying testimony"
  let flight ← get (← loadPart "flight").book.build
  check flight "correct(Storm)" "?storm"
  check flight "extraordinary(F)" "?crew_admitted"
  check flight "compensation(F,250)" "¬?crew_admitted" {hide := ["storm"]}
  let gift ← get (← loadPart "gift").book.build
  check gift "expressed(Noa,טבעת)" "never"
  check gift "presumed(Noa,טבעת)" "(¬?notified ∨ ¬?reasonable)"
  check gift "presumed(Dan,טבעת)" "never"
  check gift "communicated(טבעת,reject,2)" "?notified"
  check gift "דחה(טבעת)" "(?notified ∧ ?reasonable)"
  check gift "נמסר(טבעת)" "always"
  check gift "due(טבעת,2)" "?reasonable"
  let deadline ← get (← loadPart "deadline").book.build
  check deadline "due(טבעת,1)" "never"
  check deadline "due(טבעת,2)" "always"
  check deadline "due(טבעת,3)" "never"
  check deadline "due(דירה,3)" "always"
  let changed ← get (gift.distinguish deadline ⟨"דחה",["טבעת"]⟩)
  expect (changed.render == "(?notified ∧ ¬?reasonable)") "timing outside the rejection"
  let charges ← get (← loadPart "charges").book.build
  check charges "clock.before(2,2)" "never"
  check charges "registered_at_completion(option)" "?simultaneous"
  check charges "registered_before_completion(option)" "?early"
  check charges "binds(option,bank)" "?early"
  let base ← get (Text.read "type T = a\ninput p(T) closed")
  let provider ← get (Text.read "define p(x:T)\nunder r if x = @a")
  let pair := fun (a b : Book) => [Compose.Part.mk .book "book" a,⟨.interpretation,"provider",b⟩]
  let fails := fun (ps : List Compose.Part) (names : List String) (msg : String) => do
    let .error e := Compose.assemble ps names | throw (IO.userError s!"expected {msg}")
    expect (e.contains msg) s!"expected {msg}, got {e}"
  fails (pair base provider) [] "explicit supply"
  let client := {base with categories := [("p","Event")]}
  fails (pair client provider) ["p"] "category mismatch"
  fails (pair client {provider with categories := [("p","Norm")]}) ["p"] "category mismatch"
  let matched ← get (Compose.assemble (pair client {provider with categories := [("p","Event")]}) ["p"])
  discard <| get matched.book.build
  let named ← get (Text.read "input p(receiver:T) closed")
  fails (pair named provider) ["p"] "role mismatch"
  fails (pair base (← get (Text.read "define p(x:U)\nunder r if x = @a"))) ["p"] "signature"
  fails (pair {base with evidence := [(⟨"p",["a"]⟩,.lit true)]} provider) ["p"] "recorded evidence"
  fails (pair {base with assumptions := [.call ⟨"p",[.value "a"]⟩]} provider) ["p"] "assumptions"
  fails [⟨.record,"facts",provider⟩] [] "record"
  fails [⟨.interpretation,"facts",← get (Text.read "yes p(a)")⟩] [] "in the record"
  fails [⟨.library,"support",← get (Text.read "define r()\nunder X if hidden()")⟩] [] "explicit input"
  fails [⟨.library,"facts",← get (Text.read "input p()\nyes p()")⟩] [] "cannot supply facts"
  IO.println s!"parts · four books, two proof standards, {checks} projections including all original grounds"

/-- Replacing a period assessment with a calculation must preserve every
    downstream answer and direct ground, even when the dates are incomplete. -/
def periods : IO Unit := do
  let comparePeriod := fun (folder base assembly supplied record : String) => do
    let root := "cases/" ++ folder ++ "/"
    let summary ← get (Text.read (← IO.FS.readFile (root ++ base ++ ".law")))
    let dated := (← Compose.load (root ++ assembly ++ ".parts")).book
    let facts ← get (Text.read record)
    projection summary {dated with evidence := dated.evidence ++ facts.evidence} supplied (interfaceOnly := true)
  let uk ← comparePeriod "uk-nullity" "rules" "dated" "within_three_years"
    "yes present(consent)
vary leave() = granted
vary wedding(20190301) = documented
vary instituted(20220301) = anniversary
vary instituted(20220302) = not anniversary"
  let mut checks := uk
  for (base,assembly) in [("rules","dated"),("general","general-dated")] do
    checks := checks + (← comparePeriod "us-amendment" base assembly "within_seven_years"
      "yes mode(XVIII,legislatures)
yes lapse_clause(XVIII)
yes three_fourths(XVIII,legislatures,19190116)
vary submitted(XVIII,19171218) = filed
yes mode(XXI,conventions)
yes lapse_clause(XXI)
yes three_fourths(XXI,conventions,19331205)
vary submitted(XXI,19330220) = timely
vary submitted(XXI,19171218) = not timely")
  expect (uk == 16 && checks == 48) s!"changed number of period projections to {checks}"
  IO.println s!"periods · {checks} settings, including incomplete dates, leave and repeal"

/-- Two directed questions about the same table. All endpoints have the
    same type, so positional type checking alone cannot detect reversal. -/
private def fieldMaps : IO Unit := do
  let rules ← get (Text.read "input outgoing(sender:P,recipient:P) closed
input incoming(receiver:P,source:P) closed
define follows(x:P,y:P)
  under Direct if outgoing(x,y) and incoming(y,x)
define known(x:P,y:P) when incoming(y,x)
  under Viewed if across every (incoming(y,x)) matching (incoming(y,x) with outgoing(x,y)) (incoming(y,x))")
  let spec ← get (Text.readContract "input incoming(receiver:P,source:P) closed
define agrees(p:P,q:P)
  under Agreement if (follows(p,q) and incoming(q,p)) or (not follows(p,q) and not incoming(q,p))")
  let t : Library.Template := {identity := "test.directed@1", sorts := ["P"],rules,contract := some spec}
  let args := [("P","Person"),("outgoing","sent"),("incoming","sent")]
  let direct := [("sender","from"),("recipient","to")]
  let inverse := [("source","from"),("receiver","to")]
  let use := fun p => t.useAs "mail" args [("day","Day")] (fields := [("outgoing",direct),("incoming",p)])
  let client := "type Day = first, second
type Person = Ada, Bo
input sent(day:Day,from:Person,to:Person) closed
yes sent(first,Ada,Bo)"
  let make := fun src i => Text.read src >>= fun b =>
    Compose.withLibraries [⟨.book,"client",b⟩] [] [] [i]
  let instance' ← get (use inverse)
  let assembled ← get (make client instance')
  let model ← get assembled.book.build
  check model "mail.follows(first,Ada,Bo)" "always"
  check model "mail.follows(first,Bo,Ada)" "never"
  check model "mail.follows(second,Ada,Bo)" "never"
  check model "mail.known(first,Ada,Bo)" "always"
  let [(_,report)] ← get assembled.verify | throw (IO.userError "missing field contract")
  expect report.passed "field order lost in a contract"
  let flat ← get (Text.write assembled.book)
  expect (flat.contains "when sent(day, x, y)" && flat.contains "matching (sent(day, x, y))")
    "field order lost inside coverage or report"
  bad (make client (← get (t.useAs "mail" args [("day","Day")]))) "role mismatch"
  bad (make client (← get (use inverse.reverse))) "role mismatch"
  bad (make (client.replace " closed" " open") instance') "input mode mismatch"
  bad (use inverse.tail) "exactly once"
  bad (use [("source","from"),("source","to")]) "exactly once"
  bad (use [("source","from"),("receiver","from")]) "distinct provider fields"
  bad (t.useAs "mail" args (fields := [("P",direct)])) "formal input"
  bad (t.useAs "mail" args (fields := [("outgoing",direct),("outgoing",direct)])) "repeated field map"
  let changed ← get (Text.readContract "input incoming(source:P,receiver:P) closed")
  bad ({t with contract := some changed}.useAs "mail" args (fields := [("incoming",inverse)]))
    "contract fields disagree"
  let separate ← get (Text.read "input nominates(x:Member,y:Candidate)
define eligible(x:Member,y:Candidate)
  under Standing if nominates(x,y)")
  let collapsed := fun spec =>
    Library.Template.useAs
      {identity := "elect@1", sorts := ["Member","Candidate"], rules := separate, contract := some spec} "vote"
      [("Member","Person"),("Candidate","Person"),("nominates","proposes")]
  bad (collapsed (← get (Text.readContract "input nominates(x:Candidate,y:Member)")))
    "signature mismatch for contract input nominates"
  bad (collapsed (← get (Text.readContract "define eligible(x:Candidate,y:Member)")))
    "signature mismatch for contract output eligible"

/-- A personal nomination tests identity across two roles. Preserving
    that test must not also license a transposed call. Check a clause
    and a quantified contract before substitution, then run both. -/
private def samePerson : IO Unit := do
  let rules := "input nominates(x:Member,y:Candidate)
define personal(x:Member,y:Candidate)
  under Own if nominates(x,y) and x = y"
  let property := "define exact()
  under Sound if every x:Member (every y:Candidate (not personal(x,y) or (x = y and nominates(x,y))))"
  let make := fun (src spec m c declarations : String) => do
    let t : Library.Template := {
      identity := "nomination@1", sorts := ["Member","Candidate"]
      rules := ← Text.read src, contract := some (← Text.readContract spec)}
    let i ← t.useAs "vote" [("Member",m),("Candidate",c),("nominates","proposes")]
    let client ← Text.read s!"type Person = Ada, Bo
{declarations}
input proposes(x:{m},y:{c}) closed
yes proposes(Ada,Ada)
yes proposes(Ada,Bo)"
    Compose.withLibraries [⟨.book,"client",client⟩] [] [] [i]
  for (m,c,decl) in [("Person","Person","kind Person = Entity"),
      ("Person","Person",""),("Voter","Nominee","role Voter = Person\nrole Nominee = Person")] do
    let a ← get (make rules property m c decl)
    let model ← get a.book.build
    check model "vote.personal(Ada,Ada)" "always"
    check model "vote.personal(Ada,Bo)" "never"
    let [(_,report)] ← get a.verify | throw (IO.userError "missing identity contract")
    expect report.passed "personal nomination contract"
    let swap := fun (s : String) => s.replace "nominates(x,y)" "nominates(y,x)"
    bad (make (swap rules) property m c decl) "argument 1"
    bad (make rules (swap property) m c decl) "argument 1"
  bad (make rules property "Person" "Other" "type Other = Ada, Bo") "expected Person"

def libraries : IO Unit := do
  fieldMaps
  samePerson
  let t ← Library.load "library/decision/majority.lib"
  let args := [("Voter","Member"),("Proposal","Motion"),("eligible","roll"),("favours","yesVote")]
  let a ← get (t.useAs "all" args)
  let fewer := args.map fun (x,y) => (x,if x == "eligible" then "cast" else y)
  let c ← get (t.useAs "present" fewer)
  let source := "type Motion = park
type Member = Ada, Bo, Cy
input yesVote(Member,Motion) closed
input cast(Member,Motion) closed
yes yesVote(Ada,park)
yes cast(Ada,park)
vary cast(Bo,park) = objects
define roll(x:Member,y:Motion)
under All if x = x"
  let make := fun (b : Book) (is : List Library.Instance) =>
    Compose.withLibraries [⟨.book,"client",b⟩] [] [] is
  let client ← get (Text.read source)
  let combined ← get (make client [a,c])
  let m ← get combined.book.build
  check m "all.passed(park)" "never"
  check m "present.passed(park)" "¬?objects"
  check m "present.passed(park)" "¬?objects" {repeal := ["all.Strict majority"]}
  check m "present.passed(park)" "never" {repeal := ["present.Strict majority"]}
  let reports ← get combined.verify
  expect (reports.length == 2 && reports.all (·.2.passed)) "contracts lost an instance"
  -- The client keeps its own record. Test declarations from one
  -- contract never enter the book or the next contract's vocabulary.
  let attach := fun attached => Compose.withLibraries [⟨.book,"client",client⟩] [] [] [a,c] attached
  let promise ← get (Text.read "define asserted()\nunder Claim if cast(@Bo,@park)")
  let second ← get (Text.read "define independent()\nunder Error if asserted()")
  bad (attach [("first",promise),("second",second)]) "contract for second"
  for line in ["assume cast(@Bo,@park)", "yes cast(Bo,park)"] do
    bad (attach [("filter",← get (Text.read line))]) "cannot supply evidence or assumptions"
  let extended ← get (attach [("first",promise),("copy",promise)])
  let checked ← get extended.verify
  expect (checked.length == 4 && (checked.drop 2).all (!·.2.passed)) "lost client checks"
  expect ((← get (Text.write extended.book)) == (← get (Text.write combined.book)))
    "verification narrowed the book"
  discard <| get (Text.write combined.book)
  bad (t.useAs "a" args.tail) "missing binding"
  bad (t.useAs "a" (("other","D") :: args)) "unknown parameter"
  bad (t.useAs "a" (args ++ args)) "duplicate binding"
  bad (t.useAs "a.b" args) "invalid instance"
  bad (make client [a,a]) "duplicate instance"
  bad (make (← get (Text.read (source ++ "\ninput all.extra()"))) [a]) "inside decision.majority"
  bad (make (← get (Text.read (source.replace "yesVote(Member,Motion)" "yesVote(Motion,Member)"))) [a])
    "signature mismatch"
  -- The same concept can be used under different outer keys. A
  -- contract using unredeclared ports must follow the client key too.
  let lost ← Compose.load "examples/parts/lost.parts"
  let hearing ← Compose.load "examples/contexts/hearings.parts"
  get (Library.checkIdentities (lost.instances ++ hearing.instances))
  for assembly in [lost,hearing] do
    let [(_,report)] ← get assembly.verify | throw (IO.userError "missing duty contract")
    expect (report.passed && report.properties.length == 2) "duty contract missed its context"
  let hm ← get hearing.book.build
  check hm "court.met(second,warning)" "never"
  check hm "court.unmet(second,warning)" "never"
  let duty ← Library.load "library/performance.lib"
  let ports := [("Subject","Item"),("required","finder_duty"),("conforms","qualifying_act")]
  bad (duty.useAs "q" ports [("subject","Item")]) "duplicate role"
  let localBook := (← Compose.load "cases/il-lost/core.parts").book
  -- Replay §§2–3 with the same notice record and supplied answers about
  -- abandonment, returns by each finder and receipt by each person.
  expect ((← projection localBook lost.book "abandoned_for_value") == 1024)
    "changed number of ownership and conduct records"
  bad (make localBook [← get (duty.useAs "q" ports [("other","Item")])]) "signature mismatch"
  let swappedPorts := [("Subject","Item"),("required","qualifying_act"),("conforms","finder_duty")]
  bad (make localBook [← get (duty.useAs "q" swappedPorts [("finder","Person")])]) "expected Obligation"
  -- Two obligations can have the same signature. Only a separate client
  -- property notices that we assessed return against a police demand.
  let wrong := ports.map fun (k,v) => (k,if k == "required" then "must_hand_to_police" else v)
  let policeClient ← get (Text.read "yes took(שעון,לוי)
define must_hand_to_police(finder:Person,i:Item)
  under Projection if must_hand_to_authority(finder,i,@IsraelPolice)
category must_hand_to_police = Obligation")
  let instance' ← get (duty.useAs "finder" wrong [("finder","Person")])
  let misbound ← get (Compose.withLibraries [⟨.book,"rules",localBook⟩,⟨.book,"client",policeClient⟩] [] [] [instance'])
  let spec ← get (Text.read (← IO.FS.readFile "cases/il-lost/finder.contract"))
  expect ((← get misbound.verify).all (·.2.passed)) "library has a defective partition"
  let verdict ← get ((← get misbound.book.elaborate).verify spec)
  expect (!verdict.passed && verdict.lines.any (·.contains "return_suffices("))
    "client failed to detect the wrong duty"
  let altered ← get (Text.read ((← IO.FS.readFile "library/decision/majority.law").replace " > " " >= "))
  let t' := {t with rules := altered}
  let weaker ← get (t'.useAs "loose" fewer)
  bad (make client [a,weaker]) "conflicting definitions"
  let [(_,result)] ← get (← get (make client [weaker])).verify | throw (IO.userError "no contract")
  expect (!result.passed && result.lines.any (·.contains "loose.sound(park)")) "tie was admitted silently"
  let shadow := fun (s : String) => Text.read s >>= fun b =>
    Library.Template.useAs {identity := "test.hidden@1", sorts := [], rules := b} "h" []
  bad (shadow "define leak()\nunder Read if roll()") "explicit input"
  bad (shadow "define leak()\nunder Read if size Member = 3") "undeclared library sort"
  bad (shadow "assume 1 = 1") "cannot supply facts"
  bad (shadow "yes a()") "cannot supply facts"
  let swapped ← get (Text.read "input edge(A,B)\ndefine reaches(x:A,y:B)\nunder R if edge(y,x)")
  let collapsed ← get (Library.Template.useAs {identity := "test.edges@1", sorts := ["A","B"], rules := swapped}
    "graph" [("A","P"),("B","P"),("edge","pair")])
  bad (make (← get (Text.read "type P = p\ninput pair(P,P) closed")) [collapsed]) "expected A"
  let pattern ← get (Text.read "unit Coin = crown
type Tag = valid
input seen(who:P)
category seen = Event
define known(x:P) when seen(x)
under K if across every (seen(x)) matching (seen(x) with seen(x)) (seen(x))
define applied(x:P)
under L if applies \"K\" known(x) and sum y:P, n:Coin (seen(y)) - 1:Coin >= 0:Coin and some z:Tag (z = @valid)")
  let typed : Library.Template := {identity := "test.scoped@1", sorts := ["P","Coin"], rules := pattern}
  let inst ← get (typed.useAs "one" [("P","Who"),("Coin","Price"),("seen","appears")])
  let base := "type Who = Jo\ntype Price = 2\nunit Price = crown\ninput appears(who:Who) closed\ncategory appears = Event\nyes appears(Jo)"
  let link := fun s => Text.read s >>= fun b => make b [inst]
  bad (link (base.replace "crown" "other")) "unit Price = crown"
  bad (link (base.replace "Event" "Fact")) "expected Event"
  bad (link (base.replace "who:" "other:")) "role mismatch"
  let detailed ← get (link base)
  let model ← get detailed.book.build
  check model "one.applied(Jo)" "always"
  check model "one.applied(Jo)" "never" {repeal := ["one.K"]}
  let flat ← get (Text.write detailed.book)
  expect (flat.contains "one.Tag" && flat.contains "1:Price" && flat.contains "matching (appears(x))")
    "renaming missed a nested reference"
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let order ← Library.load "library/order.lib"
  let days ← get (order.useAs "clock" [("Time","Day")])
  let calendar : Compose.Assembly :=
    {book := {days.rules with domains := [("Day",["1","2"])]}, instances := [days]}
  let clock ← calendar.vocabulary "he" grammar
  expect (clock.fields.lookup "clock.before" == some [("u","Day"),("v","Day")] &&
    (clock.sources.lookup "clock.before").map (·.key) == some "before(u:Time, v:Time)")
    "qualification changed the field names or lost the library vocabulary"
  discard <| get (clock.publish calendar.book)
  -- One concept, two standards of compliance, two languages per standard.
  let notice ← Compose.load "library/legal/notice.parts"
  let receipt ← Compose.load "library/legal/receipt.parts"
  let court ← Compose.load "cases/us-hearsay/assessment.parts"
  get (Library.checkIdentities (lost.instances ++ court.instances ++ notice.instances ++ receipt.instances))
  for (client,met,unmet,en,he) in
      [(notice,"?sent","¬?sent","was sent","נשלחה הודעה"),
       (receipt,"never","always","was received","התקבלה הודעה")] do
    let [(_,report)] ← get client.verify | throw (IO.userError "missing notice contract")
    expect report.passed "notice contract failed"
    let model ← get client.book.build
    check model "חובה.met(א)" met
    check model "חובה.unmet(א)" unmet
    check model "חובה.met(ב)" "never"
    check model "חובה.unmet(ב)" "never"
    for (lang,phrase) in [("en",en),("he",he)] do
      let v ← client.vocabulary lang grammar
      let page ← get (v.publish client.book)
      expect (page.contains phrase) "notice projection lost its conduct binding"
  for file in ["council","participants","trustees","panels"] do
    let assembly ← Compose.load ("examples/decision/" ++ file ++ ".parts")
    expect ((← get assembly.verify).all (·.2.passed)) "library contract failed"
    for lang in ["en","he"] do
      let v ← assembly.vocabulary lang grammar
      discard <| get (v.publish assembly.book)
  IO.println "libraries · qualified bindings, nested syntax, independent switches, contracts and two languages"

end Tests.Composition
