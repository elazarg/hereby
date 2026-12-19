import Law.Compose

/-! Compare readings at the *same* setting of the remaining parameters.
    The programs are already linked. Selecting a reading changes no rule's
    own quantifier over alternatives. -/
namespace Law.Readings

abbrev Profile := List (String × String)
abbrev Condition := Decision Parameter

structure Outcome where
  profile : Profile
  domain : Condition
  yes : Condition

structure Witness where
  fixed : List (Parameter × Bool)
  yes : Profile
  no : Profile

structure Report where
  target : Atom
  varying : List String
  fixed : List Parameter
  outcomes : List Outcome
  domain : Condition
  every : Condition
  any : Condition
  disagreement : Condition
  witness : Option Witness

/-- When comparing implementations only the declared selector values and
    explicitly attributed implementation clauses may differ. Keep all other
    rules, assumptions, input declarations, evidence and signatures. -/
private def common (a : Compose.Assembly) (varying : List String) : Book :=
  let selected := a.readings.filter fun t => varying.contains t.issue.id
  let cells := selected.flatMap Topic.cells
  let labels := selected.flatMap fun t =>
    if !t.cells.isEmpty then [] else
      t.issue.choices.flatMap fun v => if t.variants.any (·.id == v.id) then v.grounds else []
  let relations := a.book.relations.map fun r =>
    {r with clauses := r.clauses.filter fun c => !labels.contains c.label}
  let evidence := (a.book.evidence.filter fun (k,_) => !cells.contains k.text).mergeSort
    (fun x y => decide (x.1.text ≤ y.1.text))
  {a.book with relations,evidence}

private def align (a b : Compose.Assembly) (varying : List String) : Except String Unit := do
  unless a.readings.map Topic.issue == b.readings.map Topic.issue do
    throw "different passages, issues or reading catalogues"
  for (t,u) in a.readings.zip b.readings do
    unless t.cells == u.cells do throw s!"different selectors for {t.issue.id}"
    unless t.encoding == u.encoding do throw s!"different selector meanings for {t.issue.id}"
    if !varying.contains t.issue.id && t != u then throw s!"fixed issue changed for {t.issue.id}"
  (Text.checkRecovery (common a varying) (common b varying)).mapError fun msg =>
    s!"not comparable outside the selected readings — {msg}"

/-- The selectors are disjoint by construction. The admissibility test
    decides which combinations can occur on each particular record. -/
private def profiles (topics : List Topic) : Except String (List (Profile × List (String × Bool))) := do
  let mut rows := [([],[])]
  for t in topics do
    if rows.length * t.variants.length > Decision.maxSettings then throw "too many reading combinations"
    rows := rows.flatMap fun (ids,pins) => t.variants.map fun v =>
      (ids ++ [(t.issue.id,v.id)],pins ++ v.settings)
  return rows

private structure Case where
  profile : Profile
  run : (Parameter → Bool) → Option Bool

private def casesFor (a : Compose.Assembly) (target : Atom) (varying : List String) :
    Except String (List Parameter × List Case) := do
  let topics := a.readings.filter fun t => varying.contains t.issue.id
  let selectors := (topics.flatMap Topic.names).map Parameter.finding
  let m ← a.book.buildFor [target]
  let q := m.focus [.cell target]
  let fixed := q.parameters.filter fun p => !selectors.contains p
  let cases := (← profiles topics).map fun (profile,settings) =>
    let run := fun (base : Parameter → Bool) => do
      let w := fun p => match p with
        | .finding name => (settings.lookup name).getD (base p)
        | _ => base p
      guard (m.admissible.eval w)
      return q.run w (.cell target)
    Case.mk profile run
  return (fixed,cases)

/-- All four conditions are false outside the projected domain. In
    particular an impossible fact pattern never counts as agreement. -/
def compare (books : List Compose.Assembly) (target : Atom) (issues : List String := []) :
    Except String Report := do
  let first :: rest := books | throw "expected a book"
  let varying := if issues.isEmpty then
      first.readings.filterMap fun t => if t.issue.kind == "interpretation" then some t.issue.id else none
    else issues
  if varying.isEmpty then throw "no interpretations declared, use --issue to select an applicability question"
  unless varying.Nodup do throw "repeated issue"
  for id in varying do
    unless first.readings.any (·.issue.id == id) do throw s!"unknown issue {id}"
  Library.checkIdentities (books.flatMap (·.instances))
  for b in rest do align first b varying
  let programs ← books.mapM fun b => casesFor b target varying
  let fixed := (programs.flatMap Prod.fst).eraseDups
  let cases := programs.flatMap Prod.snd
  if fixed.length > Decision.maxParameters || 2 ^ fixed.length * cases.length > Decision.maxSettings then
    throw s!"comparison exceeds {Decision.maxSettings} combinations of readings and shared settings"
  unless (Std.HashSet.ofList (cases.map Case.profile)).size == cases.length do
    throw "overlapping reading profiles across books"
  let based := Options.base {}
  let tab := fun f => Decision.tabulate f fixed based
  let outcomes := cases.map fun c =>
    let replies := tab fun w => c.run w == some true
    Outcome.mk c.profile (tab fun w => (c.run w).isSome) replies
  let anyYes := fun w => outcomes.any (fun c => c.yes.eval w)
  let anyNo := fun w => outcomes.any (fun c => c.domain.eval w && !c.yes.eval w)
  let domain := tab fun w => anyYes w || anyNo w
  let every := tab fun w => anyYes w && !anyNo w
  let disagreement := tab fun w => anyYes w && anyNo w
  let mut witness := none
  if let some path := disagreement.witness then
    let w := fun p => (path.lookup p).getD (based p)
    let some yes := cases.find? (fun c => c.run w == some true) | throw "missing positive replay"
    let some no := cases.find? (fun c => c.run w == some false) | throw "missing negative replay"
    witness := some ⟨fixed.map (fun p => (p,w p)),yes.profile,no.profile⟩
  return ⟨target,varying,fixed,outcomes,domain,every,tab anyYes,disagreement,witness⟩

def profileName (p : Profile) := String.intercalate ", " (p.map fun (q,v) => q ++ "/" ++ v)

def Report.lines (r : Report) : List String :=
  let rows := r.outcomes.map fun c =>
    s!"  {profileName c.profile} · admitted {c.domain.render} · yes {c.yes.render}"
  let replay := r.witness.toList.map fun w =>
    let settings := String.intercalate ", " (w.fixed.map fun (p,b) => s!"{p}={b}")
    let given := if settings.isEmpty then "" else "[" ++ settings ++ "] "
    s!"  {given}yes under {profileName w.yes} · no under {profileName w.no}"
  [s!"{r.target} · holding the other inputs fixed"] ++ rows ++
    [s!"admitted  {r.domain.render}",s!"every  {r.every.render}",
     s!"some  {r.any.render}",s!"disagree  {r.disagreement.render}"] ++ replay

end Law.Readings
