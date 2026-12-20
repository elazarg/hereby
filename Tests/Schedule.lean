import Law.Schedule

/-! Give the emitter damaged plans directly. Also exercise the planner,
    private replay registers and the domain in the actual expanded model. -/
namespace Tests.Schedule

open Law

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError s!"schedule failure · {what}")

private def get : Except String α → IO α
  | .ok v => pure v
  | .error msg => throw (IO.userError msg)

private def reject (result : Except String α) (why : String) : IO Unit := do
  match result with
  | .ok _ => throw (IO.userError s!"accepted damaged schedule · {why}")
  | .error msg => expect (msg.contains why) s!"expected {why}, received {msg}"

private def key (name : String) : Atom := ⟨name,[]⟩

private def rule (a : Atom) (body : Expr Atom) : Definition :=
  ⟨a,[⟨⟨a.name,a,[]⟩,body⟩],none⟩

private def tables (ds : List Definition) : List Table :=
  ds.map fun d => ⟨d.head.name,[d]⟩

private def index (ds : List Definition) : Law.Schedule.Index :=
  .ofList (ds.map fun d => (d.head,d))

private def ordinary : IO Unit := do
  let seed := key "seed"
  let edit := key "edit"
  let a := key "a"
  let b := key "b"
  let c := key "c"
  let spare := key "spare"
  let facts : List (Atom × Expr Parameter) :=
    [(seed,.var (.finding "start")),(edit,.var (.fixed edit false))]
  let left := rule a (.var seed)
  let right := rule b (.var edit)
  let result := rule c (.all [.var a,.neg (.var b)])
  let defs := [result,right,left,rule spare (.lit true)]
  let cells := index defs
  let check := Law.Schedule.check cells ∅ facts [c,seed]
  let first := ([a],false)
  let second := ([b],false)
  let last := ([c],false)
  reject (check [first,second]) "missing schedule root"
  reject (check [first,last]) "prerequisite"
  reject (check [first,last,second]) "prerequisite"
  reject (check [first,second,last,first]) "repeated component"
  reject (check [([],false)]) "empty"
  reject (check [([a,a],false)]) "repeated head"
  reject (check [first,([b,c],true)]) "unstratified"
  reject (check [([key "unlisted"],false)]) "unknown"
  reject (Law.Schedule.check cells ∅ [] [a] [first]) "prerequisite"
  reject (Law.Schedule.check cells ∅ ((a,.lit true) :: facts) [a] []) "repeated input"
  reject (Law.Schedule.check cells ∅ (facts ++ facts) [] []) "repeated input"
  reject (Law.Schedule.check (cells.insert a right) ∅ facts [a] [first]) "misplaced"
  reject (Law.Schedule.check (cells.insert a {left with rules := right.rules}) ∅ facts [a] [first])
    "misplaced"
  -- A missing coverage key is an external read even when the body is ready.
  let guarded := cells.insert a {left with coverage := some b}
  reject (Law.Schedule.check guarded ∅ facts [a] [first]) "prerequisite"
  reject (Law.Schedule.check guarded ∅ facts [a] [([a,b],true)]) "unstratified"
  let tally := cells.insert a (rule a (.count .ge 1 [.var b]))
  reject (Law.Schedule.check tally ∅ facts [a] [([a,b],true)]) "unstratified"
  -- The same result and direct grounds must survive either independent order.
  let target : Ground := ⟨"c",c,[]⟩
  let focused ← get (link facts (tables defs) (targets := some [c]))
  expect (focused.outputs == [c] && focused.grounds == [target]) "public focus"
  for plan in [[first,second,last],[second,first,last]] do
    let stages ← get (check plan)
    let emitted ← get (Law.Schedule.mk stages [c] [target] (.lit true) []).expand
    for start in [false,true] do
      for changed in [false,true] do
        for active in [false,true] do
          let w : Parameter → Bool
            | .finding _ => start
            | .fixed .. => changed
            | .provision "a" => active
            | _ => true
          let want := start && active && !changed
          for m in [emitted,focused] do
            let out := m.run w
            expect (out (.cell c) == want && out (.ground target) == want) "permuted or focused run"
  let cycle := index [rule a (.var b),rule b (.var a)]
  reject (Law.Schedule.check cycle ∅ [] [a] [([a,b],false)]) "unstratified"
  let stages ← get (Law.Schedule.check cycle ∅ [] [a] [([a,b],true)])
  let m ← get (Law.Schedule.mk stages [a] [] (.lit true) []).expand
  expect (!(m.run (fun _ => true) (.cell a))) "a cycle cannot seed itself"

