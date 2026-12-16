import Law
import Law.Examples.Quorum
import Law.Examples.Survivorship

open Law

private def expect (ok : Bool) (what : String) : IO Unit := do
  unless ok do throw (IO.userError what)

private def get (r : Except String α) : IO α :=
  match r with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def parse (src : String) := (Text.read src).bind Book.build

private def load (name : String) : IO Model := do
  get (parse (← IO.FS.readFile ("books/" ++ name ++ ".law")))

private def answer (m : Model) (target : String) (o : Law.Options := {}) : IO (Decision Parameter) := do
  get (m.ask (← get (Text.atom target)) o)

private def check (m : Model) (target result : String) (o : Law.Options := {}) : IO Unit := do
  let d ← answer m target o
  expect (d.render == result) s!"{target} expected {result}, received {d.render}"

private def reject (src msg : String) : IO Unit := do
  match parse src with
  | .ok _ => throw (IO.userError s!"expected rejection for {msg}")
  | .error e => expect (e.contains msg) s!"expected {msg}, received {e}"

private def validation : IO Unit := do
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

private def circuits : IO Unit := do
  let he ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let other ← get (Text.Lexicon.read "type classe\ninput donnée\nif si\nand et\nunder règle")
  expect (Text.Lexicon.read "yes no").toOption.isNone "ambiguous dictionary"
  let files ← System.FilePath.readDir "books"
  for file in files do
    unless file.fileName.endsWith ".law" do continue
    let src ← IO.FS.readFile file.path
    let m ← get (parse src)
    discard <| get (Text.write (← get (Text.read src)))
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

private def conditions : IO Unit := do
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

private def arithmetic : IO Unit := do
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
  reject "type N = 2\ndefine q(x:N)\nunder Product if x * x >= 4" "scale"
  reject "input p()\ndefine q()\nunder Missing if 0 * count x:U (p()) >= 0" "unknown domain"
  reject "type U = a\ninput p()\ndefine q()\nunder Missing if 0 * count x:U (p()) >= 0" "missing p()"
  IO.println "arithmetic · book and Lean quorum, complements, offsets and validation"

private def choices : IO Unit := do
  let filing ← load "filing"
  let p ← get (Choice.prepare filing "feasible" ["visible","cleared","letter"])
  let q ← get (p.disclosures ["visible","cleared","letter"])
  expect (q.render == "(visible ∨ letter)") "expected either informative report"
  let triple ← load "triple"
  let p ← get (Choice.prepare triple "safe" [])
  let [blocked] := p.plan | throw (IO.userError "one signal expected")
  expect (blocked.actions.isEmpty && blocked.obstruction.length == 3) "missed three-way obstruction"
  for c in blocked.obstruction do
    expect (p.menu.any fun a => (blocked.obstruction.erase c).all (·.good.contains a)) "nonminimal core"
  for (m,a,names) in [(filing,"feasible",["visible","cleared","letter"]),
                       (triple,"safe",["isA","isB","isC"])] do
    let problem ← get (Choice.prepare m a names)
    let disclosure ← get (problem.disclosures names)
    let good := fun (r : Choice.Case) (act : Atom) => Expr.lit (X := String) (r.good.contains act)
    for selected in Decision.settings names do
      let signal := fun (r : Choice.Case) => r.reports.filter (selected.contains ·.name)
      let same := fun r s => Expr.lit (X := String) (signal r == signal s)
      let reference := Choice.policy problem.cases problem.menu same good
      let rows := (← get (Choice.prepare m a selected)).plan
      let ok := rows.all (!·.actions.isEmpty)
      expect (ok == disclosure.eval selected.contains && ok == reference.eval selected.contains)
        s!"policy or disclosure conflict on {selected}"
  IO.println "choice · safe policies, minimal obstruction, every subset of two report menus"

private def recursion : IO Unit := do
  let title ← load "title"
  check title "owns(Ada,close)" "¬?first"
  check title "owns(Cy,close)" "?first"
  check title "owns(Bo,close)" "never"
  check title "owns(Cy,close)" "never" {repeal := ["Power"]}
  let src ← IO.FS.readFile "books/title.law"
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

