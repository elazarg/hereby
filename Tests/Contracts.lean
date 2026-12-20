import Tests.Support
import Law.Choice
import Law.Compose

/-! Role and unit checks, client contracts, duties and allocation. -/
namespace Tests.Contracts

open Law
open Tests.Support

private def contractCoverage (b : CheckedBook) (contract : Book) : IO Unit := do
  bad (b.verify {}) "empty contract"
  bad (Text.readContract "# missing obligations") "empty contract"
  let unitOnly ← get (b.verify (← get (Text.read "unit Amount = crown")))
  expect (unitOnly.passed && unitOnly.declarations == ["unit Amount = crown"] &&
    unitOnly.properties.isEmpty) "omitted a unit-only obligation"
  let plan ← get (b.prepareContract contract)
  let model ← get (← get (← get plan.request).reference).expand
  let first :: second :: rest := model.outputs | throw (IO.userError "missing test tuples")
  let damaged := fun outputs => plan.check (m := IO) {model with outputs} (fun _ => pure none)
  bad (← damaged (second :: rest)) "property tuples"
  bad (← damaged (first :: first :: rest)) "duplicate property tuple"
  bad (← damaged ({first with name := "other"} :: second :: rest)) "property tuples"
  bad (← damaged ({first with args := []} :: second :: rest)) "wrong arity"
  let outside := {first with args := "Unknown" :: first.args.drop 1}
  bad (← damaged (outside :: second :: rest)) "outside Sender"
  let bogus ← plan.check model (fun _ => pure (some []))
  bad bogus "failed witness replay"

def typedBooks : IO Unit := do
  let src ← IO.FS.readFile "examples/typed/delivery.law"
  let book ← get (Text.read src)
  let b ← get book.elaborate
  let m ← get book.build
  check m "owes(Ada,Bo,Box,10)" "¬?later"
  check m "owes(Ada,Bo,Box,15)" "?later"
  let bad := fun x y msg => reject (src.replace x y) msg
  bad "delivered(s,r,p,t)" "delivered(r,s,p,t)" "delivered argument 1"
  bad "5:Rate" "5:Amount" "cannot compare crown with crown * day"
  bad "1:Days" "1:Date" "point on day + point on day"
  bad "t - 1:Date" "t + 1:Days" "cannot multiply"
  bad "t >" "s >" "is a role"
  bad "crown / day" "crown//day" "expected a unit name"
  bad "crown / day" "crown /" "expected a unit name"
  bad "crown / day" "crown / 1" "only a leading 1"
  bad "crown / day" "crown / \"\"" "expected a nonempty quoted unit name"
  bad " = Event" " = Event\ncategory delivered = Fact" "duplicate predicate category"
  bad "type Person" "type Sender = Ada\ntype Person" "already has a domain"
  bad "Sender = Person" "Sender = Missing" "needs a base domain"
  let minimal := "type Day = 1\ntype Money = 2\ndefine wrong(d:Day,m:Money)\nunder Mixed if "
  for q in ["d < m","d + m = 7","d = m","d < count x:Day (x = d)"] do
    reject (minimal ++ q) "wrong under Mixed"
  reject "type Id = 1\nkind Id = Entity\ndefine q(i:Id)\nunder R if i > 0" "has kind Entity"
  reject "type T = x\nunit T = metre" "not a natural amount"
  let same ← get (parse (src ++ "\ndefine self(s:Sender,r:Recipient)\nunder Match if s = r"))
  check same "self(Ada,Ada)" "always"
  check same "self(Ada,Bo)" "never"
  let unit := fun s => Text.measure s >>= b.measure
  for (q,want) in [("1:Date + 1:Days","point on day"),("1:Date - 4:Date","day"),
      ("5:Rate * (4:Date - 1:Date)","crown"),("size Sender * 5:Rate","crown / day"),
      ("sum a:Amount (owes(Ada,Bo,Box,a))","crown")] do
    expect ((← get (unit q)).render == want) s!"wrong inferred unit for {q}"
  for q in ["sum t:Date (t > 1)","1:Days - 3:Date","size Sender + 1:Days","2:Days + 3:Amount"] do
    expect (book.value (← get (Text.measure q))).toOption.isNone s!"accepted {q}"
  let values ← get (book.value (← get (Text.measure "5:Rate * (1:Date - 4:Date)")))
  expect (values.map Prod.fst == [-15]) "lost signed difference"
  let script ← IO.FS.readFile "examples/typed/delivery.contract"
  let contract ← get (Text.read script)
  let verified ← get (b.verify contract)
  expect (verified.passed && verified.signatures == 2 && verified.properties.length == 2) "contract did not check both properties"
  contractCoverage b contract
  let emitted ← get (Text.write b.contract)
  discard <| get (b.verify (← get (Text.read emitted)))
  -- A complete export preserves the dimensions of client expressions,
  -- including inferred axes whose names need quoting in the unit grammar.
  let price := r#"type Price = 1, 2