private def scopePorts : IO Unit := do
  let a := key "a"
  let b := key "b"
  let t := Question.key 0
  let cells := index [rule a (.lit true),rule b (.lit false)]
  let first := ([a],false)
  let second := ([b],false)
  let ask := ([t],false)
  let g : Gate := {question := .lit true, reports := [(.cell a,.cell b)]}
  let check := fun gate => Law.Schedule.check cells (.ofList [(t,gate)]) [] [t]
  discard <| get (check g [first,second,ask])
  reject (check g [first,ask,second]) "scope dependency"
  reject (check g [second,ask,first]) "scope dependency"
  reject (check {g with question := .var (.cell t)} [first,second,ask]) "scope dependency"
  reject (check {g with question := .var (.copy 0 [] (.cell a))} [first,second,ask])
    "scope dependency"
  reject (check g [first,second]) "missing schedule root"
  reject (check g [first,second,ask,ask]) "repeated component"

private def same {α} (x y : Expr α) : Expr α :=
  .any [.all [x,y],.all [.neg x,.neg y]]

private def scopeReplay : IO Unit := do
  let x := key "x"
  let y := key "y"
  let every := key "every"
  let someNot := key "someNot"
  let nested := key "nested"
  let px := Parameter.finding "x"
  let py := Parameter.finding "y"
  let facts : List (Atom × Expr Parameter) := [(x,.var px),(y,.var py)]
  let qs := #[Question.across true none (.var x) [(y,y)],
    .across false none (.neg (.var x)) [(y,y)],
    .across true none (same (.var x) (.var (Question.key 0))) []]
  let ds := [rule every (.var (Question.key 0)),rule someNot (.var (Question.key 1)),
    rule nested (.var (Question.key 2))]
  for restricted in [false,true] do
    let domain := if restricted then same (.var px) (.var py) else Expr.lit true
    let m ← get (link facts (tables ds) qs domain)
    -- The prefix contains no recursion. A repeated copy here would
    -- overwrite another scope or alternative. A nested scope copies copies.
    let privateWrites := m.circuit.filterMap fun step =>
      match step.target with
      | .copy s on k => some (s,on,k)
      | _ => none
    expect (privateWrites.eraseDups.length == privateWrites.length) "replay register collision"
    expect ((privateWrites.map Prod.fst).eraseDups.length == 3 &&
      privateWrites.any (fun (_,_,k) => k matches .copy ..)) "private scope identity or nesting"
    for left in [false,true] do
      for right in [false,true] do
        let w := fun p => if p == px then left else if p == py then right else true
        let out := m.run w
        expect (out (.cell x) == left && out (.cell y) == right) "scope rewrote original cells"
        expect (m.admissible.eval w == (!restricted || left == right)) "changed admission"
        if m.admissible.eval w then
          expect (out (.cell every) == (restricted && right) &&
            out (.cell someNot) == (!restricted || !right) &&
            out (.cell nested) == restricted) "sibling or nested scope admitted a wrong alternative"

def run : IO Unit := do
  ordinary
  scopePorts
  scopeReplay
  IO.println "schedule · checked roots, dependency order, edits, replay isolation and admission"

end Tests.Schedule
