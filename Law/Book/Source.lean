import Law.Library
import Law.Book.Calculation

/-! One document. Rules, then evidence. Generated alternatives and explicitly
    listed accounts share the rule notation but retain different counting rights. -/
namespace Law.Book
open Law.Rel Law.Draft

structure Register where
  spec : Handoff.Interface
  after : Block
  deriving Repr, DecidableEq

structure Source where
  roles : Env
  dependencies : List Dependency
  localFacts : List Fact
  localKeys : List Atom
  views : List Selection
  per : Block
  register : Option Register
  final : Option Block
  fund : Option Balance.Schedule
  evidence : Fields.File
  readings : List Across.Reading
  calculations : List Computation := []
  deriving Repr, DecidableEq

def Source.facts (d : Source) := d.dependencies.flatMap Dependency.findings ++ d.localFacts

/-- Local order is significant. At each boundary exhaust the imports whose
    exact input signatures have become available, including transitive clients.
    Each successful pass removes at least one import. -/
def Source.link (d : Source) : Block × List Dependency := Id.run do
  let mut ready := []
  let mut pending := d.dependencies
  let mut out := []
  for next in [none] ++ (d.per.flatMap Definition.expand).map some do
    if let some defn := next then
      ready := defn.head :: ready
      out := out ++ [defn]
    for _ in [:pending.length] do
      let (now,later) := pending.partition fun dep => dep.provided.all ready.contains
      if now.isEmpty then break
      let added := (now.flatMap Dependency.definitions).flatMap Definition.expand
      ready := added.map Definition.head ++ ready
      out := out ++ added
      pending := later
  return (out,pending)

def Source.definitions (d : Source) : Block := d.link.1

/-- Keep action names internal to the relational interpreter. The evidence
    writer uses the same grammar as the rule author, with values in the slots. -/
private def actionRows (print : Bool) (inputs : List Atom) (text : String) : String := Id.run do
  let mut out := #[]
  for line in text.splitOn "\n" do
    let mut result := line
    if line.startsWith "Field " then
      if let [lhs,rhs] := split line " in " then
        let parts := split rhs " fixing "
        let key := parts.headD ""
        let tail := (rhs.dropPrefix key).toString
        if print then
          if let some sig := inputs.find? (fun a => quote a.name == key) then
            if let some act := Action.ofAtom? sig then result := lhs ++ " in " ++ act.text ++ tail
        else if let some act := Action.parse? key then
          result := lhs ++ " in " ++ quote act.atom.name ++ tail
    for pre in ["Yes ","No ","Complete "] do
      if line.startsWith pre then
        let rest := (line.dropPrefix pre).toString
        if print then
          if pre == "Complete " then
            if let some a := inputs.find? (fun a => quote a.name == rest) then
              if let some act := Action.ofAtom? a then result := pre ++ act.text
          else if let some a := atom? rest then result := pre ++ signatureText a
        else if let some act := Action.parse? rest then
          result := pre ++ (if pre == "Complete " then quote act.atom.name else act.atom.text)
    out := out.push result
  return String.intercalate "\n" out.toList

def Source.text (d : Source) := String.intercalate "\n\n" <|
  [String.intercalate "\n" ("Roles" :: d.roles.map (fun (r,t) => "  " ++ quote r ++ " from " ++ quote t)),
   String.intercalate "\n" (["Findings"] ++
     d.dependencies.map Dependency.text ++
     d.localFacts.map Fact.text ++ d.localKeys.map (fun a => "  key " ++ a.text) ++ d.views.map Selection.text),
   "In each reading\n" ++ render d.per] ++
  (if d.calculations.isEmpty then [] else ["Calculations\n" ++ String.intercalate "\n" (d.calculations.map Computation.text)]) ++
  d.register.toList.flatMap (fun r => ["Register\n" ++ r.spec.text,"After the register\n" ++ render r.after]) ++
  d.final.toList.map (fun ds => "Across readings\n" ++ render ds) ++
  d.fund.toList.map Balance.Schedule.text ++ (["Evidence\n" ++ d.evidence.text] ++
  d.readings.map Across.Reading.text).map (actionRows true (d.facts.map Fact.sig))

