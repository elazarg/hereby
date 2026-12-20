import Law
import Tests.Schedule
import Tests.Quantity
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

private def bad (v : Except String α) (msg : String) : IO Unit := do
  match v with
  | .ok _ => throw (IO.userError s!"expected rejection for {msg}")
  | .error e => expect (e.contains msg) s!"expected {msg}, received {e}"

private def reject (src msg : String) : IO Unit := bad (parse src) msg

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

private def alternatives : IO Unit := do
  let market ← get (parse ((← IO.FS.readFile "books/market.law") ++ "
define secure()
  under Guarantee if across every (pass()) (some g:Ground (eligible(g)))
define retain()
  under Fixed if some g:Ground (across every (pass()) (eligible(g)))
define can_cover()
  under Possible if across some (pass()) (covered())"))
  for o in ([{}, {repeal := ["8.2 Delay"]}, {vary := ["8.2 Shortfall"]}] : List Law.Options) do
    check market "retain()" "never" o
    for (modal,outer) in [("secure()",{o with hide := ["pass"]}),
                            ("can_cover()",{o with someOf := ["pass"]})] do
      expect ((← answer market modal o) == (← answer market "covered()" outer))
        s!"inside and outside differ on {modal}"
  check market "secure()" "(?d ∧ ?s)"
  check market "can_cover()" "(?d ∨ ?s)"
  let dispatch ← get (parse ((← IO.FS.readFile "books/dispatch.law") ++ "
define possible()
  under Joint if across some (called(@West),called(@East)) (deliver(@West))
define separate()
  under Single if across some (called(@West)) (across some (called(@East)) (deliver(@West)))
define one()
  under Count if across every (called(@West),called(@East),called(@North)) (count d:Depot (deliver(d)) = 1)"))
  check dispatch "possible()" "¬?north"
  check dispatch "separate()" "(¬?east ∧ ¬?north)"
  check dispatch "one()" "always"
  let recursive ← get (parse "type T = 1, 2, 3, 4, 5, 6, 7, 8
input first()
input other()
vary first() = start
vary other() = not start
define reached(x:T)
  under Start if x = 1 and first()
  under Step for y:T if y + 1 = x and reached(y)
  under Again if reached(x) and reached(x)
define complete()
  under Alias if across every (other()) (other() or reached(@8))
define last()
  under Hit if applies \"Step\" reached(@8)")
  check recursive "complete()" "always"
  check recursive "complete()" "never" {repeal := ["Step"]}
  check recursive "last()" "?start"
  check recursive "last()" "never" {repeal := ["Step"]}
  reject "input p()\ndefine x()\nunder R if across every (p()) (x())" "missing p()"
  let intro := "input p() closed\ndefine x()\nunder R if "
  reject (intro ++ "across some (x()) (p())") "expects an input"
  reject (intro ++ "across every (p()) (x())") "cycle"
  reject (intro ++ "applies \"Z\" x()") "no clause"
  reject (intro ++ "not applies \"R\" x()") "cycle"
  reject (intro ++ "p()\nassume across every (p()) (p())") "assumptions cannot"
  reject "input p()\ninput x() closed\ndefine y()\nunder R if across every (x()) (x() and p())" "missing p()"
  IO.println "alternatives · quantifier order, joint choices, assumptions, aliases, recursion and repeal"

private def records : IO Unit := do
  let src := "type N = 500
input cost(N) open
define current(n:N)
under Charge if cost(n)
define established(n:N)
under Proof if across every (cost(n)) (current(n))"
  let b ← get (Text.read src)
  let m ← get b.build
  check m "current(500)" "awaiting cost(500)"
  check m "established(500)" "never"
  check (← get (parse (src ++ "\nyes cost(500)"))) "established(500)" "always"
  let total ← get (Text.measure "2 * sum i:N, n:N (current(n))")
  let values ← get (b.value total)
  expect ((← get (b.value (← get (Text.measure "2 * sum n:N (current(n))")))) == values)
    "an unindexed sum changed a pending amount"
  expect (values.map Prod.fst == [0,1000]) "omitted an amount outside the input domain"
  let (some (_,zero), some (_,thousand)) := (values[0]?,values[1]?) | throw (IO.userError "totals")
  expect (zero.render == "¬awaiting cost(500)" && thousand.render == "awaiting cost(500)")
    "wrong conditions on totals"
  let fixed ← get (b.value total {repeal := ["Charge"]})
  expect (fixed == [(0,.result true)]) "repeal did not reach the total"
  let count ← get (Text.measure "count x:N (across some (cost(x)) (current(x)))")
  expect ((← get (b.value count)) == [(1,.result true)]) "quantity missed its modal prerequisite"
  let required ← get (Text.read "type N = 500\ninput cost(N)")
  expect (required.value (← get (Text.measure "count x:N (cost(x))"))).toOption.isNone
    "unchecked quantity consumed a missing row"
  let both ← get (Text.read (src ++ "\nextend N = 600"))
  let ledger ← get (Text.read (← IO.FS.readFile "books/ledger.law"))
  let read := fun term => Text.measure term >>= ledger.value
  expect ((← get (read "sum a:Amount (payable(rent,a))")) == [(5,.result true)]) "single item"
  expect ((← get (read "count rent:Item (payable(@rent,5) and rent = fuel) + count a:Amount (payable(rent,a))"))
    == [(2,.result true)]) "quantity shadowing or binder escaped its scope"
  expect ((← get (read "sum a:Amount (some i:Item (payable(i,a)))")).map Prod.fst == [5,7])
    "sum over distinct amounts counted repeated items"
  expect ((← get (read "sum i:Item, j:Item, a:Amount (i = j and payable(i,a))")).map Prod.fst == [5,9])
    "multi-index sum lost an occurrence"
  expect (read "sum a:Amount (payable(missing,a))").toOption.isNone "untyped quantity argument"
  reject "type N = 1\ninput cost(N) closed\ndefine p()\nunder Test if sum n:N (cost(1)) > 0"
    "unbound role"
  let projection ← get (Projection.check both "current" ["cost.1"])
  expect (projection.records == 4 && projection.difference.isSome) "lost pending input projection"
  -- Irrelevant visible bits multiply both counts. Repeated observations
  -- share a bit. A finding tied to an assumption or the result must stay.
  let enlarged ← get (Text.read (src ++ "
extend N = 600
type Extra = a, b, c, d, e, f, g, h, i, j, k, l, m, n, o, p, q
input extra(Extra) open
input mirror(N) closed
vary mirror(500) = same
vary mirror(600) = same"))
  let expanded ← get (Projection.check enlarged "current" ["cost.1"])
  let some diff := expanded.difference | throw (IO.userError "factoring hid a projection difference")
  expect (expanded.records == 4 * 2^18 && expanded.summaries == 2 * 2^18 &&
    diff.first.settings.length == 20 && diff.first.holds != diff.second.holds) "wrong projection multiplicity"
  let shared ← get (Text.read (src ++ "
extend N = 600
vary cost(500) = first
vary cost(600) = not first
input receipt() closed
vary receipt() = first"))
  let preserved ← get (Projection.check shared "current" ["cost.1"])
  expect (preserved.records == 2 && preserved.summaries == 2 && preserved.difference.isNone)
    "a retained receipt distinguishes which amount was charged"
  for (guardFact,counts) in [("assume mirror(@500)",(4,2)),
      ("assume cost(@500) or not mirror(@500)",(6,3))] do
    let linked ← get (Text.read (src ++ "
extend N = 600
input mirror(N) closed
vary mirror(500) = flag
" ++ guardFact))
    let report ← get (Projection.check linked "current" ["cost.1"])
    expect ((report.records,report.summaries) == counts) "discarded constrained input"
  reject (src ++ "\nextend N = 500") "distinct"
  reject (src ++ "\nextend Missing = 1") "unknown domain"
  let record := Compose.Part.mk .record "record" (← get (Text.read "type N = 600"))
  let base := Compose.Part.mk .book "base" b
  let assembled ← get (Compose.assemble [record,base] [] ["N"])
  get (Text.checkRecovery both assembled.book)
  expect (Compose.assemble [record,base] []).toOption.isNone "implicit type extension"
  expect (Compose.assemble [base] [] ["N"]).toOption.isNone "missing extension"
  IO.println "records · pending answers, domain extension, projection and computed amounts"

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

/-- Compare the quantifiers in a book with grouping complete records by
    their reports. Check the entire set of actions, including empty replies. -/
private def observations (name action : String) (names : List String) : IO Unit := do
  let b ← get (Text.read (← IO.FS.readFile s!"books/{name}.law"))
  let m ← get b.build
  let some r := b.relations.find? (·.name == action) | throw (IO.userError action)
  let body := Formula.call ⟨action,r.roles.map (Term.role ·.1)⟩
  for selected in Decision.settings names do
    let p ← get (Choice.prepare m action selected)
    let reports := (m.outputs.filter (selected.contains ·.name)).map fun a =>
      Call.mk a.name (a.args.map Term.value)
    let add := fun label all =>
      Relation.mk label r.roles [⟨label,[],.across all none body (reports.map fun r => (r,r))⟩] none
    let n ← get {b with relations := b.relations ++ [add "sure" true, add "possible" false]}.build
    let rows := p.plan
    for c in p.cases do
      let state := n.run (fun k => Law.Options.base {} k || c.facts.contains k)
      let some row := rows.find? (·.signal == c.reports) | throw (IO.userError "missing signal")
      for a in p.menu do
        let possible := p.cases.any fun t => t.reports == c.reports && t.good.contains a
        expect (state (.cell ⟨"sure",a.args⟩) == row.actions.contains a &&
                state (.cell ⟨"possible",a.args⟩) == possible) s!"{name} {selected} {a}"

/-- Independent oracle for every Boolean decision on three bits. A pair
    of fixed reports may fail even when the second can depend on the first. -/
private def binaryInquiries : IO Unit := do
  let axes := ["x","y","z"]
  let worlds := Decision.settings axes
  let yes : Atom := ⟨"yes",[]⟩
  let no : Atom := ⟨"no",[]⟩
  for winning in Decision.settings worlds do
    let constant := fun (ws : List (List String)) =>
      ws.all winning.contains || ws.all (!winning.contains ·)
    let after := fun (ws : List (List String)) (key : String) (done : List (List String) → Bool) =>
      [true,false].all fun b => done (ws.filter fun w => w.contains key == b)
    let one := fun ws => axes.any fun key => after ws key constant
    let expected := if constant worlds then 0 else if one worlds then 1
      else if axes.any (fun key => after worlds key one) then 2 else 3
    let cases := worlds.map fun w =>
      Choice.Case.mk [] (w.map fun k => ⟨k,[]⟩) [if winning.contains w then yes else no]
    let p : Choice.Problem := ⟨[],[yes,no],cases,axes⟩
    let some (n,t) ← get p.inquire | throw (IO.userError "missing decision tree")
    expect (n == expected && (n == 0 || !p.valid (n-1) t)) s!"wrong depth on {winning}"

private def inquiry : IO Unit := do
  observations "dispatch" "deliver" ["eastern","northern","western"]
  observations "filing" "feasible" ["visible","cleared","letter"]
  observations "triple" "safe" ["isA","isB","isC"]
  let m ← load "inquiry"
  check m "request(East)" "?livesEast"
  check m "request(West)" "¬?livesEast"
  check m "adaptive()" "always"
  check m "fixed()" "never"
  check m "adaptive()" "never" {repeal := ["Western extract"]}
  let names := ["east","west","district"]
  let p ← get (Choice.prepare m "correct" names)
  let fixed ← get (p.disclosures names)
  for subset in Decision.settings names do
    expect (fixed.eval subset.contains == (subset.length == 3)) "wrong fixed menu"
  let some (2,t@(.ask "district" _)) ← get p.inquire | throw (IO.userError "ask district first")
  expect (!{p with available := ["east","west"]}.valid 2 t) "accepted forbidden report"
  expect (← get (← get (Choice.prepare m "correct" ["district","east"])).inquire).isNone "missing west"
  let d ← load "dispatch"
  let some (1, .ask _ branches) ← get (← get (Choice.prepare d "deliver" ["deliver"])).inquire
    | throw (IO.userError "one complete report should suffice")
  expect (branches.length == 3) "lost a reply"
  let reviewer ← load "review"
  check reviewer "independent()" "(§Correction ∧ §Independent access)"
    {vary := ["Correction","Independent access"]}
  check reviewer "from_copy(pay)" "never"
  check reviewer "implements(pay)" "?entry"
  let mandate ← get (parse ((← IO.FS.readFile "books/mandate.law") ++ "
define possible()
  under Possible if across some record (effective(@Thu))
define guaranteed()
  under Guaranteed if across every record (effective(@Thu))
define reported()
  under Known if across every record matching (effective(@Thu)) (effective(@Thu))
define partial_scope()
  under OnlyWednesday if across every (begins(@Wed)) (effective(@Thu))"))
  check mandate "possible()" "always"
  check mandate "guaranteed()" "never"
  for q in ["reported()","partial_scope()"] do
    check mandate q "effective(Thu) awaiting covered(Thu)"
  -- No source, report or action mentions z. To change both x and y
  -- together an admissible alternative must still be able to change z.
  let correlated ← get (parse "input x() open
input y() open
input z() open
assume (x() and y() and z()) or (not x() and not y() and not z())
define joint()
  under Joint if across some record (x())
define local_change()
  under Local if across some (x(),y()) (x())
define agree()
  under Observed if across every record matching (y()) (x())")
  check correlated "joint()" "always"
  check correlated "local_change()" "awaiting z()"
  check correlated "agree()" "awaiting y()"
  let b ← get (Text.read "type Case = A, B
input x() open
define local_answer()
  under Seen if across every (x()) matching (x()) (x())")
  let ctx ← get (b.inContext [("c","Case")])
  check (← get ctx.build) "local_answer(A)" "awaiting x(A)"
  let intro := "input p() closed\ndefine x()\nunder R if across every record matching "
  reject (intro ++ "(x()) (p())") "cycle"
  reject (intro ++ "() (p())") "at least one"
  reject (intro ++ "(no_such()) (p())") "undeclared relation"
  reject (intro ++ "(p(@a)) (p())") "expects 0 arguments"
  binaryInquiries
  IO.println "inquiry · all 256 binary decisions, report menus, constrained records and provider scope"

private def jointRecords : IO Unit := do
  let m ← get (parse "input filed()
input note()
input other()
vary filed() = f
vary note() = report
vary other() = not report
define claim()
  under Filing if filed()
define certain()
  under Proof if across every record (claim())")
  let cell := fun name => Wire.cell ⟨name,[]⟩
  let onOnly := fun (bits : List Parameter) (_ : State Wire Bool) => bits
  let (base,rows) ← get (m.enumerate [cell "claim"] onOnly)
  expect (base == [.finding "f"] && rows.length == 2) "unrequested support"
  let extra := Wire.param (.finding "report")
  let (both,more) ← get (m.enumerate [extra,cell "claim"] onOnly)
  expect (both.length == 2 && more.length == 4) "explicit finding was dropped"
  let hit := Wire.ground ⟨"Filing",⟨"claim",[]⟩,[]⟩
  let ports := [cell "claim",hit,cell "certain",cell "note",cell "other",extra]
  let (ps,tests) ← get <| m.enumerate ports (fun bits state =>
    let expected := bits.contains (.finding "f") && bits.contains (.provision "Filing")
    state hit == expected && state (cell "claim") == expected && !state (cell "certain") &&
      state (cell "note") == state extra && state (cell "other") != state extra)
    {vary := ["Filing"]}
  expect (ps.length == 3 && tests.length == 8 && tests.all id)
    "aliases, a provision switch or a modal question were evaluated in different records"
  for k in [Wire.param (.finding "typo"),cell "typo"] do
    expect (m.enumerate [k] onOnly).toOption.isNone "silently substituted false for an unknown port"
  expect (m.enumerate ports onOnly {hide := ["f"]}).toOption.isNone "hidden rows"
  let dispatch ← load "dispatch"
  let (_,allowed) ← get (dispatch.enumerate [] onOnly)
  expect (allowed.length == 3 && allowed.all (·.length == 1)) "ignored assumptions"
  let mandate ← load "mandate"
  let (answers,states) ← get (mandate.enumerate [.cell ⟨"review",["Thu"]⟩] onOnly)
  expect (answers.length == 2 && answers.all (· matches .provider ..) && states.length == 4)
    "uncovered answers share only their coverage key"
  let pending ← get (parse "input item() open")
  let (keys,_) ← get (pending.enumerate [cell "item"] onOnly)
  expect (keys == [.pending ⟨"item",[]⟩]) "open input lost its identity"
  IO.println "joint records · assumptions, extra findings, grounds, reports, pending and provider keys"

private def comparisons : IO Unit := do
  -- Same record, different questions. A false left answer must match a
  -- false right answer. A universal with no counterpart is vacuous.
  let fixed ← get (parse "input high() closed
input low() closed
yes high()
define exists_match()
  under Exists if across some record matching (high() with low()) (high())
define vacuous()
  under Vacuity if across every (high()) matching (low() with high()) (low())
define same()
  under Negative if across some record matching (low() with low()) (high())")
  check fixed "exists_match()" "never"
  check fixed "vacuous()" "always"
  check fixed "same()" "always"
  let review ← get (parse "input file() closed
yes file()
define complete()
  under Entry if file()
define known()
  under Record if across every record (complete())")
  check review "known()" "§Entry" {vary := ["Entry"]}
  let uncovered ← get (parse "input file() closed
define complete() when file()
  under Entry if file()
define possible()
  under Record if across some record (complete())
define certain()
  under Strict if across every record (complete())")
  check uncovered "possible()" "always"
  check uncovered "certain()" "never"
  let b ← get (Text.read "input x() open
input y() open
input z() open
define seen()
  under Joint if across some record matching (x() with y(), z()) (y() and z())
define separate()
  under Separate if across every (x()) matching (x() with y()) (z())")
  let ctx ← get (b.inContext [("c","Case")])
  let n ← get {ctx with domains := [("Case",["A","B"])]}.build
  let seen ← answer n "seen(A)"
  let separate ← answer n "separate(A)"
  let keys := ["x","y","z"].map fun k => Parameter.pending ⟨k,["A"]⟩
  for on in Decision.settings keys do
    let read := fun t => on.contains (.pending ⟨t,["A"]⟩)
    expect (seen.eval on.contains == (read "x" && read "z")) "mixed report list"
    expect (separate.eval on.contains == (read "x" != read "y" || read "z")) "source list changed left report"
  for view in ["x() with p()","p() with x()"] do
    reject ("input p() closed\ndefine x()\nunder R if across some record matching (" ++
      view ++ ") (p())") "cycle"
  let intro := "input p() closed\ndefine x()\nunder R if across some record matching "
  reject (intro ++ "(p() with missing()) (p())") "undeclared relation"
  reject (intro ++ "(p() with p(@a)) (p())") "expects 0 arguments"
  let a ← Compose.load "examples/properties/grants.parts"
  let m ← get a.book.build
  let powers := ["Named award","Residence"]
  check m "breach()" "(§Named award ∨ §Residence)" {vary := powers}
  check m "payable(Ada)" "never"
  check m "payable(Ada)" "always" {repeal := ["Suspension"]}
  check m "breach()" "always" {repeal := ["Suspension"]}
  check m "payable(Bea)" "awaiting passed(Bea)" {repeal := powers}
  -- Compare the two-record formula to a direct search over 16 × 16
  -- pairs of records, both applicants and every combination of powers.
  let people := ["Ada","Bea"]
  let bit := fun r p => Parameter.pending ⟨r,[p]⟩
  let records := Decision.settings (["passed","resident"].flatMap fun r => people.map (bit r))
  for enabled in Decision.settings powers do
    let policy := fun (w : List Parameter) p =>
      w.contains (bit "passed" p) || (enabled.contains "Residence" && w.contains (bit "resident" p))
        || (enabled.contains "Named award" && p == "Ada")
    for p in people do
      for q in people do
        let d ← answer m s!"unequal({p},{q})" {repeal := powers.filter (!enabled.contains ·)}
        for w in records do
          let expected := policy w p && records.any fun v =>
            w.contains (bit "passed" p) == v.contains (bit "passed" q) && !policy v q
          expect (d.eval w.contains == expected) "comparison against a different applicant"
  let family ← Compose.load "examples/properties/family.parts"
  let king ← get family.book.build
  check king "king(John,0)" "always"
  check king "king(Ari,1)" "?elder_survives"
  check king "king(Cy,2)" "?elder_survives"
  check king "king(Ben,2)" "¬?elder_survives"
  for t in [0,1,2] do check king s!"settled({t})" "always"
  check king "settled(1)" "never" {repeal := ["Founding designation"]}
  let brothers ← Compose.load "examples/properties/brothers.parts"
  let tied := brothers.book.evidence.map fun (a,e) =>
    (a,if a.name == "born" then Expr.lit (a.args.getLast? == some "1970") else e)
  let tie ← get {brothers.book with evidence := tied}.build
  check tie "eldest(Ari,John,1)" "always"
  check tie "eldest(Ben,John,1)" "always"
  check tie "settled(1)" "never"
  let noneAlive := tied.filter fun (a,_) => !(a.name == "alive" && a.args.getLast? == some "1")
  check (← get {brothers.book with evidence := noneAlive}.build) "settled(1)" "never"
  IO.println "properties · paired records, common criteria, independent remedy, succession and ties"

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

private def typedBooks : IO Unit := do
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

private def agreement : IO Unit := do
  let b ← get (Text.read (← IO.FS.readFile "examples/typed/delivery.law"))
  let (en,he) ← languages "typed"
  for (v,correct,wrong,features) in [(en,"owes","owe","singular"),(he,"חייבת","חייב","feminine singular")] do
    let (page,blocks) ← get (v.inspect b)
    let pieces := blocks.flatMap (·.parts)
    expect (pieces.any fun p => p.text == correct && p.typing == "Obligation" &&
      p.grammar.contains "Verb owe" && p.grammar.contains features) "missing inflection"
    expect (pieces.any fun p => p.code == "s:Sender" && p.grammar.contains "Noun phrase" &&
      p.typing == "role Sender = Person") "missing role type"
    expect (pieces.any fun p => p.kind == "mul" && p.typing == "crown") "untyped multiplication"
    expect (pieces.any fun p => p.kind == "sub" && p.typing == "day") "untyped difference"
    expect (v.read (page.replace correct wrong)).toOption.isNone "accepted disagreement"
  let grammar ← IO.FS.readFile "views/grammar"
  let table ← IO.FS.readFile "views/typed"
  let parseTerms := fun s => Prose.vocabulary "en" grammar s
  for marker in ["[verb owe 0]","[verb owe 5]","[adjective owe 1]","[verb owe 1","[verb 1]"] do
    expect (parseTerms (table.replace "[verb owe 1]" marker)).toOption.isNone "bad agreement slot"
  let missing ← get (parseTerms (table.replace "singular=owes" "other=owes"))
  expect (missing.publish b).toOption.isNone "silently chose a default form"
  let unmarked ← get (parseTerms (table.replace "noun role s | singular | feminine singular" ""))
  expect (unmarked.publish b).toOption.isNone "accepted an unmarked subject"
  let plural ← get (parseTerms (table.replace "noun role s | singular" "noun role s | plural"
    |>.replace "the sender" "the senders"))
  expect ((← get (plural.publish b)).contains "‹the senders› owe ‹the recipient›") "plural agreement"
  let edited ← get (en.publish b)
  let swapped := edited.replace "‹the sender› delivered ‹the parcel› to ‹the recipient›"
    "‹the recipient› delivered ‹the parcel› to ‹the sender›"
  expect (en.read swapped).toOption.isNone "accepted reversed role types from prose"
  let (ledger,_) ← languages "ledger"
  let page ← get (ledger.publish (← get (Text.read (← IO.FS.readFile "books/ledger.law"))))
  expect ((ledger.read (page.replace "is payable" "are payable")).toOption.isNone) "accepted amount A are payable"
  IO.println "agreement · bilingual inflection, role order, missing forms and invalid edits"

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

/-- Replacing a period assessment with a calculation must preserve every
    downstream answer and direct ground, even when the dates are incomplete. -/
private def periods : IO Unit := do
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

private def statutes : IO Unit := do
  let independent ← Compose.load "examples/statutes/independent.parts"
  let m ← get independent.book.build
  let first := Atom.mk "first.effective" []
  let second := Atom.mk "second.effective" []
  check m first.text "always"
  check m second.text "?order"
  check m first.text "always" {repeal := ["second.1 commencement"]}
  check m second.text "?order" {repeal := ["first.1 commencement"]}
  let [(g,hit)] ← get (m.why first) | throw (IO.userError "expected exactly one ground")
  expect (g.label == "first.1 commencement" && hit == .result true) "lost the first ground"
  let linked ← Compose.load "examples/statutes/linked.parts"
  for lang in ["en","he"] do
    let v ← linked.vocabulary lang (← IO.FS.readFile "views/grammar")
    discard <| get (v.publish linked.book)
    discard <| get (v.publish independent.book)
  let n ← get linked.book.build
  check n second.text "?first.gazetted"
  check n second.text "never" {repeal := ["first.1 commencement"]}
  check n first.text "?first.gazetted" {repeal := ["second.1 commencement"]}
  let trace ← get (linked.trace second.name)
  for file in ["first.law as first","second.law as second","link.law","publication.law as first"] do
    expect (trace.any (·.contains file)) s!"lost origin {file}"
  IO.FS.withTempDir fun dir => do
    let assemble := fun (src : String) => do
      IO.FS.writeFile (dir / "test.parts") src
      Compose.load (dir / "test.parts")
    let invalid := fun (src msg : String) => do
      let result ← try
        let a ← assemble src
        pure (a.book.build.map fun _ => ())
      catch e => pure (.error e.toString)
      let .error e := result | throw (IO.userError s!"expected {msg}")
      expect (e.contains msg) e
    IO.FS.writeFile (dir / "rule.law") "type Person = Ada
role Applicant = Person
input seen(Applicant)
input disputed(Applicant)
input confirmed(Applicant)
input registered(Applicant) closed
input missing(Applicant) open
vary seen(Ada) = vote
vary disputed(Ada) = not vote
vary confirmed(Ada) = report
assume count x:Applicant (disputed(x) or confirmed(x)) = 1
define effective(x:Applicant) when registered(x)
under \"1. commencement\" if seen(x)
category effective = Status
define reason(x:Applicant)
under Ground if applies \"1. commencement\" effective(x)
define possible()
under Possible if across some (seen(@Ada)) (some x:Applicant (reason(x)))"
    IO.FS.writeFile (dir / "record.law") "yes registered(Ada)"
    IO.FS.createDir (dir / "rules")
    IO.FS.writeFile (dir / "rules" / "module.parts") "include inner.parts"
    IO.FS.writeFile (dir / "rules" / "inner.parts") "book ../rule.law as x"
    let nested ← assemble "include rules/module.parts\nrecord record.law as x"
    check (← get nested.book.build) "x.effective(Ada)" "?x.vote"
    expect ((← get (nested.trace "x.effective")).any (·.contains "rules/../rule.law as x"))
      "lost origin of included part"
    invalid "include rules/module.parts\ninclude rules/module.parts" "duplicate domain"
    invalid "include rules/module.parts as z" "expected include PATH"
    IO.FS.writeFile (dir / "rules" / "inner.parts") "include ../test.parts"
    invalid "include rules/module.parts" "circular manifest inclusion"
    let a ← assemble "book rule.law as x\nbook rule.law as y\nrecord record.law as x"
    let both ← get a.book.build
    let domain ← get both.possible
    for on in Decision.settings (["x.vote","x.report","y.vote","y.report"].map Parameter.finding) do
      let valid := fun (owner : String) => !on.contains (.finding (owner ++ ".vote")) ||
        on.contains (.finding (owner ++ ".report"))
      expect (domain.eval on.contains == (valid "x" && valid "y")) "assumptions leaked across books"
    check both "x.effective(Ada)" "?x.vote"
    check both "x.reason(Ada)" "never" {repeal := ["x.1. commencement"]}
    -- Only the vote varies. A positive vote still needs its own report.
    check both "x.possible()" "?x.report"
    check both "y.effective(Ada)" "y.effective(Ada) awaiting y.registered(Ada)"
    expect (a.book.category "x.effective" == "Status" && a.book.carrier "y.Applicant" == "y.Person")
      "lost category or role carrier"
    let source ← get (Text.write a.book)
    get (Text.checkRecovery a.book (← get (Text.read source)))
    expect (source.contains "vary y.disputed(Ada) = not y.vote" && source.contains "input x.missing")
      "lost finding, sign or input"
    invalid "book rule.law\nbook rule.law" "duplicate domain"
    invalid "book rule.law as a.b" "invalid part name"
    invalid "book rule.law as a as b" "repeated part name"
    IO.FS.writeFile (dir / "audit.law") "define supported(x:x.Applicant)
under Test if applies \"x.1. commencement\" x.effective(x)
define missing(x:x.Applicant)
under Pending if x.missing(x)
define section.one()
under Local if some x:x.Applicant (supported(x))
define via_section()
under Link if applies \"Local\" section.one()"
    let audit ← assemble "book audit.law as z\nrecord record.law as x\nbook rule.law as x"
    let shared ← get audit.book.build
    check shared "z.via_section()" "?x.vote"
    check shared "z.via_section()" "never" {repeal := ["z.Local"]}
    check shared "z.missing(Ada)" "awaiting x.missing(Ada)"
    IO.FS.writeFile (dir / "fees.law") "type Fees = 10
unit Fees = Amount
define enough(a:Amount, f:Fees)
under Test if a < f"
    IO.FS.writeFile (dir / "amount.law") "type Amount = 5"
    let money ← assemble "book fees.law as fund\nrecord amount.law as fund"
    check (← get money.book.build) "fund.enough(5,10)" "always"
    invalid "book fees.law as fund\nrecord amount.law" "fund.Amount"
    IO.FS.writeFile (dir / "clock.law") "type Day = 1, 2
point Day = day
input listed(Day) closed
input active() closed
define valid(t:Day)
under Later if active() and listed(t) and clock.before(@1,t)"
    IO.FS.writeFile (dir / "people.law") "type Person = Ada, Bo
yes act.active(Ada)
yes act.listed(2)"
    for f in ["order.lib","order.law","order.contract"] do
      IO.FS.writeFile (dir / f) (← IO.FS.readFile ("library/" ++ f))
    invalid "book clock.law as clock\nuse order.lib as clock" "both a part and a library"
    let plan := "book clock.law as act within owner:Person sharing listed
record people.law
use order.lib as clock
bind clock.Time act.Day"
    let calendar ← assemble plan
    let inverse ← assemble (plan.replace "sharing listed" "varying active")
    get (Text.checkRecovery calendar.book inverse.book)
    for (option,msg) in [("varying","requires a context"),("varying active active","repeated varying"),
        ("varying act.active","unknown varying input"),("varying valid","unknown varying input"),
        ("sharing active listed","expects 0 arguments")] do
      invalid (plan.replace "sharing listed" option) msg
    invalid "book clock.law varying active" "requires a context"
    let clock ← get calendar.book.build
    check clock "act.valid(Ada,2)" "always"
    check clock "act.valid(Bo,2)" "never"
    expect (calendar.book.annotation "act.Day" == some (.point "day")) "renamed an external axis"
  IO.println "statutes · namespace isolation, links, attribution, coverage, units and recovery"

private def contextInterfaces : IO Unit := do
  IO.FS.withTempDir fun dir => do
    let load := fun (manifest client : String) => do
      IO.FS.writeFile (dir / "client.law") client
      IO.FS.writeFile (dir / "test.parts") (manifest ++ "\ninterpretation client.law")
      Compose.load (dir / "test.parts")
    let rejectUse := fun (manifest client msg : String) => do
      let err ← try
        discard <| load manifest client
        pure ""
      catch e => pure e.toString
      expect (err.contains msg) s!"expected {msg}, received {err}"
    IO.FS.writeFile (dir / "rules.law") "input report() open
input admitted() closed
define eligible()
under Accepted if admitted() and report()
define result()
under Adopt if eligible()"
    IO.FS.writeFile (dir / "record.law") "type Stage = trial, appeal
type Use = truth, notice
yes act.admitted(trial,notice)
yes act.admitted(appeal,notice)"
    let plan := "book rules.law as act within stage:Stage use:Use varying admitted
record record.law"
    let limited := plan ++ "\nexpose act.result at trial notice"
    let good := "define usable()\nunder Client if act.result(@trial,@notice)"
    let wrong := good.replace "@trial" "@appeal"
    let a ← load limited good
    let m ← get a.book.build
    check m "usable()" "awaiting act.report()"
    check m "act.eligible(appeal,notice)" "awaiting act.report()"
    check m "act.result(trial,truth)" "never"
    expect ((← get (a.trace "usable")).any (·.contains "expose act.result at trial notice"))
      "trace lost the context restriction"
    -- Both stages give the very same answer. Only the boundary distinguishes them.
    check (← get (← load plan wrong).book.build) "usable()" "awaiting act.report()"
    rejectUse limited wrong "Client calls act.result(@appeal, @notice)"
    rejectUse limited (good.replace "result" "eligible") "unexposed output"
    rejectUse limited "define test(s:Stage)\nunder Dynamic if act.result(s,@notice)" "literal context"
    rejectUse limited "define test() when act.result(@trial,@truth)\nunder Guard if act.report()" "coverage of test"
    rejectUse limited "assume act.result(@trial,@truth)" "assumption 1"
    rejectUse limited "define count_test()\nunder T if count s:Stage (act.result(s,@notice)) > 0" "T calls"
    rejectUse limited "define ground()\nunder G if applies \"act.Adopt\" act.result(@appeal,@notice)" "G calls"
    rejectUse limited "define test()\nunder View if across some record matching (act.result(@trial,@notice) with act.result(@appeal,@notice)) (act.report())" "View calls"
    for (row,msg) in [("act.report at trial notice","unknown output"),("act.result at trial","expects context"),
        ("act.result at trial sale","unknown use value"),("act.result at trial notice","repeated expose"),
        ("usable at trial","has no context"),("act.result at","expected expose")] do
      rejectUse (limited ++ "\nexpose " ++ row) good msg
    let both ← load (limited ++ "\nexpose act.result at appeal notice") wrong
    get (Text.checkRecovery (← load plan wrong).book both.book)
    -- An imported contract refers to shared ports both directly and via
    -- library outputs. A binding cannot give one provider two policies.
    for f in ["evidence.lib","evidence.law","evidence.contract"] do
      IO.FS.writeFile (dir / f) (← IO.FS.readFile ("library/" ++ f))
    let lib := "use evidence.lib as proof within stage:Stage sharing reports disputes
bind proof.Source Source
bind proof.Issue Issue
bind proof.reports supports
bind proof.disputes denies
bind proof.admitted accepted
expose proof.supported at trial"
    let data := "type Source = log
type Issue = notice
type Stage = trial, appeal
input supports(Source,Issue) closed
input denies(Source,Issue) closed
input accepted(stage:Stage,Source) closed
define found()
under Source if proof.supported(@trial,@notice)"
    let inst ← load lib data
    expect ((← get inst.verify).all (·.2.passed)) "shared ports in a library contract"
    let inverse ← load (lib.replace "sharing reports disputes" "varying admitted") data
    get (Text.checkRecovery inst.book inverse.book)
    rejectUse lib (data.replace "@trial" "@appeal") "literal context"
    rejectUse (lib.replace "sharing reports disputes" "varying accepted") data "unknown varying input accepted"
    rejectUse (lib.replace "admitted accepted" "admitted supports") data "cannot both share and vary"
    let aliasPlan := lib.replace "disputes denies" "disputes supports"
    let contract ← IO.FS.readFile (dir / "evidence.contract")
    let port := "input reports(Source,Issue) closed"
    let headers := port ++ "\ninput disputes(Source,Issue) closed\n"
    IO.FS.writeFile (dir / "evidence.contract") (headers ++ contract)
    let aliased ← load aliasPlan data
    let [(_,report)] ← get aliased.verify | throw (IO.userError "expected one contract")
    expect (report.passed && report.signatures == 4) "identical mapped signatures should coincide"
    IO.FS.writeFile (dir / "evidence.contract") (port ++ "\n" ++ headers ++ contract)
    rejectUse aliasPlan data "duplicate declaration in contract"
    IO.FS.writeFile (dir / "evidence.contract") (contract ++ "\ndefine leak()\nunder Leak if stage = @trial")
    rejectUse lib data "capture role stage"
    -- Adding a key cannot rescue an unbound role in the original source.
    for text in ["define p()\nunder E if stage = @trial", "define p()\nunder N if stage > 1",
        "define p() when q(stage)\nunder C if q(@trial)", "assume q(stage)"] do
      let b ← get (Text.read text)
      let .error msg := b.inContext [("stage","Stage")] | throw (IO.userError "context captured stage")
      expect (msg.contains "capture role stage") msg
  IO.println "context interfaces · shared evidence, literal entry points and library contracts"

private def parts : IO Unit := do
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

/-- Run the original book separately for every context. Extract its local
    input tables from the expanded run and compare all heads and witnesses. -/
private def checkContexts (original expanded : Book) (keys : List (List String))
    (shared : List String := []) : IO Nat := do
  let full ← get expanded.build
  let params := full.parameters (full.outputs.map Wire.cell)
  expect (params.length ≤ 16) "too many settings for context check"
  let mut checks := 0
  for bits in Decision.settings params do
    let world := fun p => Law.Options.base {} p || bits.contains p
    unless full.admissible.eval world do continue
    let actual := full.run world
    for key in keys do
      let extend := fun (a : Atom) => if shared.contains a.name then a else {a with args := key ++ a.args}
      let mut facts := #[]
      for i in original.inputs do
        let mut rows := [[]]
        for s in i.sorts do
          let some xs := original.domains.lookup s | throw (IO.userError "missing domain")
          rows := rows.flatMap fun args => xs.map fun x => args ++ [x]
        for args in rows do
          let a := Atom.mk i.name args
          facts := facts.push (a,Expr.lit (actual (.cell (extend a))))
      let one ← get ({original with evidence := facts.toList} : Book).build
      let old := one.run fun p => match p with
        | .provider gate subject => world (.provider (extend gate) (extend subject))
        | _ => world p
      for a in one.outputs do
        expect (old (.cell a) == actual (.cell (extend a))) s!"answer leaked across {key} for {a}"
      for g in one.grounds do
        expect (old (.ground g) == actual (.ground {g with head := extend g.head}))
          s!"changed grounds in {key} for {g.label}"
      checks := checks + 1
  return checks

private def contexts : IO Unit := do
  let gift := (← Compose.load "examples/contexts/gifts.parts").book
  let hearing := (← Compose.load "examples/contexts/hearings.parts").book
  let lex ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let g ← get (Text.read (← IO.FS.readFile "cases/il-gift/rules.law") lex)
  let h := (← Compose.load "cases/us-hearsay/assessment.parts").book
  let people := (gift.domains.lookup "Person").getD []
  let pairs := people.flatMap fun x => people.map fun y => [x,y]
  let ng ← checkContexts g gift pairs ["בלי_דין_מיוחד"]
  let nh ← checkContexts h hearing [["first"],["second"]]
  expect (ng == 48 && nh > 0) "empty slice comparison"
  let m ← get gift.build
  check m "הסכמה(Bo,Ari,מלגה)" "never"
  check m "completed(טבעת)" "?ari_to_noa"
  check m "handed_over(טבעת)" "always"
  check m "הקניה(Ari,Dan,טבעת)" "?ari_to_dan"
  check m "נגמרה(Ari,Dan,טבעת)" "never"
  check m "נמסר(Bo,Noa,טבעת)" "never"
  check m "due(Ari,Dan,טבעת,2)" "always"
  check m "דחה(Ari,Dan,טבעת)" "always"
  check m "דחה(Dan,Ari,טבעת)" "never"
  check m "דחה(Ari,Noa,טבעת)" "never"
  check m "רשאי_לחזור(Ari,Noa,מלגה)" "always"
  check m "כלפי_הנותן(Ari,Noa,ראשון)" "never"
  check m "כלפי_הנותן(Dan,Noa,ראשון)" "always"
  check m "כלפי_בן_משפחה(Ari,Noa,ראשון)" "always"
  check m "כלפי_בן_משפחה(Bo,Noa,ראשון)" "never"
  check m "כלפי_בן_משפחה(Ari,Bo,ראשון)" "never"
  check m "כלפי_בן_משפחה(Ari,Noa,שני)" "never"
  let cols := ["delivered.sender","delivered.receiver"]
  for dropped in [cols,[cols.head!],[cols.getLast!]] do
    let r ← get (Projection.check gift "completed" dropped)
    expect (r.records == 3 && r.difference.isSome) "missed the participant"
  let keep ← get (Projection.check gift "handed_over" cols)
  expect (keep.records == 3 && keep.summaries == 1 && keep.difference.isNone) "lost a handover"
  let request ← get (Projection.check hearing "instruct" ["timely_request.hearing"])
  let some d := request.difference | throw (IO.userError "lost the hearing")
  expect (d.summary == ["timely_request(warning)"] && d.question == "instruct(first, warning)" &&
    d.first.holds != d.second.holds) "bad hearing witness"
  let safe ← get (Projection.check hearing "hearsay" ["timely_request.1"])
  expect (safe.difference.isNone && safe.summaries == 4) "the request changed hearsay"
  expect (Projection.check hearing "outside" ["timely_request.typo"]).toOption.isNone "unknown role"
  let grammar ← IO.FS.readFile "views/grammar"
  let terms ← ["parties","delivery","order","brief-gifts"].mapM fun f => IO.FS.readFile ("views/" ++ f : String)
  for lang in ["en","he"] do
    let v ← get (Prose.vocabularyFrom lang grammar terms)
    let (page,blocks) ← get (v.inspect gift)
    let full ← get (Prose.vocabularyFrom lang grammar (terms.take 3))
    expect (page != (← get (full.publish gift))) "short wording had no effect"
    let ps := blocks.flatMap (·.parts)
    let some hand := ps.find? (·.code == "delivered(donor, donee, ד)") | throw (IO.userError "no handover")
    let inherited := ps.filter fun p => p.node.startsWith (hand.node ++ ".") && p.kind == "implicit"
    expect (inherited.map (·.slot) == [1,2] && inherited.all (·.target.contains ".head."))
      "implicit arguments lost their binders"
    let compact := {v with style := ← get (Prose.Style.select "compact")}
    let (reading,short) ← get (compact.inspect gift)
    discard <| get (Text.checkRecovery gift (← get (v.read reading)))
    let some branch := short.find? (fun b => b.parts.any (·.code == "5ג התנהגות מחפירה"))
      | throw (IO.userError "missing conduct ground")
    let some op := branch.parts.find? (·.kind == "or") | throw (IO.userError "lost disjunction")
    let edited := reading.replace (" " ++ op.text ++ " ") (" " ++ v.word "and" ++ " ")
    let amended ← get (v.read edited)
    check (← get amended.build) "רשאי_לחזור(Ari,Noa,מלגה)" "never"
    let rhs := branch.parts.filter (·.node.startsWith (op.node ++ ".r"))
    expect (rhs.any (fun p => p.change.any fun e => e.rules == ["headings","coordination"]) &&
      rhs.any (fun p => p.slot == 3 && p.antecedent == op.node ++ ".l.3") &&
      (rhs.filter (·.kind == "implicit")).map (·.slot) == [1,2,3]) "lost shared incident or parties"
    let testBook ← get (Text.read "type Person = Ada, Bo
type דבר = טבעת
input delivered(sender:Person,receiver:Person,item:דבר) closed
define completed(ד:דבר)
under Witness for donor:Person,donee:Person if delivered(donor,donee,ד)
define נמסר(donor:Person,donee:Person,ד:דבר)
under Reversed if delivered(donee,donor,ד)")
    let (_,explicit) ← get (v.inspect testBook)
    expect (!(explicit.flatMap (·.parts)).any (·.kind == "implicit")) "captured a witness or reversed pair"
  reject "type T = x\ninput r(a:T,a:T) closed" "duplicate role"
  let localBook ← get (Text.read "type T = x\ninput r(T) closed\nyes r(x)")
  expect (localBook.inContext [("who","T")]).toOption.isNone "silently copied evidence across contexts"
  IO.println s!"contexts · {ng} gift and {nh} hearing slices, projections and both readings"

private def inspectClaims : IO Unit := do
  let grammar ← IO.FS.readFile "views/grammar"
  let terms ← IO.FS.readFile "views/survivorship"
  let short := Examples.Survivorship.disputed
  let expanded ← Compose.load "examples/parts/survival.parts"
  let piece := fun (ps : List Prose.Piece) (node : String) => do
    let some p := ps.find? (·.node == node) | throw (IO.userError s!"missing {node}")
    pure p
  for lang in ["en","he"] do
    for (book,v,brief) in [(short,← get (Prose.vocabulary lang grammar terms),true),
        (expanded.book,← expanded.vocabulary lang grammar,false)] do
      let (_,blocks) ← get (v.inspect book)
      let ps := blocks.flatMap (·.parts)
      let fact ← piece ps "r0.c0.body.claim"
      let test ← piece ps "r0.c0.body"
      expect (fact.kind == "claim" && fact.code == "actually_survived(x, y)" &&
        test.code == "established(x, y)" && fact.target != test.target) "claim collapsed into test"
      let some info := fact.mention | throw (IO.userError "missing claim wording")
      expect (info.slots == [1,2] && info.meaning.contains (if lang == "en" then "died after" else "מת אחרי"))
        "missing meaning of survival"
      let some rev := ps.find? (·.code == "not established(y, x)") | throw (IO.userError "missing reversal")
      let reverse ← piece ps (rev.node ++ ".claim")
      expect (reverse.code == "actually_survived(y, x)" && reverse.target == fact.target)
        "negation or argument reversal escaped the surrounding test"
      if brief then
        expect (fact.target.isEmpty && test.target == "input.established") "invented a truth test"
      else
        let dest ← piece ps fact.target
        expect (dest.kind == "rule" && dest.code == fact.code) "claim did not lead to its truth rule"
        let some claim := ps.find? (·.code == "order_claim(i, x, y)") | throw (IO.userError "missing issue")
        let inner ← piece ps (claim.node ++ ".claim")
        expect (inner.code == fact.code && (inner.mention.map (·.slots)) == some [2,3])
          "issue name was included in the proposition"
  let wrong := terms.replace "claim actually_survived Person Person" "claim actually_survived Person Time"
  let v ← get (Prose.vocabulary "en" grammar wrong)
  expect (v.inspect short).toOption.isNone "claim accepted the wrong argument type"
  for bad in ["unknown $1 $2","actually_survived $1","actually_survived $1 $1"] do
    let changed := terms.replace "{actually_survived $1 $2}" ("{" ++ bad ++ "}")
    expect (Prose.vocabulary "en" grammar changed).toOption.isNone "malformed claim"
  IO.println "claims · separate truth and finding, both languages, negation, slots and signatures"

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
  let (permit,_) ← languages "inquiry"
  let book ← get (Text.read (← IO.FS.readFile "books/inquiry.law"))
  let (_,blocks) ← get (permit.inspect book)
  let pieces := blocks.flatMap (·.parts)
  let some view := pieces.find? (·.kind == "matching") | throw (IO.userError "missing report list")
  expect (view.code == "matching (district(), extract(d))") "report list included the decision"
  let reports := pieces.filter fun p => p.kind == "report" && p.node.startsWith (view.node ++ ".")
  expect (reports.map (·.code) == ["district()","extract(d)"]) "report scopes conflated"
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
      [("books/quorum.law","quorum"),("books/ledger.law","ledger"),
       ("books/inquiry.law","inquiry"),("books/review.law","review")] do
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
  let mixed ← get (Text.read "input eastern() open
define district()
  under Possible if across some record matching (eastern()) (eastern())
  under Local if across every (eastern()) matching (eastern()) (eastern())")
  let (en,he) ← languages "inquiry"
  for lang in [en,he] do
    get (Text.checkRecovery mixed (← get (lang.read (← get (lang.publish mixed)))))
  for (name,terms) in [("family","succession"),("grants","grants")] do
    let b := (← Compose.load ("examples/properties/" ++ name ++ ".parts")).book
    let (en,he) ← languages terms
    for lang in [en,he] do
      get (Text.checkRecovery b (← get (lang.read (← get (lang.publish b)))))
    let compact ← get (Text.write b)
    let (_,s) ← get (Text.transcribe compact {} gift)
    let (restored,_) ← get (Text.transcribe s gift {})
    get (Text.checkRecovery b restored)
  let quoted := "input x() closed\ndefine y()\nunder \"5(1)(c) for # if \"\"paid\"\"\" if x() # note"
  let (quotedBook,out) ← get (Text.transcribe quoted {} gift)
  let (back,src) ← get (Text.transcribe out gift {})
  get (Text.checkRecovery quotedBook back)
  expect (src == quoted) "quoted citation changed"
  let q ← get quotedBook.build
  expect (q.grounds.map Ground.label == ["5(1)(c) for # if \"paid\""]) "quoted label lost"
  reject (quoted ++ "\"\nunder \"unfinished if x()") "unterminated"
  let grammar ← IO.FS.readFile "views/grammar"
  let terms := (← IO.FS.readFile "views/ledger") ++ "\nrole j Item | item J | פריט ב"
  let sums ← get (Text.read "type Item = rent, fuel
type Amount = 2, 5
input owed(Item,Amount) closed
yes owed(rent,5)
define over()
under Same if sum a:Amount (owed(@rent,a)) = sum i:Item, j:Item, a:Amount (i = j and owed(i,a))")
  discard <| get (Text.write sums)
  for lang in ["en","he"] do
    let v ← get (Prose.vocabulary lang grammar terms)
    let recovered ← get (v.read (← get (v.publish sums)))
    get (Text.checkRecovery sums recovered)
    check (← get recovered.build) "over()" "always"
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
  let alt ← get (Text.read "type Seat = A, B
input present(Seat) open
define quorate()
  under \"Vote for and against\" if (1 + count s:Seat (present(s))) * (count s:Seat (present(s)) + 1) >= 4
define accounted()
  under Possible if across some (present(@A),present(@B)) (applies \"Vote for and against\" quorate())")
  let (_,heVotes) ← languages "quorum"
  for v in [both,{heVotes with values := [("A","א"),("B","ב")]}] do
    let (page,blocks) ← get (v.inspect alt)
    let link := (blocks.flatMap (·.parts)).find? (·.kind == "application")
    expect (link.map (·.target) == some "r0.c0.label") "clause reference lost its definition"
    let back ← get (v.read page)
    get (Text.checkRecovery alt back)
    check (← get back.build) "accounted()" "always"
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

private def libraries : IO Unit := do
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
  let grammar ← IO.FS.readFile "views/grammar"
  for file in ["council","participants","trustees","panels"] do
    let assembly ← Compose.load ("examples/decision/" ++ file ++ ".parts")
    expect ((← get assembly.verify).all (·.2.passed)) "library contract failed"
    for lang in ["en","he"] do
      let v ← assembly.vocabulary lang grammar
      discard <| get (v.publish assembly.book)
  IO.println "libraries · qualified bindings, nested syntax, independent switches, contracts and two languages"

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

private def duties : IO Unit := do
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
private def allocations : IO Unit := do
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

private def intervals : IO Unit := do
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

private def prepared : IO Unit := do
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

private def focused : IO Unit := do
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

private def amendments : IO Unit := do
  let head := Atom.mk "ok" []
  let src := "input p()\nvary p() = x\ndefine ok()\nunder Original if p()\n"
  let full ← get (parse src)
  let limited ← get (parse (src ++ "assume p()"))
  let excluded ← get (parse (src ++ "assume not p()"))
  let r ← get (Review.review full limited "ok")
  expect (r.alignment.shared == [.finding "x"] && r.alignment.beforeOnly.isEmpty &&
    r.alignment.afterOnly.isEmpty) "lost a shared finding after reducing the result"
  let independent ← get (parse (src.replace "= x" "= y"))
  let aligned ← get (Review.review full independent "ok")
  expect (aligned.alignment.shared.isEmpty && aligned.alignment.beforeOnly == [.finding "x"] &&
    aligned.alignment.afterOnly == [.finding "y"]) "unrelated findings aligned by position"
  let [different] := aligned.results | throw (IO.userError "no aligned result")
  expect (different.witness.isSome && different.disagreement.eval (· == .finding "x"))
    "different findings compared as one"
  let withRole := fun role => Text.read ("type T = a\ndefine ok(" ++ role ++
    ":T)\nunder Result if " ++ role ++ " = " ++ role)
  let donor ← get (withRole "donor")
  let donee ← get (withRole "donee")
  expect (Review.ofBooks {book := donor} {book := donee} "ok").toOption.isNone
    "different role signatures compared as one output"
  expect (r.domains.lost.render == "¬?x" && r.domains.gained.render == "never") "record loss"
  expect (r.lostWitness.any (fun w => w.settings == [(.finding "x",false)] &&
    w.outcomes == [(head,false)]) && r.gainedWitness.isNone) "missing or invalid lost record"
  let [row] := r.results | throw (IO.userError "missing common target")
  expect (row.witness.isNone && row.grounds.isEmpty && row.after.render == "always") "false disagreement"
  let empty ← get (Review.review limited excluded "ok")
  expect (empty.domains.common.render == "never" && empty.domains.gained.render == "¬?x" &&
    empty.domains.lost.render == "?x") "disjoint domains"
  expect (empty.lostWitness.any (·.outcomes == [(head,true)]) &&
    empty.gainedWitness.any (·.outcomes == [(head,false)])) "disjoint replay"
  expect (limited.distinguish excluded head).toOption.isNone "reported disjoint agreement"
  let renamed ← get (parse (src.replace "Original" "Replacement"))
  let [same] := (← get (Review.review full renamed "ok")).results | throw (IO.userError "no review")
  expect (same.witness.isNone && same.grounds.length == 2 &&
    same.grounds.all (fun (g,c) => c.disagreement.render == "?x" && c.witness.any (fun w =>
      w.before == (g.label == "Original") && w.before != w.after &&
      w.settings == [(.finding "x",true)]))) "ground-only amendment"
  let roster := fun members => parse ("type T = " ++ members ++
    "\ndefine allowed(t:T)\nunder Ordinary if t = t")
  let diff ← get (Review.review (← get (roster "a,b")) (← get (roster "b,c")) "allowed")
  expect (diff.removed == [⟨"allowed",["a"]⟩] && diff.added == [⟨"allowed",["c"]⟩] &&
    diff.results.map (·.target) == [⟨"allowed",["b"]⟩]) "roster change became a verdict"
  let dispatch ← load "dispatch"
  for options in [Law.Options.mk [] [] ["west"] [], {someOf := ["west"]}] do
    let answer ← get (dispatch.answer ⟨"deliver",["West"]⟩ options)
    expect (!answer.free.contains (.finding "west")) "leaked quantified finding"
    for on in Decision.settings answer.free do
      let both := on.contains (.finding "north") && on.contains (.finding "east")
      expect (answer.domain.eval on.contains != both) "wrong projected domain"
      unless both do expect (answer.condition.eval on.contains == on.isEmpty) "wrong projected answer"
  IO.println "amendments · domains, quantifiers, changed reasons, roster and disjoint comparisons"

private def readingStyles : IO Unit := do
  let grammar ← IO.FS.readFile "views/grammar"
  let terms := "language | en | he
role x Person | the sender | השולח
role y Person | the recipient | המקבל
first | $1 signed | $1 חתם
second | $2 addressed $1 | $1 קיבל פנייה מאת $2
!second | $2 did not address $1 | $1 לא קיבל פנייה מאת $2
subject first | 1 | 1
subject second | 2 | 1
out | $1 gave notice to $2 | $1 הודיע ל־$2"
  let b ← get (Text.read "type Person = Ada, Bo
input first(Person) closed
input second(Person,Person) closed
define out(x:Person,y:Person)
under Same if first(x) and second(y,x)
under Other if first(x) and second(x,y)
under Negative if first(x) and not second(y,x)
under Disjunction if first(x) or second(y,x)
under Reversed if first(x) or second(x,y)
under Mixed if first(y) and first(x) or second(y,x)
under Denial if not first(x) or second(y,x)")
  for lang in ["en","he"] do
    let rows ← get (Prose.locatedColumn lang "sample" terms)
    let v ← get (Prose.fromColumns lang grammar rows)
    let compact := {v with style := ← get (Prose.Style.select "compact")}
    let (page,blocks) ← get (compact.inspect b)
    expect ((← get (v.variants b blocks)).length == 8) "missing reading style"
    let pieces := blocks.flatMap (·.parts)
    let [omitted,alternative] := pieces.filter (·.kind == "implicit") | throw (IO.userError "incorrect subject elision")
    let (clause,slot) := if lang == "en" then ("c0",2) else ("c1",1)
    expect (omitted.slot == slot && omitted.antecedent == s!"r0.{clause}.body.l.1" &&
      omitted.target == "r0.head.1" && omitted.node == s!"r0.{clause}.body.r.{slot}") "lost subject"
    let branch := if lang == "en" then "c3" else "c4"
    expect (alternative.node == s!"r0.{branch}.body.r.{slot}" &&
      alternative.antecedent == s!"r0.{branch}.body.l.1" && alternative.target == "r0.head.1")
      "disjunction mixed subjects or crossed a compound branch"
    expect (pieces.any fun p => p.change.any fun e =>
      e.rules == ["coordination"] && e.keys.contains "subject second" && e.expanded.contains "‹")
      "missing wording source"
    let explicit := {v with style := ← get (Prose.Style.select "explicit")}
    let long ← get (explicit.publish b)
    expect (long != page && long.contains (v.word "neg")) "no explicit negative"
    discard <| get (Text.checkRecovery b (← get (explicit.read page)))
    discard <| get (Text.checkRecovery b (← get (compact.read long)))
    expect ((v.sources.lookup "subject second").map Prose.EntrySource.line == some 8) "lost dictionary line"
  let ambiguous ← get (Prose.vocabulary "en" grammar (terms ++ "\nother | addressed $1 | אחר $1"))
  let reading := {ambiguous with style := ← get (Prose.Style.select "compact")}
  let .error message := reading.publish b | throw (IO.userError "published ambiguous ellipsis")
  expect (message.contains "ambiguous phrase") message
  expect (Prose.Style.select "headings,unknown").toOption.isNone "unknown style accepted"
  expect (Prose.vocabulary "en" grammar (terms.replace "2 | 1" "1 | 1")).toOption.isNone
    "noninitial subject accepted"
  expect (Prose.vocabulary "en" grammar (terms ++ "\nshort second x | $1 spoke | $1 דיבר")).toOption.isSome
    "rejected a short form preserving the subject"
  expect (Prose.vocabulary "he" grammar (terms ++ "\nshort second x | $1 spoke | $1 דיבר")).toOption.isNone
    "a heading hid the licensed subject"
  IO.println "styles · per-language subjects, clause boundaries, all eight selections, sources and ambiguity"

private def evidenceAudit : IO Unit := do
  let g := (← Compose.load "examples/parts/gift.parts").book
  let target ← get (Text.atom "דחה(טבעת)")
  let reply ← get (Text.atom "response(Noa,Ari,טבעת,reject,3)")
  let due ← get (Text.atom "reasonable(טבעת,1,3)")
  let a ← get (Evidence.audit g (some target.name))
  let some replies := a.tables.find? (·.name == "response") | throw (IO.userError "missing replies")
  expect (replies.omitted == 160 && replies.yes == 1 && replies.varying == 1 &&
    a.boundaries.any (·.kind == "every")) "omission count or assumption"
  for change in [[reply],[due],[reply,due]] do
    let r ← get (Evidence.reopen g target change)
    let [x] := r.results | throw (IO.userError "no comparison")
    expect (x.witness.isSome == (change.length == 2)) "joint default dependence"
  let disputed ← get (Text.atom "reasonable(טבעת,1,2)")
  expect (Evidence.reopen g target [disputed]).toOption.isNone "silently split a finding"
  let record ← get (Text.read "type T = a,b,c
input i(T) closed
no i(a)
yes i(b)
define out()
under Scope if every t:T (not i(t))")
  let [t] := (← get (Evidence.audit record)).tables | throw (IO.userError "missing inventory")
  expect (t.examples == ["i(c)"] && t.no == 1 && t.yes == 1) "explicit no confused with omission"
  let incomplete := {record with inputs := record.inputs.map fun i => {i with mode := .required}}
  discard <| get (Evidence.audit incomplete)
  expect (Evidence.reopen incomplete ⟨"out",[]⟩ [⟨"i",["c"]⟩]).toOption.isNone
    "reopening accepted a missing required input"
  let modal ← get (Text.read "input p() closed
define possible()
under May if across some record (p())")
  let r ← get (Evidence.reopen modal ⟨"possible",[]⟩ [⟨"p",[]⟩])
  let [row] := r.results | throw (IO.userError "no modal comparison")
  expect (row.disagreement.render == "always") "reopening changed only the current value"
  IO.println "evidence · explicit and default negatives, joint reconsideration, required inputs and alternatives"

private def readingCatalogues : IO Unit := do
  let loadPart := fun name => Compose.load ("examples/parts/" ++ name ++ ".parts")
  let sentencing ← Compose.load "examples/properties/sentencing.parts"
  let r ← get (Readings.compare [sentencing] ⟨"floor_reversal",["attempt"]⟩)
  expect (r.disagreement.render == "always" && r.every.render == "never" &&
    r.any.render == "always" && r.fixed.isEmpty) "competing minimum readings"
  let overtime ← loadPart "readings"
  let dairy ← loadPart "broad"
  let drivers ← loadPart "drivers"
  let exempt ← get (Readings.compare [overtime] ⟨"exempt",["driver"]⟩)
  let inside ← get (Readings.compare [overtime] ⟨"protected",["driver"]⟩)
  let settled ← get (Readings.compare [dairy,drivers] ⟨"protected",["driver"]⟩)
  expect (exempt.disagreement.render == "always" && inside.every.render == "always" &&
    settled.disagreement.render == "always") "filtering changed an internal across"
  let strict ← loadPart "survival"
  let relaxed ← loadPart "alternative"
  let target := Atom.mk "survived" ["wife","husband"]
  let proof ← get (Readings.compare [strict,relaxed] target)
  expect (proof.disagreement.render == "?letter_admitted" && proof.any.render == "?letter_admitted" &&
    proof.witness.any (fun w => w.fixed.lookup (.finding "letter_admitted") == some true &&
      w.yes == [("proof-standard","unopposed")] && w.no == [("proof-standard","any")]))
    "two proof standards did not share the evidence"
  let changed := {relaxed.book with evidence := relaxed.book.evidence.map fun (a,e) =>
    (a,if a.name == "admitted" then .lit true else e)}
  bad (Readings.compare [strict,{relaxed with book := changed}] target) "evidence changed"
  bad (Readings.compare [strict,strict] target) "overlapping reading profiles"
  bad (Readings.compare [strict,drivers] target) "different passages"
  let [overtimeTopic] := dairy.readings | throw (IO.userError "expected the distribution issue")
  let reversed ← get (Readings.attach [] dairy.book overtimeTopic.issue
    ["by","distribution_separate()","drivers","dairy"])
  bad (Readings.compare [dairy,{dairy with readings := reversed}] ⟨"exempt",["driver"]⟩)
    "different selector meanings"
  bad (Readings.compare [strict] target ["typo"]) "unknown issue"
  let some topic := sentencing.readings.head? | throw (IO.userError "missing reading catalogue")
  let bind := ["by","use_completed()","completed","attempt"]
  bad (Readings.attach [] sentencing.book topic.issue ["by","use_completed()","attempt","attempt"])
    "once each"
  bad (Readings.attach [topic] sentencing.book topic.issue bind) "duplicate issue"
  bad (Readings.attach [] sentencing.book topic.issue ["by","wrong()","completed","attempt"]) "missing reading input"
  let issue := topic.issue
  let stale := {issue with choices := issue.choices.map fun c => {c with grounds := ["Absent"]}}
  bad (Readings.attach [] sentencing.book stale bind) "unknown ground"
  let malformed := {issue with choices := issue.choices.map fun c => {c with byWhom := ""}}
  bad (Readings.attach [] sentencing.book malformed bind) "incomplete attribution"
  let alias ← get (Text.read "input use_completed()\ninput fact()\nvary use_completed() = x\nvary fact() = not x")
  bad (Readings.attach [] alias issue bind) "also controls another input"
  -- A three-way interpretation, applicability and a fact. Compatibility
  -- comes solely from ordinary assumptions. No catalogue adds a rule.
  let b ← get (Text.read "type Meaning = low, middle, high
input selected(Meaning)
input covered()
input paid()
vary selected(low) = lo
vary selected(middle) = mid
vary selected(high) = hi
vary covered() = not excluded
vary paid() = p
assume count m:Meaning (selected(m)) = 1
assume not selected(@high) or covered()
assume covered() or paid()
define ok()
  under Benefit if paid() or selected(@high)")
  let choice := fun name => Readings.Choice.mk name name "author" "example" "reason" "note" none []
  let rule := {issue with id := "test", choices := ["low","middle","high"].map choice}
  let scope := {rule with id := "scope", kind := "applicability", choices := ["in","out"].map choice}
  let ts ← get (Readings.attach [] b rule ["by","selected"])
  let both ← get (Readings.attach ts b scope ["by","covered()","in","out"])
  let book : Compose.Assembly := {book := b,readings := both}
  let report ← get (Readings.compare [book] ⟨"ok",[]⟩)
  expect (report.outcomes.length == 3 && report.varying == ["test"] &&
    report.fixed.contains (.finding "excluded")) "applicability should stay fixed by default"
  for excluded in [false,true] do
    for paid in [false,true] do
      let w := fun p => if p == .finding "excluded" then excluded else paid
      expect (report.domain.eval w == (!excluded || paid) &&
        report.any.eval w == (!excluded || paid) && report.every.eval w == paid &&
        report.disagreement.eval w == (!excluded && !paid))
        "reading comparison outside its projected domain"
  let joint ← get (Readings.compare [book] ⟨"ok",[]⟩ ["test","scope"])
  expect (joint.outcomes.length == 6 && joint.outcomes.any (fun c =>
    c.profile == [("test","high"),("scope","out")] && c.domain.render == "never") &&
    joint.disagreement.render == "¬?p" && joint.fixed == [.finding "p"]) "incompatible readings"
  bad (Readings.attach [] {b with assumptions := []} rule ["by","selected"]) "count = 1"
  IO.println "readings · attribution, shared facts, admissibility, three-way choice and fixed editions"

private def emission : IO Unit := do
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

def main : IO Unit := do
  Tests.Quantity.check
  Tests.Schedule.run
  emission
  readingCatalogues
  readingStyles
  evidenceAudit
  focused
  prepared
  intervals
  amendments
  libraries
  duties
  allocations
  typedBooks
  agreement
  assumptions
  alternatives
  records
  inspection
  inspectClaims
  contexts
  contextInterfaces
  statutes
  parts
  periods
  publication
  validation
  conditions
  arithmetic
  recursion
  choices
  inquiry
  comparisons
  jointRecords
  circuits