private def assumptions : IO Unit := do
  reject "input x()\nassume x()" "missing x()"
  reject "input x() closed\ndefine y()\nunder a if x()\nassume y()" "undeclared relation"
  reject "input x()\nvary x() = a\nassume x()\nassume not x()" "no admissible world"
  let m ← load "dispatch"
  check m "needed()" "always"
  check m "deliver(West)" "?west"
  check m "deliver(West)" "(¬?east ∧ ¬?north)" {hide := ["west"]}
  check m "deliver(West)" "never" {hide := ["north","east","west"]}
  let domain ← get m.possible
  let names := ["northern","eastern","western"]
  let p ← get (Choice.prepare m "deliver" names)
  expect (p.cases.length == 3) "spurious observation"
  let enough ← get (p.disclosures names)
  for on in Decision.settings names do
    expect (enough.eval on.contains == (on.length >= 2)) "two of three reports should suffice"
  let ps := p.parameters
  for hidden in Decision.settings ps do
    let o : Law.Options := {hide := hidden.filterMap fun | .finding n => some n | _ => none}
    let q ← answer m "deliver(North)" o
    for on in Decision.settings ps do
      expect (domain.eval on.contains == (on.length == 1)) "wrong domain"
      if on.length != 1 then continue
      let expected := p.cases.all fun c =>
        !(ps.all fun k => hidden.contains k || on.contains k == c.facts.contains k) ||
          c.facts.contains (.finding "north")
      expect (q.eval on.contains == expected) "wrong universal over admissible completions"
  let make := fun s => parse ("input x()\nvary x() = p\ndefine y()\nunder r if x()\n" ++ s)
  let yes ← get (make "assume x()")
  let no ← get (make "assume not x()")
  let y : Atom := ⟨"y",[]⟩
  expect (yes.distinguish no y).toOption.isNone "disjoint books compared"
  let neither ← get (parse "input x() closed\ndefine y()\nunder r if x()")
  expect ((← get (yes.distinguish neither y)).render == "?p") "impossible separating witness"
  let grounds ← get (no.why y)
  expect (grounds.map (·.2.render) == ["never"]) "excluded ground"
  IO.println "assumptions · all projections, admissibility, grounds, policies and common worlds"

private def languages (terms : String) : IO (Prose.Vocabulary × Prose.Vocabulary) := do
  let grammar ← IO.FS.readFile "views/grammar"
  let words ← IO.FS.readFile ("views/" ++ terms)
  return (← get (Prose.vocabulary "en" grammar words),← get (Prose.vocabulary "he" grammar words))

private def inspection : IO Unit := do
  let (en,he) ← languages "survivorship"
  let b := Examples.Survivorship.disputed
  let (_,english) ← get (en.inspect b)
  let (_,hebrew) ← get (he.inspect b)
  let age := fun (blocks : List Prose.Block) =>
    (blocks.flatMap (·.parts)).find? (·.code == "elder(y, x)")
  let some a := age english | throw (IO.userError "missing age comparison")
  let some z := age hebrew | throw (IO.userError "missing translated comparison")
  expect (a.node == z.node && a.kind == "input" && z.target == "input.elder")
    "age phrase lost its definition"
  let args := fun (blocks : List Prose.Block) =>
    (blocks.flatMap (·.parts)).filter (fun x => x.node.startsWith (a.node ++ "."))
  expect ((args english).map (·.slot) == [1,2] && (args hebrew).map (·.slot) == [2,1])
    "slots followed the printed order"
  expect ((args english).map (·.target) == (args hebrew).reverse.map (·.target))
    "binding changed in the translation"
  let (v,_) ← languages "quorum"
  let (_,qs) ← get (v.inspect Examples.Quorum.book)
  let uses := (qs.flatMap (·.parts)).filter (·.kind == "role")
  let binds := uses.filter (fun p => p.node == p.target)
  expect (binds.length == 3 && (binds.map (·.node)).eraseDups.length == 3)
    "the three independent seat counts must each have a binder"
  for p in binds do
    expect ((uses.filter (·.target == p.node)).length == 2) "seat role escaped its count"
  let (charges,_) ← languages "charges"
  let (_,cs) ← get (charges.inspect (← get (Text.read (← IO.FS.readFile "cases/uk-land-charges/rules.law"))))
  let phrases := cs.flatMap (·.parts)
  expect (phrases.any fun p => p.kind == "input" && p.text.contains "money or money’s worth")
    "a quoted connective split a predicate"
  expect (!phrases.any (·.kind == "or")) "a word inside an input became a logical alternative"
  IO.println "inspector · paired predicates, argument permutations, lexical scope and quoted connectives"

