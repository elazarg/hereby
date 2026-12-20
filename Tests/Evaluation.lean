import Tests.Support
import Law.Publish
import Law.Examples.Quorum

/-! Validation, compilation and agreement with direct evaluation. -/
namespace Tests.Evaluation

open Law
open Tests.Support

def validation : IO Unit := do
  -- The uncovered B in v1's impact/office example still requires an input.
  reject "type Office = A, B
input filed(Office)
input one(Office) closed
yes one(A)
no filed(A)
define valid(o:Office) when one(o)
under Delivered if filed(o)" "missing filed(B)"
  reject "input p()\ninput q() closed\ndefine a()\nunder r if q() and p()" "missing p()"
  reject "input p() closed\nno p()\nyes p()" "duplicate evidence"
  reject "type T = x\ninput p(T) closed\nyes p(y)" "outside T"
  reject "type T = x\ninput p(T) closed\ndefine q()\nunder r if p(z)" "unbound role"
  reject "type A = x\ntype B = x\ninput p(A) closed\ndefine q(b:B)\nunder r if p(b)" "expected A"
  reject "define a()\nunder r if not b()\ndefine b()\nunder s if a()" "cycle"
  reject "type T = x\ndefine t(r:T)\nunder loop if count i:T (t(i)) > 0" "cycle"
  reject "input p() closed\ndefine q() when q()\nunder r if p()" "cycle"
  reject "define a()\nunder r if b()\ndefine b()\nunder r if a()" "unique"
  reject "type T = x\ndefine q(x:T)\nunder t for x:T if x = @x" "already bound"
  reject "type T = 03\ninput p(T) closed\ndefine q()\nunder t if sum i:T, x:T (p(x)) > 1" "noncanonical"
  reject "type T = x\ninput p(T) closed\nyes p(x) trailing" "line 3"
  let large := (List.range 17).map fun i => Parameter.finding (toString i)
  expect (decideOn large {} (fun _ => true)).toOption.isNone "resource error became a verdict"
  IO.println "validation · coverage, missing inputs, scope, sorts, cycles, totals and limits"

def emission : IO Unit := do
  let head : Atom := ⟨"self",[]⟩
  let loop : Rule := ⟨⟨"Follow",head,[]⟩,.var head⟩
  let d : Definition := ⟨head,[loop],none⟩
  discard <| get (checkedStratum [d] true)
  bad (checkedStratum [d] false) "unstratified"
  bad (checkedStratum [{d with coverage := some head}] true) "unstratified"
  bad (checkedStratum [{d with rules := [{loop with body := .neg (.var head)}]}] true)
    "unstratified"
  bad (checkedStratum [d,d] true) "repeated head"
  bad (checkedStratum [{d with rules := [loop,loop]}] true) "repeated application"