private def strip (label s : String) : Except String String := do
  unless s.startsWith (label ++ "\n") do throw ("expected " ++ label)
  return (s.dropPrefix (label ++ "\n")).toString

private def parseSection (label s : String) : Except String Block := do
  parseBlock ((← strip label s).splitOn "\n")

/-- Both the article reader and the core reader resolve the same imports. -/
def declarationsWith (catalog : List Interface) (r f : String) : Except String (Env × List Dependency × Names) := do
  let roles ← ((← strip "Roles" r).splitOn "\n").mapM fun line => do
    let ["  ",x," from ",t,""] := line.splitOn "\"" | throw ("bad role " ++ line)
    unless validName x && validName t do throw "invalid role or domain"
    return (x,t)
  let lines := (← strip "Findings" f).splitOn "\n"
  let requests := lines.takeWhile (·.startsWith "  import ")
  -- Check the complete contract before role substitution and provider binding.
  let deps ← requests.mapM fun line => dependency catalog roles line fun i => do
    if let some (contract,_) := Library.calculations.find? (·.1.key == i.key) then
      unless i == contract do throw ("calculation contract mismatch for " ++ i.key)
  let forms := (deps.flatMap Dependency.forms).eraseDups
  unless (forms.map fun f => (f.language,f.sentence)).eraseDups.length == forms.length do throw "ambiguous imported action forms"
  return (roles,deps,lines.drop requests.length)

def decodeWith (catalog : List Interface) (s : String) : Except String Source := do
  let r :: f :: p :: more := s.splitOn "\n\n" | throw "need Roles, Findings and In each reading"
  let (roles,deps,lines) ← declarationsWith catalog r f
  let fs ← (lines.takeWhile fun l => !l.startsWith "In " && !l.startsWith "  key ").mapM fact
  unless unique ((deps.flatMap Dependency.findings ++ fs).map (·.sig.name)) do
    throw "duplicate finding in imports or local declarations"
  let keys ← ((lines.drop fs.length).takeWhile (·.startsWith "  key ")).mapM fun l =>
    needSome "expected a relation and its key roles" (atom? (l.dropPrefix "  key ").toString)
  let views ← (lines.drop (fs.length + keys.length)).mapM (fun l => needSome "invalid earliest view" (selection? l))
  let per ← parseSection "In each reading" p
  let mut rest := more
  let mut calculations := []
  if let part :: tail := rest then
    if part.startsWith "Calculations\n" then
      calculations ← ((← strip "Calculations" part).splitOn "\n").mapM Computation.parse
      rest := tail
  let mut reg := none
  let mut last := none
  let mut fund := none
  if (rest.headD "").startsWith "Register\n" then
    let w :: q :: tail := rest | throw "need rules after register"
    reg := some ⟨← Handoff.parse (← strip "Register" w),← parseSection "After the register" q⟩
    rest := tail
  if (rest.headD "").startsWith "Across readings\n" then
    last := some (← parseSection "Across readings" (rest.headD ""))
    rest := rest.drop 1
  if (rest.headD "").startsWith "Under " then
    fund := some (← Balance.parse (rest.headD ""))
    rest := rest.drop 1
  let e :: rows := rest | throw "missing evidence"
  let file ← Fields.decode (actionRows false [] (← strip "Evidence" e))
  let src := Source.mk roles deps fs keys views per reg last fund file (← rows.mapM (fun row => Across.parseReading (actionRows false [] row))) calculations
  unless src.text == s do throw "use the canonical order, indentation and spacing"
  return src

def Source.inputs (s : Source) := s.facts.map Fact.sig
def Source.computed (s : Source) :=
  s.dependencies.flatMap Dependency.computed ++ s.calculations.flatMap Computation.outputs

def Source.calculationCoverage (s : Source) :=
  s.calculations.flatMap Computation.coverage
def Source.fixed (s : Source) := (s.facts.filter (!·.varies)).map Fact.sig

end Law.Book