private def publication : IO Unit := do
  let gift ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let samples := [("survivorship","survivorship"),("us-hearsay","hearsay"),
    ("me-overtime","overtime"),("us-preemption","preemption"),("uk-land-charges","charges"),
    ("il-gift","gift")]
  for dir in ← System.FilePath.readDir "cases" do
    unless ← dir.path.isDir do continue
    for f in ← dir.path.readDir do
      unless f.fileName.endsWith ".law" do continue
      let lex := if dir.fileName == "il-gift" then gift else {}
      let b ← get (Text.read (← IO.FS.readFile f.path) lex)
      discard <| get (Text.write b)
  for (path,terms) in (samples.map fun (dir,t) => ("cases/" ++ dir ++ "/rules.law",t)) ++
      [("books/quorum.law","quorum"),("books/ledger.law","ledger")] do
    let lex := if terms == "gift" then gift else {}
    let b ← get (Text.read (← IO.FS.readFile path) lex)
    let (en,he) ← languages terms
    let text ← get (en.publish b)
    let hebrew ← get (he.publish (← get (en.read text)))
    let back ← get (he.read hebrew)
    get (Text.checkRecovery b back)
    expect ((← get (en.publish back)) == text) s!"unstable publication of {path}"
    discard <| get back.build
    if terms == "survivorship" then get (Text.checkRecovery Examples.Survivorship.book b)
    if terms == "quorum" then get (Text.checkRecovery Examples.Quorum.book b)
  let quoted := "input x() closed\ndefine y()\nunder \"5(1)(c) for # if \"\"paid\"\"\" if x() # note"
  let (quotedBook,out) ← get (Text.transcribe quoted {} gift)
  let (back,src) ← get (Text.transcribe out gift {})
  get (Text.checkRecovery quotedBook back)
  expect (src == quoted) "quoted citation changed"
  let q ← get quotedBook.build
  expect (q.grounds.map Ground.label == ["5(1)(c) for # if \"paid\""]) "quoted label lost"
  reject (quoted ++ "\"\nunder \"unfinished if x()") "unterminated"
  let grammar ← IO.FS.readFile "views/grammar"
  for bad in ["p | $1 x $1", "p | $2","p | phrase\nq | phrase"] do
    expect (Prose.vocabulary "en" grammar ("language | en\n" ++ bad)).toOption.isNone "invalid terms"
  let (quorum,_) ← languages "quorum"
  let nested ← get (Text.read "type Seat = A, B
input present(Seat) closed
define quorate()
under Vote if (present(@A) or present(@B)) and 2 * (1 + (2 + 3)) > 10")
  discard <| get (Text.write nested)
  let both := {quorum with values := [("A","seat A"),("B","seat B")]}
  discard <| get (both.publish nested)
  let q := Examples.Quorum.book
  let words ← get (quorum.publish q)
  let strict ← get (quorum.read (words.replace "is at least" "exceeds"))
  expect (Text.checkRecovery q strict).toOption.isNone "strictness vanished in publication"
  let diff ← get ((← get q.build).distinguish (← get strict.build) ⟨"quorate",[]⟩)
  expect (diff == .result false) "three times a number of seats cannot equal ten"
  let (en,he) ← languages "survivorship"
  let b := Examples.Survivorship.disputed
  let page ← get (he.publish b)
  expect (he.read (page ++ "define hidden()")).toOption.isNone "concealed rule"
  expect (he.read (page ++ "assume elder(@wife,@husband)")).toOption.isNone "concealed constraint"
  expect (en.publish Examples.Quorum.book).toOption.isNone "missing vocabulary"
  let changed := page.replace "‹אדם א› צעיר יותר מ־‹אדם ב›" "‹אדם ב› צעיר יותר מ־‹אדם א›"
  let edited ← get (he.read changed)
  expect (Text.checkRecovery b edited).toOption.isNone "reversed arguments escaped detection"
  let english ← get (en.publish edited)
  expect (english.contains "‹person A› is older than ‹person B›") "role order in translation"
  let m ← get b.build
  let n ← get ((en.read english).bind Book.build)
  check m "survived(wife,husband)" "¬?his"
  check n "survived(wife,husband)" "?hers"
  check m "survived(wife,husband)" "?hers" {repeal := ["184 Younger deemed to survive"]}
  let diff ← get (m.distinguish n ⟨"survived",["wife","husband"]⟩)
  expect (diff.render == "(¬?hers ∧ ¬?his)") "amendment changed the wrong situations"
  IO.println "publication · source recovery, bilingual books, Lean authorship and a role reversal"

def main : IO Unit := do
  assumptions
  inspection
  publication
  validation
  conditions
  arithmetic
  recursion
  choices
  circuits