type Quantity/day = 3
type 1 = 4
type Rate = 5
unit Rate = "Quantity/day"/"1"
type Code = 01
type Person = Ada, Bo
role Seller = Person
define cost(n:Price)
  under "Price" if n = @1
"#
  let priced := fun annotation => (Text.read (price ++ annotation)).bind Book.elaborate
  let original ← get (priced "")
  let full ← get (Text.read (← get (Text.write original.contract)))
  let client ← get full.elaborate
  expect (full.sorts.length == 5 && full.categories == [("cost","Proposition")])
    "the export should contain only the effective annotations"
  for name in ["Price","Quantity/day","1"] do
    expect (full.sorts.lookup name == some (.unit (.base name))) s!"lost default unit {name}"
  for q in ["1:Price","2:Quantity/day - 1:Rate * 1:1","size Seller"] do
    let expr ← get (Text.measure q)
    expect ((← get (client.measure expr)) == (← get (original.measure expr))) s!"changed dimension of {q}"
  for annotation in ["","unit Price = Price","unit Price = Price * day / day"] do
    discard <| get ((← get (priced annotation)).verify full)
  let hand ← get (Text.read "type Price = 1, 2\ndefine cost(n:Price)")
  for annotation in ["unit Price = day","kind Price = Person","point Price = Price"] do
    let replacement ← get (priced annotation)
    discard <| get (replacement.verify hand)
    expect (replacement.verify full).toOption.isNone s!"export allowed {annotation}"
  for spec in [script.replace "crown" "EUR",script.replace "Event" "Fact",
               script.replace "closed" "open",script.replace "s:Sender" "s:Recipient",
               script ++ "\nassume delivered(@Ada,@Bo,@Box,@3)",script ++ "\nyes delivered(Ada,Bo,Box,4)"] do
    expect (b.verify (← get (Text.read spec))).toOption.isNone "accepted a broken contract"
  let broken ← get ((Text.read (src.replace "5, 10, 15" "5, 10")).bind Book.elaborate)
  let failure ← get (broken.verify contract)
  let [.verified "unique" 4,.failed tuple settings] := failure.properties
    | throw (IO.userError "missed a lost charge")
  expect (!failure.passed && tuple == ⟨"covered",["Ada","Bo","Box"]⟩ &&
    failure.lines.any (·.contains "?later=true") && settings.length == 1) "incorrect counterexample"
  let grants ← get (← Compose.load "examples/properties/grants.parts").book.elaborate
  let impartial ← get (Text.read (← IO.FS.readFile "examples/typed/impartial.contract"))
  let [.failed pair _] := (← get (grants.verify impartial)).properties
    | throw (IO.userError "missed a personal preference")
  expect (pair == ⟨"impartial",["Ada","Bea"]⟩) "bad impartiality witness"
  let lex ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let (_,localized) ← get (Text.transcribe (src.replace "crown / day" "crown/day") {} lex)
  get (Text.checkRecovery book (← get (Text.read localized lex)))
  IO.println "types · roles, dimensions, instants, rates, contracts and a counterexample"

/-- The extension of each duty is a set of acts. Check all three-by-three
    tables, including cases where every pair has a witness but the triple
    has none. Check the identity of each objection as well as the verdict. -/
private def dutyTables : IO Unit := do
  let t ← Library.load "library/compatibility.lib"
  let j ← get (t.useAs "joint" [("Duty","Rule"),("Act","Move"),
    ("required","owed"),("conforms","fits")])
  let source := "type Rule = A, B, C
