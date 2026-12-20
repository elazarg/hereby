import Tests.Support
import Law.Choice
import Law.Compose

/-! Questions over alternatives, observable records and available actions. -/
namespace Tests.Decisions

open Law
open Tests.Support

def assumptions : IO Unit := do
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

def alternatives : IO Unit := do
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

def choices : IO Unit := do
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

def inquiry : IO Unit := do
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

def comparisons : IO Unit := do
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

end Tests.Decisions
