import Law.Text

/-! A source book can start in Lean. Publication works on the ungrounded
    structure and checks recovery before releasing a page. -/
namespace Law.Text

private def escape (s : String) (reserved : List String := []) :=
  if s.startsWith "\\" || reserved.contains s then "\\" ++ s else s

private def termText : Term → String
  | .role x => escape x ["some","every","count","sum","size","not"]
  | .value v => "@" ++ v

private def callText (a : Call) :=
  escape a.name ["some","every","count","sum","size","not"] ++
    "(" ++ String.intercalate ", " (a.args.map termText) ++ ")"

private def rolesText (xs : Binding) :=
  String.intercalate ", " (xs.map fun (x,s) => escape x ++ ":" ++ escape s)

def comparisonText : Comparison → String
  | .lt => "<"
  | .le => "<="
  | .eq => "="
  | .ge => ">="
  | .gt => ">"

mutual
def formulaText : Formula → String
  | .call a => callText a
  | .equal x y => termText x ++ " = " ++ termText y
  | .neg q => "not " ++ formulaText q
  | .and p q => "(" ++ formulaText p ++ " and " ++ formulaText q ++ ")"
  | .or p q => "(" ++ formulaText p ++ " or " ++ formulaText q ++ ")"
  | .quantify all x t q =>
    (if all then "every " else "some ") ++ rolesText [(x,t)] ++ " (" ++ formulaText q ++ ")"
  | .compare op p q => quantityText p ++ " " ++ comparisonText op ++ " " ++ quantityText q

def quantityText (q : Quantity) (nested := false) : String := match q with
  | .scalar (.value n) => n
  | .scalar t => termText t
  | .size t => "size " ++ escape t
  | .count x t q => "count " ++ rolesText [(x,t)] ++ " (" ++ formulaText q ++ ")"
  | .sum x t y u q => "sum " ++ rolesText [(x,t),(y,u)] ++ " (" ++ formulaText q ++ ")"
  | .scale n q => toString n ++ " * " ++ quantityText q true
  | .add p q =>
    let sum := quantityText p ++ " + " ++ quantityText q true
    if nested then "(" ++ sum ++ ")" else sum
end

private def relationText (r : Relation) : List String :=
  let gate := r.coverage.map (fun c => " when " ++ callText c) |>.getD ""
  let header := "define " ++ escape r.name ++ "(" ++ rolesText r.roles ++ ")" ++ gate
  header :: r.clauses.map fun c =>
    let label := "\"" ++ c.label.replace "\"" "\"\"" ++ "\""
    let ws := if c.witnesses.isEmpty then "" else " for " ++ rolesText c.witnesses
    "  under " ++ label ++ ws ++ " if " ++ formulaText c.body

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
  unless b.inputs == recovered.inputs do throw "input declarations changed on publication"
  unless b.assumptions == recovered.assumptions do throw "assumptions changed on publication"
  unless b.relations == recovered.relations do throw "rules changed on publication"
  unless (← facts b) == (← facts recovered) do throw "evidence changed on publication"

def declarations (b : Book) : Except String (List String) := do
  let types := b.domains.map fun (k,vs) =>
    "type " ++ escape k ++ " = " ++ String.intercalate ", " (vs.map fun v => escape v)
  let inputs := b.inputs.map fun i =>
    "input " ++ escape i.name ++ "(" ++ String.intercalate ", " (i.sorts.map fun s => escape s) ++
      ")" ++ if i.closed then " closed" else ""
  let evidence := (← facts b).reverse.map fun (a,yes,name) =>
    let key := escape a.name ++ "(" ++ String.intercalate ", " (a.args.map fun s => escape s) ++ ")"
    match name with
    | none => (if yes then "yes " else "no ") ++ key
    | some n => "vary " ++ key ++ (if yes then " = " else " = not ") ++ escape n ["not"]
  return types ++ inputs ++ evidence

/-- Produce canonical notation without relying on original text. -/
def write (b : Book) : Except String String := do
  let assumptions := b.assumptions.map fun q => "assume " ++ formulaText q
  let lines := (← declarations b) ++ assumptions ++ b.relations.flatMap fun r => "" :: relationText r
  let result := String.intercalate "\n" lines ++ "\n"
  checkRecovery b (← read result)
  return result

end Law.Text
