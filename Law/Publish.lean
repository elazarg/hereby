import Law.Text

/-! A source book can start in Lean. Publication works on the ungrounded
    structure and checks recovery before releasing a page. -/
namespace Law.Text

private def escape (s : String) (reserved : List String := []) :=
  if s.startsWith "\\" || reserved.contains s then "\\" ++ s else s

private def termText : Term → String
  | .role x => escape x ["some","every","across","applies","count","sum","size","not"]
  | .value v => "@" ++ v

def callText (a : Call) :=
  escape a.name ["some","every","across","applies","count","sum","size","not"] ++
    "(" ++ String.intercalate ", " (a.args.map termText) ++ ")"

def callsText (xs : List Call) :=
  "(" ++ String.intercalate ", " (xs.map callText) ++ ")"

def alignmentText (pairs : List (Call × Call)) :=
  let item := fun (a,b) => if a == b then callText a else callText a ++ " with " ++ callText b
  "(" ++ String.intercalate ", " (pairs.map item) ++ ")"

def rolesText (xs : Binding) :=
  String.intercalate ", " (xs.map fun (x,s) => escape x ++ ":" ++ escape s)

def inputText (i : Input) :=
  let cols := i.roles.map fun (x,s) => if x.isEmpty then escape s else escape x ++ ":" ++ escape s
  escape i.name ++ "(" ++ String.intercalate ", " cols ++ ")"

def comparisonText : Comparison → String
  | .lt => "<"
  | .le => "<="
  | .eq => "="
  | .ge => ">="
  | .gt => ">"

private def quoted (s : String) := "\"" ++ s.replace "\"" "\"\"" ++ "\""

mutual
def formulaText : Formula → String
  | .call a => callText a
  | .applies label a => "applies " ++ quoted label ++ " " ++ callText a
  | .across all sources q reports =>
    let range := (sources.map callsText).getD "record"
    let view := if reports.isEmpty then "" else " matching " ++ alignmentText reports
    (if all then "across every " else "across some ") ++ range ++ view ++ " (" ++ formulaText q ++ ")"
  | .equal x y => termText x ++ " = " ++ termText y
  | .neg q => "not " ++ formulaText q
  | .and p q => "(" ++ formulaText p ++ " and " ++ formulaText q ++ ")"
  | .or p q => "(" ++ formulaText p ++ " or " ++ formulaText q ++ ")"
  | .quantify all x t q =>
    (if all then "every " else "some ") ++ rolesText [(x,t)] ++ " (" ++ formulaText q ++ ")"
  | .compare op p q => quantityText p ++ " " ++ comparisonText op ++ " " ++ quantityText q

def quantityText (q : Quantity) (level := 0) : String := match q with
  | .scalar (.value n) => n
  | .measured n t => s!"{n}:{escape t}"
  | .scalar t => termText t
  | .size t => "size " ++ escape t
  | .count x t q => "count " ++ rolesText [(x,t)] ++ " (" ++ formulaText q ++ ")"
  | .sumOver indices y u q => "sum " ++ rolesText (indices ++ [(y,u)]) ++ " (" ++ formulaText q ++ ")"
  | .mul p q =>
    let product := quantityText p 1 ++ " * " ++ quantityText q 2
    if level > 1 then "(" ++ product ++ ")" else product
  | .sub p q =>
    let diff := quantityText p ++ " - " ++ quantityText q 1
    if level > 0 then "(" ++ diff ++ ")" else diff
  | .add p q =>
    let sum := quantityText p ++ " + " ++ quantityText q 1
    if level > 0 then "(" ++ sum ++ ")" else sum
end

private def relationText (id : String) (r : Relation) : List (String × String) :=
  let gate := r.coverage.map (fun c => " when " ++ callText c) |>.getD ""
  let header := "define " ++ escape r.name ++ "(" ++ rolesText r.roles ++ ")" ++ gate
  (id,header) :: r.clauses.zipIdx.map fun (c,i) =>
    let label := quoted c.label
    let ws := if c.witnesses.isEmpty then "" else " for " ++ rolesText c.witnesses
    (s!"{id}.c{i}", "  under " ++ label ++ ws ++ " if " ++ formulaText c.body)

private def finding : Expr Parameter → Except String (Bool × Option String)
  | .lit b => return (b,none)
  | .var (.finding n) => return (true,some n)
  | .neg (.var (.finding n)) => return (false,some n)
  | _ => throw "this evidence expression has no written form"

private def facts (b : Book) :=
  b.evidence.mapM fun (a,e) => do pure (a,← finding e)

/-- Compare the actual source objects, including roles, quantifier scope,
    provision labels, evidence polarity and shared finding names. -/
def checkRecovery (b recovered : Book) : Except String Unit := do
  unless b.domains == recovered.domains do throw "domains changed on publication"
  unless b.sorts == recovered.sorts && b.categories == recovered.categories do
    throw "type annotations changed on publication"
  unless b.inputs == recovered.inputs do throw "input declarations changed on publication"
  unless b.assumptions == recovered.assumptions do throw "assumptions changed on publication"
  unless b.relations == recovered.relations do throw "rules changed on publication"
  unless (← facts b) == (← facts recovered) do throw "evidence changed on publication"

def sortText (name : String) (spec : SortSpec) : String :=
  let (k,v) := match spec with
    | .kind x => ("kind",escape x)
    | .role x => ("role",escape x)
    | .point x => ("point",escape x)
    | .unit u => ("unit",UnitExpr.render ⟨u.numerator.map (fun x => escape x),u.denominator.map (fun x => escape x)⟩)
  k ++ " " ++ escape name ++ " = " ++ v

private def declarationLines (b : Book) : Except String (List (String × String)) := do
  let types := b.domains.map fun (k,vs) =>
    ("type." ++ k, "type " ++ escape k ++ " = " ++ String.intercalate ", " (vs.map fun v => escape v))
  let inputs := b.inputs.map fun i =>
    let suffix := match i.mode with
      | .required => ""
      | .closed => " closed"
      | .openRows => " open"
    ("input." ++ i.name, "input " ++ inputText i ++ suffix)
  let evidence := (← facts b).reverse.map fun (a,yes,name) =>
    let key := escape a.name ++ "(" ++ String.intercalate ", " (a.args.map fun s => escape s) ++ ")"
    ("fact." ++ a.name, match name with
    | none => (if yes then "yes " else "no ") ++ key
    | some n => "vary " ++ key ++ (if yes then " = " else " = not ") ++ escape n ["not"])
  let sorts := b.sorts.map fun (k,s) =>
    ((if s matches .role _ then "type." else "sort.") ++ k,sortText k s)
  let categories := b.categories.map fun (k,v) => ("category." ++ k, "category " ++ escape k ++ " = " ++ escape v)
  return types ++ sorts ++ categories ++ inputs ++ evidence

def declarations (b : Book) : Except String (List String) := do
  return (← declarationLines b).map Prod.snd

/-- Stable origins join the printed paragraphs to their compact source.
    All observations about one input share its fact origin. -/
def sourceLines (b : Book) : Except String (List (String × String)) := do
  let assumptions := b.assumptions.zipIdx.map fun (q,i) => (s!"a{i}", "assume " ++ formulaText q)
  return (← declarationLines b) ++ assumptions ++ b.relations.zipIdx.flatMap fun (r,i) =>
    ("","") :: relationText s!"r{i}" r

/-- Produce canonical notation without relying on original text. -/
def write (b : Book) : Except String String := do
  let result := String.intercalate "\n" ((← sourceLines b).map Prod.snd) ++ "\n"
  checkRecovery b (← read result)
  return result

end Law.Text