type Move = x, y, z
input owed(duty:Rule) open
category owed = Obligation
input fits(duty:Rule,act:Move) open
category fits = Conduct"
  let make := fun s => do
    let b ← Text.read s
    Compose.withLibraries [⟨.book,"table",b⟩] [] [] [j]
  for (wrong,msg) in [(source.replace "Obligation" "Permission","expected Obligation"),
                       (source.replace "duty:Rule" "other:Rule","role mismatch")] do
    let .error e := make wrong | throw (IO.userError s!"missed {msg}")
    expect (e.contains msg) s!"expected {msg}, got {e}"
  let m ← get (← get (make source)).book.build
  let rules := ["A","B","C"]
  let acts := ["x","y","z"]
  let objections := m.grounds.filter (·.head.name == "joint.excluded")
  let ports := m.outputs.map Wire.cell ++ objections.map Wire.ground
  let (_,checks) ← get <| m.enumerate ports fun on state => Id.run do
    let active := rules.filter fun d => on.contains (.pending ⟨"owed",[d]⟩)
    let fits := fun d a => on.contains (Parameter.pending ⟨"fits",[d,a]⟩)
    let common := active.foldl (fun remaining d => remaining.filter (fits d)) acts
    let result := fun name args => state (.cell ⟨"joint." ++ name,args⟩)
    if result "compatible" [] != !common.isEmpty then return false
    for d in rules do
      if result "impossible" [d] != (active.contains d && !(acts.any (fits d))) then return false
    for a in acts do
      if result "compliant" [a] != common.contains a then return false
      if result "excluded" [a] == common.contains a then return false
      let live := objections.filter fun g => g.head.args == [a] && state (.ground g)
      let expected := active.filter (!fits · a)
      if live.length != expected.length ||
          !expected.all (fun d => live.any (·.witnesses == [("duty",d)])) then return false
    return true
  expect (checks.length == 4096 && checks.all id) "duty table or grounds differ from intersection"

/-- Swap the two sources of compliant conduct. The intersection of
    acceptable actions is unchanged. Only the attribution checks should fail. -/
private def checkAttribution (a : Compose.Assembly) (spec : Book) : IO Unit := do
  let swap := fun (p : Call) =>
    match p.name with
    | "state_duty" => {p with name := "federal"}
    | "federal" => {p with name := "state_duty"}
    | _ => p
  let relations := a.book.relations.map fun r =>
    if r.name != "satisfies" then r else
      {r with clauses := r.clauses.map fun c => {c with body := c.body.mapCalls swap}}
  let wrong := {a with book := {a.book with relations}}
  expect ((← get wrong.verify).all (·.2.passed)) "swapping sources changed compatibility laws"
  let report ← get ((← get wrong.book.elaborate).verify spec)
  let failed := report.properties.filterMap fun
    | .failed target _ => some target.name
    | _ => none
  expect (failed == ["state_attribution","federal_attribution"]) s!"unexpected failures {failed}"

def duties : IO Unit := do
  dutyTables
  let loadExample := fun (name : String) => do
    let path := "examples/duties/" ++ name
    let a ← Compose.load (path ++ ".parts")
    let reports ← get a.verify
    expect (!reports.isEmpty && reports.all (·.2.passed)) s!"{name} library contract"
    let spec ← get (Text.read (← IO.FS.readFile (path ++ ".contract")))
    let report ← get ((← get a.book.elaborate).verify spec)
    expect (report.passed && !report.properties.isEmpty) s!"{name} client contract: {report.lines}"
    if name == "warnings" then checkAttribution a spec
    return (a.instances, ← get a.book.build)
  let (w,warning) ← loadExample "warnings"
  let (h,handover) ← loadExample "handover"
  let (f,filing) ← loadExample "filing"
  get (Library.checkIdentities (w ++ h ++ f))
  check warning "joint.compatible()" "(¬?copy ∨ ?stronger_label)"
  check warning "independent()" "¬?copy"
  check warning "joint.impossible(state)" "never"
  let content : Law.Options := {repeal := ["State law Adequate warning"]}
  check warning "joint.impossible(state)" "always" content
  check warning "joint.compatible()" "never" content
  let withdrawal : Law.Options := {repeal := ["Apply the state duty"]}
  check warning "joint.compatible()" "always" withdrawal
  check warning "independent()" "¬?copy" withdrawal
  check handover "joint.compatible(שעון)" "(¬?occupier ∨ ¬?police)"
  for item in ["מפתח","ארנק"] do check handover s!"joint.compatible({item})" "always"
  check handover "joint.compatible(שעון)" "always" {repeal := ["2(b) Police demand"]}
  check handover "may_hand_to_authority(לוי,שעון,IsraelPolice)" "always"
  check handover "joint.compliant(שעון,give_to_police)" "¬?occupier"
  check filing "joint.compatible()" "always"
  check filing "affordable(1)" "never"
  check filing "affordable(2)" "always"
  let p ← get (Choice.prepare filing "joint.compliant" ["visible"])
  expect (p.cases.length == 8 && (← get (p.disclosures ["visible"])).render == "visible")
    "the four submissions must leave both release records and the need for information intact"
  IO.println "duties · 4096 tables with grounds, applicability, common acts, information and performance"