def focused : IO Unit := do
  let base := "define certain()\nunder Plain if 1 = 1\n"
  let roster := String.intercalate ", " ((List.range 17).map fun i => s!"p{i}")
  let b ← get (Text.read (s!"type P = {roster}\ninput test(P) open\n" ++ base ++
    "define huge()\nunder Wide if across some record (some p:P (test(p)))"))
  let k := Atom.mk "certain" []
  let wide := Atom.mk "huge" []
  let small ← get (b.buildFor [k,k])
  expect (small.outputs == [k] && small.grounds.length == 1) "extra focused ports"
  expect (small.ask wide).toOption.isNone "unrequested port became false"
  expect (b.buildFor [⟨"test",["p1"]⟩]).toOption.isNone "input exposed as a result"
  expect (b.buildRelations ["missing"]).toOption.isNone "missing relation"
  check small "certain()" "always" {repeal := ["Wide"]}
  check small "certain()" "§Plain" {vary := ["Plain"]}
  expect (small.ask k {vary := ["absent"]}).toOption.isNone "lost intervention checks"
  for request in [b.build, b.buildFor [wide], b.buildRelations ["huge"]] do
    match request with
    | .error e => expect (e.contains "17 parameters") e
    | .ok _ => throw (IO.userError "unbounded replay")
  for more in ["define p()\nunder P if not p()", "input x()\ndefine p()\nunder P if x()",
      "input x() closed\nassume x()","define p()\nunder P if unknown()"] do
    let invalid ← get (Text.read (base ++ more))
    expect (invalid.buildFor [k]).toOption.isNone "focus hid an invalid book"
  let grouped ← get (Text.read "type T = a, b, c
input found(T) closed
yes found(b)
define match()
under Named for t:T if found(t)
under Echo if match()")
  let all ← get grouped.build
  let subject := Atom.mk "match" []
  for o in [Law.Options.mk [] [] [] [], {repeal := ["Named"]}, {vary := ["Named"]}] do
    let hits ← get (all.why subject o)
    expect (hits.length == 4) "lost a witness"
    for (g,d) in hits do
      let gate := Wire.ground g
      let ref ← get (decideOn (all.parameters [gate] o) o (fun w => all.run w gate) all.admissible)
      expect (ref == d) s!"joint witness evaluation changed {g.label}"
  let independent ← get (Text.read (s!"type P = {roster}\ninput test(P) open\n" ++
    "define inspected()\nunder Individual for p:P if test(p)"))
  let many ← get independent.build
  expect ((← get (many.why ⟨"inspected",[]⟩)).length == 17) "applied a joint limit to independent grounds"
  let recursive ← get (Text.read "input seed()
vary seed() = bit
define p()
under Start if seed()
under Loop if q()
define q()
under Through if p()
define watched()
under Test if across some record (applies \"Through\" q())")
  check (← get (recursive.buildFor [⟨"watched",[]⟩])) "watched()" "always"
  check (← get (recursive.buildFor [⟨"watched",[]⟩])) "watched()" "never" {repeal := ["Start"]}
  IO.println "focused emission · validated unused rules, positive components, replays and intervention names"

def prepared : IO Unit := do
  let b ← get (Text.read "type T = a, b
input seen(T) closed
yes seen(a)
define complete()
under Calendar if count t:T (seen(t)) = 1
define reached(t:T) when complete()
under Report if seen(t)
define found()
under One if some t:T (reached(t))
under Echo if found()")
  let m ← get b.build
  let a := Atom.mk "found" []
  let k := Wire.cell a
  let q := m.prepare [k]
  expect (q.parameters.length == 2 && q.steps.length == 1)
    "covered inputs should remain in the record but drop out of the calculation"
  for o in [Law.Options.mk [] [] [] [], {repeal := ["Calendar"]}, {vary := ["Calendar"]},
      {repeal := ["Report"]}, {vary := ["Report","Calendar"]}] do
    let ports := k :: m.grounds.map Wire.ground
    let ps := m.parameters ports o
    let (keys,rows) ← get (m.enumerate ports (fun on s => (on,ports.map s.read)) o)
    expect (ps == keys && rows.length == 2^ps.length) "preparation changed the assignment space"
    for (on,values) in rows do
      let w := Decision.overlay ps on.contains o.base
      expect (values == ports.map (m.run w).read) "preparation changed an application"
    let ans ← get (m.answer a o)
    let ref ← get (decideOn (m.parameters [k] o) o (fun w => m.run w k) m.admissible)
    expect (ans.condition == ref && (← get (m.ask a o)) == ref) "prepared answer differs"
  IO.println "preparation · coverage, counts, repeated writes, variation and repeal"

def intervals : IO Unit := do
  let x := Expr.var (0 : Nat)
  let y := Expr.var 1
  let signed := [(-3,x),(0,y),(2,y)]
  let steps : Program Nat := [
    ⟨2,.linear .ge (-3) signed⟩, ⟨2,.linear .eq 0 signed⟩, ⟨3,.neg (.var 2)⟩,
    ⟨2,.linear .gt 2 signed⟩, ⟨4,.count .eq 1 [x,.neg x]⟩]
  let openInputs := fun (_ : Nat) => none
  let after := fun n => Program.analyze (steps.take n) openInputs
  expect (after 1 2 == some true && after 2 2 == none && after 3 3 == none &&
    after 4 2 == some false) "signed endpoints or interior equality on an overwritten cell"
  for px in [none,some true,some false] do
    for py in [none,some true,some false] do
      let known := fun (k : Nat) => if k == 0 then px else if k == 1 then py else none
      for i in [:steps.length+1] do
        let part : Program Nat := steps.take i
        let bounds := part.analyze known
        let ports := [2,3,4]
        let reduced := part.residual ports known
        for on in Decision.settings [0,1] do
          let w := fun k => (known k).getD (on.contains k)
          let direct := part.run w
          let result := reduced.run w
          for k in ports do
            expect ((bounds k).all (· == direct k) && result k == direct k)
              "a compatible completion disagrees with interval analysis"
  let rule := "define enough()\nunder Threshold if 2 >= count t:T (signed(t))"
  let m ← get (parse ("type T = a, b\ninput signed(T) open\n" ++ rule))
  let port := Wire.cell ⟨"enough",[]⟩
  let q := m.prepare [port]
  expect (q.parameters.length == 2 && q.parameters == m.parameters [port] && q.steps.length == 1)
    "a decisive threshold should discard the calculation and retain both inputs"
  check m "enough()" "always"
  check m "enough()" "never" {repeal := ["Threshold"]}
  reject ("type T = a, b\ninput signed(T)\n" ++ rule) "missing signed(a)"
  reject "type T = a, b\ndefine signed(x:T)\nunder Cycle if 2 >= count t:T (signed(t))" "cycle"
  reject "type T = a, b\ninput signed(T) open\nassume 2 < count t:T (signed(t))" "no admissible world"
  IO.println "intervals · signed bounds, interior equality, repeated writes and original scope"

def conditions : IO Unit := do
  let market ← load "market"
  check market "covered()" "(?d ∧ ?s)" {hide := ["pass"]}
  check market "eligible(D)" "never" {hide := ["pass"]}
  check market "eligible(S)" "never" {hide := ["pass"]}
  check market "incurred(D)" "never" {repeal := ["8.2 Delay"]}
  check market "incurred(S)" "(?pass ∧ §8.2 Shortfall)" {vary := ["8.2 Shortfall"]}
  let hits ← get (market.why ⟨"incurred",["S"]⟩)
  let active := hits.filter (·.2 != .result false)
  expect (active.map (·.1.witnesses) == [[("p","1"),("f","2")]]) "wrong shortfall witness"
  let mandate ← load "mandate"
  check mandate "review(Wed)" "always"
  check mandate "review(Wed)" "¬?reinstated" {repeal := ["Route A"]}
  let thu ← answer mandate "review(Thu)"
  let key : Atom := ⟨"covered",["Thu"]⟩
  expect (thu.reads == ["effective","inactive"].map (fun s => .provider key ⟨s,["Thu"]⟩))
    "Thursday must depend only on two provider cells with the same missing key"
  let watch ← load "watch"
  check watch "staffed()" "always"
  let different ← get (parse ((← IO.FS.readFile "books/watch.law").replace "not shift" "backup"))
  let a := Atom.mk "staffed" []
  let diff ← get (watch.distinguish different a)
  let some path := diff.witness | throw (IO.userError "expected a separating world")
  let w := fun p => (path.lookup p).getD (Law.Options.base {} p)
  expect (watch.run w (.cell a) != different.run w (.cell a)) "incorrect distinguishing witness"
  expect ((← get (watch.distinguish watch a)).witness == none) "spurious disagreement"
  check (← load "ledger") "over()" "?journey"
  let registry ← load "registry"
  check registry "violation(Ada,rent,first)" "always"
  check registry "live(rent,third)" "¬?signature"
  check registry "violation(Ada,repairs,second)" "never"
  check registry "live(repairs,third)" "always"
  check registry "clear(third)" "never"
  IO.println "conditions · quantification, grounds, repeal, dependence, counts, totals, events"

def arithmetic : IO Unit := do
  let m ← load "quorum"
  let q ← answer m "quorate()"
  let roster := ["a","b","c","d","e"].map Parameter.finding
  let spec := Examples.Quorum.byThreshold (roster.map Expr.var)
  for present in Decision.settings roster do
    expect (q.eval present.contains == spec.eval present.contains) s!"quorum disagrees for {present}"
  check m "accounted()" "always"
  let days ← get (parse "type Day = 1, 10, 11
define later(t:Day)
under Period if t = 1 + 10")
  check days "later(10)" "never"
  check days "later(11)" "always"
  let squares ← get (parse "type N = 1, 2\ndefine q(x:N)\nunder Product if x * x >= 4")
  check squares "q(1)" "never"
  check squares "q(2)" "always"
  let terms ← get (Text.read "type N = 1, 2
input on(N)
vary on(1) = p
vary on(2) = q
define product()
  under Together if (1 + count x:N (on(x))) * (count y:N (not on(y)) + 1) = 4")
  discard <| get (Text.write terms)
  let result ← answer (← get terms.build) "product()"
  for bits in Decision.settings [Parameter.finding "p",.finding "q"] do
    expect (result.eval bits.contains == (bits.length == 1)) "product lost correlation"
  reject "input p()\ndefine q()\nunder Missing if 0 * count x:U (p()) >= 0" "unknown domain"
  reject "type U = a\ninput p()\ndefine q()\nunder Missing if 0 * count x:U (p()) >= 0" "missing p()"
  IO.println "arithmetic · book and Lean quorum, complements, offsets and validation"

def recursion : IO Unit := do
  let title ← load "title"
  check title "owns(Ada,close)" "¬?first"
  check title "owns(Cy,close)" "?first"
  check title "owns(Bo,close)" "never"
  check title "owns(Cy,close)" "never" {repeal := ["Power"]}
  let src ← IO.FS.readFile "books/title.law"
  -- The power clause alone gives no priority between simultaneous filings.
  let two ← get (parse (src ++ "\nyes filed(Ada,Cy,open)"))
  check two "owns(Cy,noon)" "always"
  check two "owns(Bo,noon)" "?first"
  reject (src ++ "\nyes next(close,open)") "cycle"
  reject "type T = a, b\ndefine p(x:T)\nunder Bad if x = @a and not p(@a)" "p(a)"
  reject "input loop()\nvary loop() = edge\ndefine p()\nunder Open if loop() and not p()" "cycle"
  reject "input required()\ntype T = a, b\ndefine p(x:T)\nunder Bad if x = @a and required()" "missing required"
  let m ← get (parse "input seed()
vary seed() = start
define a()
under Back if b()
under Seed if seed()
define b()
under Across if a()
define c()
under Unfounded if c()")
  check m "a()" "?start"
  check m "b()" "?start"
  check m "c()" "never"
  let hits ← get (m.why ⟨"a",[]⟩)
  expect (hits.length == 2 && hits.all (·.2.render == "?start")) "missing final-round grounds"
  IO.println "recursion · least solution and all grounds at convergence"

def circuits : IO Unit := do
  let he ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let other ← get (Text.Lexicon.read "type classe\ninput donnée\nif si\nand et\nunder règle")
  expect (Text.Lexicon.read "yes no").toOption.isNone "ambiguous dictionary"
  expect (Text.Lexicon.read "and -").toOption.isNone "subtraction used as a connective"
  let (quoted,translated) ← get (Text.transcribe "define q()\nunder \\\"hello\" if 1 = 1" {} he)
  get (Text.checkRecovery quoted (← get (Text.read translated he)))
  check (← get quoted.build) "q()" "never" {repeal := ["\"hello\""]}
  let files ← System.FilePath.readDir "books"
  for file in files do
    unless file.fileName.endsWith ".law" do continue
    let src ← IO.FS.readFile file.path
    let book ← get (Text.read src)
    let m ← get book.build
    discard <| get (Text.write book)
    for a in m.outputs do
      let part ← get (book.buildFor [a])
      expect ((← get (m.ask a)) == (← get (part.ask a)) &&
        (← get (m.why a)) == (← get (part.why a))) s!"focused build changed {a}"
    for r in book.relations do
      let part ← get (book.buildRelations [r.name])
      expect (part.outputs == m.outputs.filter (·.name == r.name) &&
        part.grounds == m.grounds.filter (·.head.name == r.name)) s!"changed exports for {r.name}"
    for dict in [he,other] do
      let (_,s) ← get (Text.transcribe src {} dict)
      let (b,back) ← get (Text.transcribe s dict {})
      expect (src == back) s!"{file.fileName} changed on vocabulary round trip"
      let n ← get b.build
      expect (m.outputs == n.outputs && m.grounds == n.grounds) "changed ground identities"
      for a in m.outputs do
        expect ((← get (m.ask a)) == (← get (n.ask a))) s!"vocabulary changed {a}"
    let ps := m.parameters (m.outputs.map Wire.cell)
    let decisions ← m.outputs.mapM fun a => do pure (a, ← get (m.ask a))
    let compiled := m.compile
    let ports := m.outputs.map Wire.cell ++ m.grounds.map Wire.ground
    for on in Decision.settings ps do
      let w := fun p => Law.Options.base {} p || on.contains p
      unless m.admissible.eval w do continue
      let direct := m.run w
      for k in ports do
        expect ((compiled k).eval w == direct k) s!"compiled condition disagrees on {repr k}"
      for (a,q) in decisions do
        expect (q.eval w == direct (.cell a)) s!"answer disagrees on {a}"
  let src := "input si() closed\ndefine p()\nunder si if si()"
  let (_,s) ← get (Text.transcribe src {} other)
  let (_,back) ← get (Text.transcribe s other {})
  expect (back == src) "identifier colliding with target vocabulary"
  IO.println "books · every output and ground, all settings, two vocabulary round trips"

end Tests.Evaluation
