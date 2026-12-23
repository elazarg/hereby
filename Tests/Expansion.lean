import Law.Text

/-! Count the writes that were actually emitted. Exercise failure before
    emitting one more recursive component or replay, even in a closed book. -/
namespace Tests.Expansion
open Law
open Law.Expansion

private def expect (ok : Bool) (message : String) : IO Unit :=
  unless ok do throw (IO.userError s!"expansion · {message}")

private def get [ToString ε] : Except ε α → IO α
  | .ok x => pure x
  | .error e => throw (IO.userError (toString e))

private def boundary (test : Limits → Evaluation α) (atSize : Nat → Limits)
    (phase : Phase) (resource : String) (n : Nat) : IO Unit := do
  expect (n > 0) resource
  for cap in [n,n+1] do discard <| get (test (atSize cap))
  let .error e := test (atSize (n-1)) | throw (IO.userError s!"missed {resource} limit")
  expect (e.stage == phase && e.reason == .limit resource n (n-1)) e.render

private def rule (head : Atom) (label : String) (q : Expr Atom) (args : Binding := []) : Rule :=
  ⟨⟨label,head,args⟩,q⟩

private def cycle : IO Unit := do
  let a := Atom.mk "live" ["A"]
  let b := Atom.mk "live" ["B"]
  let seed := Atom.mk "seed" []
  let key := Atom.mk "covered" []
  let inputs : List (Atom × Expr Parameter) :=
    [(seed,.var (.finding "start")),(key,.var (.pending key))]
  let rows : List Definition :=
    [⟨a,[rule a "Entry" (.var seed),rule a "Next" (.var b)],none⟩,
     ⟨b,[rule b "Next" (.var a)],some key⟩]
  let build := fun limit => scheduleTablesChecked inputs [⟨"live",rows⟩] (limits := limit)
  let s ← get (build {})
  let m ← get s.expandChecked
  let cost := (Ordinary.inputs inputs).add rows true
  expect (cost.writes == 17 && cost.writes == m.circuit.length &&
    cost.nodes == Circuit.nodes m.circuit) "recursive pass or guarded publication"
  boundary build (fun n => {writes := n}) .linking "ordinary writes" cost.writes
  boundary build (fun n => {nodes := n}) .linking "ordinary expression nodes" cost.nodes
  let loop := fun i => Atom.mk "next" [toString i]
  let large := (List.range 400).map fun i => Definition.mk (loop i)
    [rule (loop i) "Advance" (.var (loop ((i+1)%400)))] none
  let tiny := Atom.mk "ready" []
  let tables := [Table.mk "ready" [⟨tiny,[rule tiny "Now" (.lit true)],none⟩],⟨"next",large⟩]
  let .error e := scheduleTablesChecked [] tables | throw (IO.userError "expanded large ring")
  let defaults : Limits := {}
  expect (e.reason == .limit "ordinary writes" 320802 defaults.writes ||
    e.reason == .limit "ordinary writes" 320800 defaults.writes) e.render
  let small ← get (scheduleTablesChecked [] tables (targets := some [tiny]) (limits := {writes := 2}))
  expect ((← get small.expandChecked).circuit.length == 2) "charged an unselected component"

private def references : IO Unit := do
  let a := Atom.mk "selected" []
  let rows := ["a","b","c"].map fun x => rule a "By" (.lit true) [("item",x)]
  let qs := #[Question.applies "By" a,Question.applies "By" a]
  let build := fun limit => scheduleTablesChecked [] [⟨"selected",[⟨a,rows,none⟩]⟩]
    qs (limits := limit)
  let s ← get (build {})
  let (_,work) ← get s.expandWith
  expect (work.nodes == 20 && work.copies == 0 && work.settings == 0) "direct applications"
  boundary build (fun n => {references := n}) .linking "clause reference nodes" work.nodes

private def nested : IO Unit := do
  let b ← get (Text.read "input signed() open
input entered() open
assume signed() or entered()
define effective()
  under Test if across every record matching (entered()) (across some (signed()) (signed() and entered()))")
  let r ← get (b.requestRelationsChecked ["effective"])
  let s ← get r.referenceChecked
  let (m,cost) ← get s.expandWith
  let ordinary := s.stages.flatMap fun stage => match stage with
    | .writes steps => steps
    | .scope .. => []
  let copies := m.circuit.countP (fun step => step.target matches .copy ..)
  expect (cost.nodes + Circuit.nodes ordinary == Circuit.nodes m.circuit &&
    cost.copies == copies && cost.copies > 0 && cost.settings == 6) "inner and outer replays"
  let build := fun limit => s.expandWith limit
  boundary build (fun n => {scans := n}) .scope "prefix writes scanned" cost.scans
  boundary build (fun n => {settings := n}) .scope "alternative settings" cost.settings
  boundary build (fun n => {copies := n}) .scope "replay copies" cost.copies
  boundary build (fun n => {replayNodes := n}) .scope "scope expression nodes" cost.nodes
  let effective := Atom.mk "effective" []
  let entered := Parameter.pending ⟨"entered",[]⟩
  let signed := Parameter.pending ⟨"signed",[]⟩
  for on in Decision.settings [entered,signed] do
    let w := Decision.overlay [entered,signed] on.contains (Options.base {})
    if m.admissible.eval w then
      expect (m.run w (.cell effective) == on.contains entered) "wrong nested decision"

/-- A scope pays for what it reads. An unrelated table placed before it, or
    a definition that is left out, must not change that. -/
private def order : IO Unit := do
  let roster := String.intercalate ", " ((List.range 256).map fun i => s!"p{i}")
  let base := s!"type P = {roster}
input seen(P) closed
input doubt() open
yes seen(p1)
"
  let first := "define unread()
  under First for p:P if can(p)
"
  let rest := "define wide(p:P)
  under Wide for q:P if p = q
define can(p:P)
  under Can if across some (doubt()) (seen(p) or doubt())
define target()
  under Both for p:P if can(p) and wide(p)
"
  let target := Atom.mk "target" []
  for source in [base ++ rest,base ++ first ++ rest] do
    let b ← get (Text.read source)
    for r in [← get (b.requestForChecked [target]),← get (b.requestRelationsChecked (b.relations.map Relation.name))] do
      let (m,cost) ← get (← get r.referenceChecked).expandWith
      -- Each question reads the open input. The one for p1 is settled.
      expect (cost.scans == 255) s!"scanned {cost.scans} writes"
      expect ((← get (m.ask target)) == .result true) "wrong answer after a wide table"

def run : IO Unit := do
  cycle
  references
  nested
  order
  IO.println "expansion · selected recursion, order of unrelated tables, clause references and cumulative scoped replays"

end Tests.Expansion