/-- Exercise the same allocation rules against two independent clients.
    The reference payment calculation uses integer division with remainder. -/
def allocations : IO Unit := do
  let account ← Compose.load "cases/survivorship/split.parts"
  let payment ← Compose.load "cases/de-appropriation/allocation.parts"
  get (Library.checkIdentities (payment.instances ++ account.instances))
  let failures := fun (a : Compose.Assembly) => do
    let [(_,v)] ← get a.verify | throw (IO.userError "missing allocation contract")
    return v.properties.filterMap fun
      | .failed t _ => some t.name
      | _ => none
  expect (← failures account).isEmpty "account failed allocation checks"
  let spec ← get (Text.read (← IO.FS.readFile "cases/survivorship/split.contract"))
  let test := fun (a : Compose.Assembly) => do
    return (← get ((← get a.book.elaborate).verify spec)).passed
  expect (← test account) "independent half and whole rule disagrees"
  -- Use a well-typed but reversed priority port throughout the instance,
  -- including its contract. Only the independent client should object.
  let [instance₁] := account.instances | throw (IO.userError "missing distribution")
  let bindings := instance₁.mapping.sorts ++ instance₁.mapping.inputs.map fun (key,value) =>
    (key, if key == "ahead" then "reversed" else value)
  let inverted ← get (instance₁.template.useAs "division" bindings)
  let bodies ← ["massachusetts","entitlement","account"].mapM fun name =>
    IO.FS.readFile ("cases/survivorship/" ++ name ++ ".law" : String)
  let client ← get (Text.read (String.intercalate "\n" bodies ++
    "\ndefine reversed(x:Person,y:Person)\nunder Wrong if established(y,x)"))
  let alternate ← get (Compose.withLibraries [⟨.book,"account",client⟩] [] [] [inverted])
  expect (← failures alternate).isEmpty "reversing priority broke the partition"
  expect (!(← test alternate)) "account comparison missed swapped priority"
  let source ← get (Text.write payment.book)
  let make := fun (record : String) => do
    let b ← get (Text.read (source ++ "\n" ++ record))
    return {payment with book := b}
  let sample ← Compose.load "cases/de-appropriation/split.parts"
  expect (← failures sample).isEmpty "ordinary split failed"
  let basis := "extend Amount = 1, 2, 3
extend Payment = 1, 2, 3, 4, 5, 6, 7, 8
yes due(rent)
yes due(tax)
yes due(loan)
yes less_secure(rent,loan)
yes less_secure(tax,loan)
yes owes(rent,3)
yes owes(tax,2)
yes owes(loan,2)\n"
  for p in [:8] do
    let a ← make (basis ++ s!"yes paid({p})")
    let m ← get a.book.build
    let bad ← failures a
    let total := min p 5
    let fractional := total % 5 != 0
    expect (bad.contains "division.represented" == fractional &&
      bad.contains "division.balanced" == fractional && (fractional || bad.isEmpty)) s!"unexpected checks at {p}"
    for (who,n,d) in [("rent",total * 3,5),("tax",total * 2,5),("loan",p - total,1)] do
      let exact := n % d == 0
      check m s!"division.positive({who})" (if n > 0 then "always" else "never")
      check m s!"division.missing({who})" (if exact then "never" else "always")
      for k in [:4] do
        check m s!"credited({who},{k})" (if k > 0 && exact && k == n / d then "always" else "never")
  let cycle ← make (basis ++ "yes paid(3)\nyes less_secure(loan,rent)")
  expect ((← failures cycle).contains "division.ranked") "invalid rank was silently accepted"
  let excess ← make (basis ++ "yes paid(8)")
  expect ((← failures excess).contains "division.one_pool") "excess payment had no diagnostic"
  reject (source.replace "unit Payment = EUR" "unit Payment = day") "cannot compare"
  IO.println "allocation · two clients, eight amounts, roster gaps, rank, units and a reversed priority"

end Tests.Contracts
