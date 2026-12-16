import Law.AuditReport

/-! Evaluate the same compiled layers with and without the index. Ground
    order, duplicate grounds and bindings are observable in a book. -/
open Law.Book Law.Rel Law.Draft

private def get (x : Except String α) : IO α := do
  match x with
  | .error msg => throw (IO.userError msg)
  | .ok a => pure a

private def expect (b : Bool) (msg : String) : IO Unit :=
  unless b do throw (IO.userError msg)

private def sameAnswer (a b : Except String Bool) : Bool :=
  match a,b with
  | .ok x,.ok y => x == y
  | .error x,.error y => x == y
  | _,_ => false

private def rawLookup : IO Unit := do
  let p : Program := { roles := [("x","things")], inputs := [⟨"open",["x"]⟩,⟨"complete",["x"]⟩],
                       outputs := [], rules := [] }
  let r : Record := { frame := {domains := [("things",["b","a","c"])]}, closed := ["complete"],
                      fixed := [(⟨"open",["b"]⟩,true),(⟨"open",["c"]⟩,false),(⟨"complete",["a"]⟩,true)] }
  let some s := Law.Indexed.inputs p r | throw (IO.userError "index rejected signed record")
  for name in ["open","complete","unknown"] do
    for args in [[],["a"],["b"],["c"],["outside"],["a","b"]] do
      let a := Atom.mk name args
      expect (sameAnswer (s.lookup a) (r.lookup [] a)) s!"lookup mismatch on {a.text}"
  IO.println "18 raw lookups · explicit signs, open and closed gaps, malformed and undeclared calls"

private def scheduling : IO Unit := do
  -- Same arguments on different predicates catch an index keyed by arguments alone.
  let a := Atom.mk "one" ["x"]
  let b := Atom.mk "two" ["x"]
  let make := fun (label : String) (head : Atom) (needs : List Atom) =>
    (⟨⟨label,[],head⟩,needs,head⟩ : Law.Induction.Instance)
  let seed := make "seed A" a []
  let choices := [seed,make "seed B" b [],make "from A" b [a],make "from B" a [b],make "self" a [a]]
  for mask in [:3125] do
    let rules := (List.range 5).map fun i => choices.getD ((mask / (5^i)) % 5) seed
    expect (Law.Indexed.Queue.close rules == some (Law.Induction.close rules)) s!"schedule {mask}"
  expect (Law.Indexed.Queue.close [] == some []) "empty queue"
  expect (Law.Indexed.Queue.close [make "both" a [a,b]] == none) "accepted two premises"
  IO.println "3,125 recursive schedules · repeated grounds, competing seeds, early wakeups and cycles"

/-- Deliberately omit prerequisites from low-level requests. A negative
    premise must never turn an omitted cell into an absence. Split the
    plan in two to exercise the continuation passed between consumers. -/
private def partialSelections : IO Unit := do
  let raw := r#"Roles
  "x" from "points"
  "y" from "points"

Findings
  fixed "edge" for "x", "y"

In each reading
  "link" for "x", "y"
    under "Copy" if "edge"
    under "Second witness" if "edge" and "x" equals "y"
  "present" for "x"
    under "Positive" if "link" using "x" as "y"
  "missing" for "x"
    under "Negative" if not "link" using "x" as "y"
  "fork" for "x"
    under "Count" if at least 2 distinct "y" in "link"

Evidence
Domain "points" contains "b", "a"
Complete "edge""#
  let p := (← get (Surface.read raw)).plan
  let first := {p.first with stages := p.first.stages.take 1}
  let rest := {p.first with stages := p.first.stages.drop 1}
  let cells := [Atom.mk "link" ["a","a"],⟨"link",["a","b"]⟩,
                ⟨"present",["a"]⟩,⟨"missing",["a"]⟩,⟨"fork",["a"]⟩]
  let mut accepted := 0
  for graph in [:16] do
    let pairs := [["a","a"],["a","b"],["b","a"],["b","b"]]
    let fixed := pairs.zipIdx.filterMap fun (pair,i) =>
      if graph.testBit i then some (Atom.mk "edge" pair,true) else none
    let r := {p.base with fixed}
    let full ← get (p.first.run r.frame (r.lookup []))
    for mask in [:32] do
      let requested := cells.zipIdx.filterMap fun (a,i) => if mask.testBit i then some a else none
      let d := Law.Layers.Selection.only (requested ++ requested)
      let closed := (!(mask.testBit 2 || mask.testBit 3) || mask.testBit 0) &&
        (!mask.testBit 4 || (mask.testBit 0 && mask.testBit 1))
      let ctx := Law.Indexed.Context.start p.program r (some d)
      let (prior,next) ← get (ctx.run first)
      let selected := fun h : Hit => requested.contains h.conclusion
      match next.run rest with
      | .ok (later,final) =>
        accepted := accepted + 1
        expect (closed && prior ++ later == full.filter selected) s!"partial trace {graph}/{mask}"
        for a in cells do
          match final.lookup a with
          | .ok b => expect (requested.contains a && b == full.any (·.conclusion == a)) "wrong cell"
          | .error e => expect (!requested.contains a && e.contains "outside selection") e
      | .error e => expect (!closed && e.contains "outside selection") s!"unexpected refusal {graph}/{mask} {e}"
  expect (accepted == 224) s!"closed selections {accepted}"
  IO.println "512 partial requests · exact ordered grounds and explicit refusals for missed dependencies"

private def networks := r#"Roles
  "start" from "places"
  "mid" from "places"
  "end" from "places"

Findings
  varying "edge" for "start", "end"

In each reading
  "path" for "start", "end"
    under "Extend" for some "mid"
      if "path" using "mid" as "end" and "edge" using "mid" as "start"
    under "Direct" if "edge"
    under "Another reason" if "edge" and "start" differs from "end"
  "cycle" for "start"
    under "Return" if "path" using "start" as "end"
  "branching" for "start"
    under "Several destinations" if at least 2 distinct "end" in "path"

Evidence
Domain "places" contains "c", "a", "b""#

private def graphs : IO Unit := do
  let mut lines := #[networks]
  let cities := ["a","b","c"]
  for mask in [:512] do
    let mut entries := #["Reading " ++ quote (toString mask)]
    for (x,i) in cities.zipIdx do
      for (y,j) in cities.zipIdx do
        let sign := if mask.testBit (i*3+j) then "Yes " else "No "
        entries := entries.push (sign ++ (Atom.mk "edge" [x,y]).text)
    lines := lines.push (String.intercalate "\n" entries.toList)
  let d ← get (Surface.read (String.intercalate "\n\n" lines.toList))
  let p := d.plan
  for (row,i) in p.rows.zipIdx do
    let r := {p.base with fixed := row.facts}
    let expected ← get (p.first.run r.frame (r.lookup []))
    let some actual := Law.Indexed.run? p.first r | throw (IO.userError s!"fallback at graph {i}")
    expect (actual == expected) s!"trace mismatch on graph {i}"
    let (trace,next) ← get ((Law.Indexed.Context.start p.program r).run p.first)
    expect (trace == expected) s!"production trace on graph {i}"
    for x in cities do
      for y in cities do
        let edge := Atom.mk "edge" [x,y]
        expect (sameAnswer (next.lookup edge) (r.lookup [] edge)) "lost input"
        let path := Atom.mk "path" [x,y]
        expect ((← get (next.lookup path)) == expected.any (·.conclusion == path)) "path publication"
      for name in ["cycle","branching"] do
        let a := Atom.mk name [x]
        expect ((← get (next.lookup a)) == expected.any (·.conclusion == a)) s!"publication of {name}"
    let incomplete := {r with fixed := r.fixed.tail}
    expect (Law.Indexed.run? p.first incomplete |>.isNone) "index inferred a missing cell"
    let .error msg := p.initial incomplete | throw (IO.userError "missing edge silently accepted")
    expect (msg.contains "no finding") msg
  IO.println "512 recursive graphs · exact grounds, cyclic paths, repeated roles, open tables and 512 missing cells"

private def ring : IO Unit := do
  let n := 96
  let stations := (List.range n).map fun i => s!"s{i}"
  let edges := (List.range n).map fun i =>
    "Yes " ++ (Atom.mk "edge" [s!"s{i}",s!"s{(i+1)%n}"]).text
  let header := (networks.splitOn "Evidence").headD ""
  let d ← get (Surface.read (header ++ "Evidence\nDomain \"places\" contains " ++
    String.intercalate ", " (stations.map quote) ++ "\nComplete \"edge\"\n\nReading \"ring\"\n" ++
    String.intercalate "\n" edges))
  let [row] := d.plan.rows | throw (IO.userError "ring reading")
  let some hits := Law.Indexed.run? d.plan.first {d.plan.base with fixed := row.facts}
    | throw (IO.userError "ring fallback")
  for (name,count) in [("path",n*n+2*n),("cycle",n),("branching",n)] do
    expect (hits.countP (·.conclusion.name == name) == count) name
  let mut pairs : Std.HashSet Names := {}
  for h in hits do
    if h.conclusion.name == "path" then pairs := pairs.insert h.conclusion.args
  for a in stations do
    for b in stations do
      expect (pairs.contains [a,b]) s!"missing path from {a} to {b}"
  IO.println "96 stations · all ordered pairs reachable, including returns, with both direct grounds"

private def relay : IO Unit := do
  let raw ← IO.FS.readFile "experiments/engine/relay.book"
  let d ← get (Surface.read raw)
  let cut := some (Cutoff.mk 3 3)
  let trace ← get (d.run cut)
  let pending ← get (d.run (some ⟨2,2⟩))
  expect (pending.reports.all (·.results.isNone) && pending.outcomes.isNone) "premature results"
  for lang in [Surface.Language.en,.he] do
    for page in [← get (Surface.print d lang),← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (copy.source == d.source && (← get (copy.run cut)) == trace) "relay round trip"
  for row in d.plan.rows, report in trace.reports do
    let r := {d.plan.base with fixed := d.plan.base.fixed ++ row.facts}
    let some hits := Law.Indexed.run? d.plan.first r | throw (IO.userError "relay fallback")
    expect (hits == (← get (d.plan.first.run r.frame (r.lookup [])))) "relay reference"
    let some settled := report.results | throw (IO.userError "relay pending")
    let names := settled.map (·.conclusion.name)
    expect (names.contains "itinerary" && !names.contains "delivery" &&
      !names.contains "raw receipt exists") "wrong register exports"
  for (name,parcel,expected) in ([
      ("retry","P",[.yes,.no,.yes]), ("retry","Q",[.no,.no,.yes]),
      ("quarantine","S",[.no,.unresolved,.no]), ("always damaged","R",[.yes]),
      ("always damaged","S",[.unresolved])] : List (String × String × List Verdict)) do
    let answers ← get (d.query ⟨name,[parcel]⟩ cut)
    let vs := answers.map (·.2.verdict)
    expect (vs == expected) s!"{name} {parcel} {repr vs}"
  let reject := fun (before after fragment : String) => do
    let .error msg := Surface.read (raw.replace before after)
      | throw (IO.userError ("accepted " ++ after))
    expect (msg.contains fragment) msg
  reject "if \"ready\" and \"overdue\"" "if \"raw receipt exists\" and \"overdue\"" "unavailable"
  reject "every reading supports \"itinerary\"" "every reading supports \"raw receipt exists\"" "per-reading result"
  reject "    only when \"reviewed\"\n    under \"Failed inspection\"" "    under \"Failed inspection\"" "requires positive coverage"
  reject "every reading supports \"reviewed\" and " "" "requires positive coverage"
  let bogus := (raw.replace "\n\nRegister" r#"
  "every station" for "from"
    under "Enumerate" if "from" equals "from"

Register"#).replace "After the register" r#"After the register
  "invented" for "parcel"
    under "Invent" for some "from" if "reviewed" and "every station""#
  let .error msg := Surface.read bogus | throw (IO.userError "invented witness")
  expect (msg.contains "positive evidence") msg
  -- The two alternatives evidence different positions. When the caller
  -- binds them to one role, both supply that same hidden witness.
  let merged := (raw.replace "\n\nRegister" r#"
  "at least one qualified" for "parcel", "courier", "backup"
    under "First qualifies" if "candidate" and "backup" equals "backup"
    under "Second qualifies" if "candidate" using "backup" as "courier" and "courier" equals "courier"

Register"#).replace "After the register" r#"After the register
  "staffed" for "parcel"
    under "Same worker" for some "courier" if "at least one qualified" using "courier" as "backup""#
  let staffed ← get ((Surface.read merged).bind (·.run cut))
  for row in staffed.reports do
    let some hits := row.results | throw (IO.userError "staffing pending")
    let parcels := fun name => ((hits.filter (·.conclusion.name == name)).map
      (·.conclusion.args.headD "")).eraseDups.mergeSort
    expect (parcels "staffed" == parcels "candidate") "merged positions lost a witness"
  let separate := merged.replace "for some \"courier\" if \"at least one qualified\" using \"courier\" as \"backup\""
    "for some \"courier\", \"backup\" if \"at least one qualified\""
  let .error msg := Surface.read separate | throw (IO.userError "independent roles assumed merged")
  expect (msg.contains "positive evidence") msg
  -- A ban introduced after settlement can oppose an earlier permission.
  -- A pair already reported before settlement must not be reported twice.
  let norms := (raw.replace "\n\nRegister" r#"
  "courier" may "ship" concerning "parcel"
    under "Permit" if "candidate"
  "courier" may "sort" concerning "parcel"
    under "Sorting permit" if "candidate"
  "courier" must not "sort" concerning "parcel"
    under "Sorting ban" if "candidate"

Register"#).replace "After the register" r#"After the register
  "courier" must not "ship" concerning "parcel"
    under "Pause" for some "start", "deadline" if "candidate" and "overdue""#
  let amended ← get (Surface.read norms)
  let audit ← get (amended.conflicts cut)
  for row in audit do
    if row.reading.isNone then continue
    let some pairs := row.clashes | throw (IO.userError "missing settled conflicts")
    let verb := if row.beforeRegister then "sort" else "ship"
    expect (!pairs.isEmpty && pairs.all (·.positive.verb == verb)) "wrong stage for conflict"
  IO.println "Relay · three readings, six round trips, register exports, witness and coverage checks"

/-- All equality patterns on three slots. Determine the required rows by
    grounding, without using the planner's compatibility test or width. -/
private def signedTriples : IO Unit := do
  let values := ["b","a"]
  let slots := ["x","y","z"]
  let p : Program := { roles := slots.map (·,"points"), inputs := [⟨"edge",slots⟩],
                       outputs := [], rules := [] }
  let f : Frame := { domains := [("points",values)] }
  let triples := values.flatMap fun x => values.flatMap fun y => values.map fun z => [x,y,z]
  for args in [slots,["x","x","y"],["x","y","x"],["x","y","y"],["x","x","x"]] do
    let call : Atom := ⟨"edge",args⟩
    let envs := product (slots.map (·,values))
    let rows ← get (envs.mapM fun env => ground env call)
    for mask in [:256] do
      let supplied := triples.zipIdx.filterMap fun (t,i) => if mask.testBit i then some t else none
      let complete := rows.all fun a => supplied.contains a.args
      for yes in [false,true] do
        let store := ({} : Law.Indexed.Store).add call.name
          (if yes then supplied else []) (some (Std.HashSet.ofList supplied))
        expect (store.covers p f call == complete) s!"coverage of {args} at {mask}"
        if complete then
          for sign in [true,false] do
            let r : Rule := ⟨"test",[.ask sign call],⟨"found",args.eraseDups⟩⟩
            let some out := Law.Indexed.candidates p f store.tables r
              | throw (IO.userError "planner refused a covered call")
            let full ← get (Law.Rel.bind p f r)
            let run := r.evaluate p f (viewed p f store.lookup) #[]
            let expected ← get (run full)
            let actual ← get (run out)
            expect (actual == expected && actual.size == if sign == yes then full.length else 0)
              s!"grounded trace of {args} at {mask}"
  IO.println "2,560 signed tables · all ternary role patterns, both signs and ordered clause traces"

/-- Each of the four cells can be absent, explicitly No or explicitly Yes.
    Insist on the index for every successful run, and compare the original
    error when eager evaluation encounters a missing cell or time. -/
private def footprints : IO Unit := do
  let base := r#"Roles
  "x" from "points"
  "y" from "points"

Findings
  fixed "edge" for "x", "y"
  fixed "empty" for "x"

In each reading
  "blocked" for "x"
    under "Blocked" if "empty" and "edge" using "x" as "y"
  "loop" for "x"
    under "Present" if "edge" using "x" as "y"
  "missing" for "x"
    under "Absent" if not "edge" using "x" as "y"

Evidence
Domain "points" contains "b", "a"
At 1 in "points" place "a"
At 2 in "points" place "b"
Complete "empty""#
  let view := base.replace "\n\nIn each reading" "\nIn \"edge\" keep earliest \"y\" per \"x\"\n\nIn each reading"
  let tied := view.replace "At 2" "At 1"
  let undated := view.replace "At 2 in \"points\" place \"b\"\n" ""
  let mixed := base.replace "under \"Absent\" if not \"edge\" using \"x\" as \"y\""
    "under \"Absent\" if exactly 0 distinct \"y\" in \"edge\""
  for (raw,count) in [(base,36),(view,25),(tied,25),(undated,12),(mixed,16)] do
    let p := (← get (Surface.read raw)).plan
    let mut ok := 0
    for mask in [:81] do
      let mut fixed := []
      for (pair,i) in [["a","a"],["a","b"],["b","a"],["b","b"]].zipIdx do
        let cell := mask / (3^i) % 3
        if cell != 0 then fixed := (Atom.mk "edge" pair,cell == 2) :: fixed
      let r := {p.base with fixed}
      let indexed := Law.Indexed.run? p.first r
      match p.first.run r.frame (r.lookup []) with
      | .ok hits =>
        ok := ok + 1
        expect (indexed == some hits) s!"wrong trace or fallback at {mask}"
      | .error e =>
        expect indexed.isNone s!"masked {e}"
        let .error msg := p.initial r | throw (IO.userError "incomplete read accepted")
        expect (msg == e) s!"changed first error {e}"
    expect (ok == count) s!"footprint expected {count} successes, got {ok}"
  IO.println "405 partial records · positive, negative, earliest, ties, missing clocks and counted columns"

/-- A sparse first test must not hide malformed data in any later
    guard, including the zero-weight cells of a total. -/
private def guardChecks : IO Unit := do
  let enabled : Atom := ⟨"enabled",["day"]⟩
  let blocked : Atom := ⟨"blocked",["day"]⟩
  let count : Atom := ⟨"counted",["day","slot"]⟩
  let amounts : Atom := ⟨"paid",["day","weight","slot"]⟩
  let result : Atom := ⟨"eligible",["event","prior","n"]⟩
  let guards : List Guard := [
    .ask true ⟨enabled.name,["event"]⟩, .ask false ⟨blocked.name,["event"]⟩,
    .same false "event" "prior", .literal "n" "1",
    .before true "prior" "event", .within 1 "event" "prior",
    .numeric ⟨[.role 2 "n"],.above,[.amount 1 "numbers"]⟩,
    .aggregate (.count .equal 0 "slot") ⟨count.name,["event","slot"]⟩,
    .aggregate (.total [.role 1 "n"] .atLeast "weight" "slot")
      ⟨amounts.name,["event","weight","slot"]⟩]
  let p : Program := {
    roles := [("day","days"),("event","days"),("prior","days"),("n","numbers"),
      ("weight","numbers"),("slot","slots")]
    inputs := [enabled,blocked,count,amounts], outputs := [result], policy := some .sorts
    rules := [⟨"check",guards,result⟩] }
  let plan ← get (Law.Layers.check .sorts p)
  let frame : Frame := {
    domains := [("days",["B","A"]),("numbers",["0","1"]),("slots",["p","q"])]
    times := [(("days","A"),1),(("days","B"),2)] }
  let rows := ["B","A"].flatMap fun d => ["0","1"].flatMap fun w =>
    ["p","q"].map fun k => Atom.mk "paid" [d,w,k]
  let base : Record := {frame, closed := ["enabled","blocked","counted"]}
  let check := fun (r : Record) (expected : Option Nat) => do
    let indexed := Law.Indexed.run? plan r
    match plan.run r.frame (r.lookup []) with
    | .ok hits =>
      expect (indexed == some hits && expected == some hits.length) "guard trace or unexpected fallback"
    | .error e =>
      expect (expected.isNone && indexed.isNone) s!"guard check masked {e}"
      let .error actual := (Law.Indexed.Context.start p r).run plan
        | throw (IO.userError "missing eager guard error")
      expect (actual == e) s!"changed first guard error {e}"
  for mask in [:256] do
    let facts := rows.zipIdx.map fun (a,i) => (a,mask.testBit i)
    let r := {base with fixed := facts}
    check r (some 0)
    check {r with fixed := (⟨"enabled",["B"]⟩,true)::facts}
      (some (if mask.testBit 2 && mask.testBit 3 then 0 else 1))
  let fixed := rows.map (·,false)
  for row in rows do check {base with fixed := fixed.erase (row,false)} none
  check {base with fixed, frame := {frame with times := frame.times.tail}} none
  check {base with fixed, closed := ["enabled","blocked"]} none
  for bad in [["0","01","1"],["0","2"]] do
    let ds := frame.domains.map fun (d,xs) => (d,if d == "numbers" then bad else xs)
    check {base with frame := {frame with domains := ds}, closed := "paid" :: base.closed} none
  IO.println "524 guard cases · all comparisons, local counts and totals, zero weights and eager errors"

private def wide : IO Unit := do
  let header := r#"Roles
  "from" from "places"
  "via" from "places"
  "to" from "places"

Findings
  fixed "offer" for "from", "via", "to"

In each reading
  "route" for "from", "to"
    under "Transfer" for some "via" if "offer"
  "listed" for "from", "to"
    under "Advertise" if "route"

Evidence
Domain "places" contains "#
  let places := (List.range 80).map fun i => s!"s{i}"
  let domain := header ++ String.intercalate ", " (places.map quote)
  let offers := places.reverse.map fun x =>
    (if ["s2","s10"].contains x then "Yes " else "No ") ++
      (Atom.mk "offer" ["s1",x,"s5"]).text
  let d ← get (Surface.read (String.intercalate "\n" (domain :: offers)))
  let .error e := d.run | throw (IO.userError "unrestricted open record accepted")
  expect (e.contains "too many assignments") e
  let [(_, .supported hits)] ← get (d.focus ⟨"route",["s1","s5"]⟩)
    | throw (IO.userError "focused transfer")
  expect (hits.map (·.binding.lookup "via") == [some "s2",some "s10"]) "focused witness order"
  let target := Atom.mk "listed" ["s1","s5"]
  let [(_, .supported _)] ← get (d.focus target) | throw (IO.userError "focused helper")
  let gap ← get (Surface.read (String.intercalate "\n" (domain :: offers.tail)))
  let .error msg := gap.focus target | throw (IO.userError "missing failed alternative")
  expect (msg.contains "no finding" && msg.contains "s79") msg
  -- The diagonal is fully supplied. Counting an item scans all 'via'
  -- values for that diagonal, even after seeing two positive cells.
  let counted := (domain.splitOn "In each reading").headD "" ++ r#"In each reading
  "options" for "from"
    under "Enough" if at least 2 distinct "via" in "offer" using "from" as "to"

Evidence
Domain "places" contains "# ++ String.intercalate ", " ((places.take 3).map quote)
  let rows := (places.take 3).flatMap fun x => (places.take 3).map fun v =>
    "Yes " ++ (Atom.mk "offer" [x,v,x]).text
  let small ← get (Surface.read (String.intercalate "\n" (counted :: rows)))
  let p := small.plan
  let reference ← get (p.first.run p.base.frame (p.base.lookup []))
  expect (reference.length == 3 && Law.Indexed.run? p.first p.base == some reference) "counted diagonal"
  let short := {p.base with fixed := p.base.fixed.dropLast}
  expect (Law.Indexed.run? p.first short).isNone "early aggregate exit"
  IO.println "80 places · two ordered witnesses in 80 demanded assignments out of 512,000, counted diagonals checked"

/-- Use unrestricted reference assignments for the initial layers and
    ordinary list membership for both later boundaries. -/
private def compareStages (d : Checked) : IO Unit := do
  let p := d.plan
  let some w := p.middle | throw (IO.userError "missing register")
  let some last := p.last | throw (IO.userError "missing final block")
  let trace ← get (d.run (some ⟨3,3⟩))
  for row in p.rows, actual in trace.reports do
    let r := {p.base with fixed := p.base.fixed ++ row.facts}
    let (hits,_) ← get (p.initialWith r (some {}))
    expect ((← get (p.initial r)).1 == hits) "calculation boundary"
    let (checks,some facts) ← get (Law.Handoff.scan w.spec w.key p.program.roles r
      (Law.Layers.tuples hits) 3 3) | throw (IO.userError "pending register")
    let names := w.carried.map Atom.name
    let prior := hits.filter (names.contains ·.conclusion.name)
    let more ← get (w.plan.run r.frame fun a =>
      if a.name == w.spec.effect.name then pure (facts.contains a)
      else if names.contains a.name then pure (prior.any (·.conclusion == a))
      else r.lookup [] a)
    expect (checks == actual.checks && actual.results == some (prior ++ more)) "register boundary"
  let summary ← get (Law.Across.carry last.links trace.reports)
  let outcomes ← get (last.plan.run p.base.frame fun a =>
    if last.links.any (·.name == a.name) then pure (summary.contains a) else p.base.lookup [] a)
  expect (trace.shared == summary && trace.outcomes == some outcomes) "final boundary"

/-- Extend the relay without changing its decisions. The same three-role
    itinerary now exceeds the reference product limit in all blocks. -/
private def stages : IO Unit := do
  let raw ← IO.FS.readFile "experiments/engine/relay.book"
  let extra := String.join ((List.range 124).map fun i => ", " ++ quote s!"spare {i}")
  let enlarged := raw.replace "Domain \"stations\" contains \"A\"" ("Domain \"stations\" contains \"A\"" ++ extra)
  let sized := ((enlarged.replace "Roles\n" "Roles\n  \"size\" from \"counts\"\n").replace
    "Evidence\n" "Evidence\nDomain \"counts\" contains \"0\", \"1\", \"2\", \"3\", \"4\"\n").replace
    "if at least 2 distinct \"courier\" in \"candidate\""
    "for some \"size\" if \"crew size\" and \"size\" is at least 2 \"counts\""
  let routed := (sized.replace "\n\nRegister" r#"
  "approved route" for "parcel", "from", "to"
    under "Crew available" if "shortlist" and "itinerary"

Calculations
  "crew size" for "parcel", "size" = count "courier" in "candidate"

Register"#).replace "After the register" r#"After the register
  "route to retry" for "parcel", "from", "to"
    under "Trip without receipt" for some "start", "deadline" if "approved route" and "overdue""#
  compareStages (← get (Surface.read (routed.replace extra "")))
  let d ← get (Surface.read routed)
  let cut := some (Cutoff.mk 3 3)
  let baseline ← get ((Surface.read raw).bind (·.run cut))
  let actual ← get (d.run cut)
  expect (baseline.outcomes == actual.outcomes && actual.outcomes.any (!·.isEmpty)) "changed final grounds"
  let expected := [["P","R","S"], [], ["P","Q","R","S"]]
  expect (actual.reports.length == expected.length) "missing expanded reading"
  for row in actual.reports, parcels in expected do
    let some hits := row.results | throw (IO.userError "no settled trace")
    let trips := hits.filter (·.conclusion.name == "route to retry")
    expect (trips.map (·.conclusion.args.headD "") == parcels) "wrong late join"
  -- A separate open finding fails after the wide joins. Replaying the
  -- entire plan would give a resource error on an earlier clause.
  let incomplete := (enlarged.replace "Findings\n" "Findings\n  fixed \"signed\" for \"parcel\"\n").replace
    "\n\nRegister" r#"
  "authorized" for "parcel"
    under "Permission" if "signed"

Register"#
  let bad ← get (Surface.read incomplete)
  let .error msg := bad.run cut | throw (IO.userError "lost late error")
  expect (msg.contains "no finding for \"signed\" for \"P\"") msg
  IO.println "132 stations · indexed joins around a calculation, register and summary, late error preserved"

/-- Hand-written expected rows exercise the common scan and join semantics.
    Neither sorting by key nor treating proofs as a set would give this list. -/
private def joinBudget : IO Unit := do
  let some first := Law.Indexed.Join.start.add ["z","x"] [["2","A"],["1","B"]]
    | throw (IO.userError "seed join")
  let args := ["x","y","y","z"]
  let rows := [["B","t","t","1"], ["A","c","c","2"], ["A","c","b","2"],
               ["A","d","d","1"], ["A","b","b","2"], ["A","c","c","2"]]
  let expected : Array Env := #[
    [("z","2"),("x","A"),("y","c")], [("z","2"),("x","A"),("y","b")],
    [("z","2"),("x","A"),("y","c")], [("z","1"),("x","B"),("y","t")]]
  for limit in [:6] do
    let result := Law.Indexed.Join.run first.rows first.known args rows limit
    expect (result == if limit < 4 then none else some expected) "join order, multiplicity or bound"
  let some joined := first.add args rows | throw (IO.userError "join refused")
  let some noRows := joined.add ["x"] [["other"]] | throw (IO.userError "empty selection refused")
  expect (joined.rows == expected && noRows.rows.isEmpty) "join chain"
  IO.println "Hash join · two shared roles, repeated slots, duplicate rows, exact limits and empty continuation"

/-- Compare the actual planner with direct grounding in product order.
    The two calls share x. The third column has no positive call. -/
private def orderedCandidates : IO Unit := do
  let values := ["c","a","b"]
  let cs := [("z",["tail","head"]),("x",values),("free",["middle","first","last"]),("y",values)]
  let all := product cs
  let allowed := [["head","b"],["tail","a"],["head","c"],["tail","b"]]
  let allow : Law.Indexed.Plan.Input :=
    ⟨⟨"allow",["z","x"]⟩,Std.HashSet.ofList (allowed ++ allowed)⟩
  let triples := values.flatMap fun y => values.map fun x => [y,x,y]
  for mask in [:512] do
    let rows := triples.zipIdx.filterMap fun (row,i) => if mask.testBit i then some row else none
    let links := ["c","a","b"] :: rows.reverse
    let link : Law.Indexed.Plan.Input :=
      ⟨⟨"link",["y","x","y"]⟩,Std.HashSet.ofList links⟩
    let expected ← get (all.filterM fun env => do
      let a ← ground env allow.call
      let b ← ground env link.call
      return allowed.contains a.args && links.contains b.args)
    for inputs in [[allow,link],[link,allow]] do
      expect (Law.Indexed.Plan.candidates cs inputs == some expected) s!"planner disagreement at {mask}"
  expect (Law.Indexed.Plan.candidates [] [] == some [[]]) "empty heading"
  expect (Law.Indexed.Plan.candidates [("x",[])] [] == some []) "empty domain"
  let twice := all.reverse.flatMap fun row => [row.reverse,row.reverse]
  expect (Law.Indexed.Order.restore cs twice == some (all.flatMap fun row => [row,row])) "duplicate order"
  for bad in [[],[("x","outside")]] do
    expect (Law.Indexed.Order.restore [("x",values)] [bad] == none) "unrankable binding"
  -- Only two bindings, separated by far more than a machine word of positions.
  let wide := (List.range 96).map fun n => (toString n,["1","0"])
  let first := wide.map fun c => (c.1,"1")
  let later := ("0","0") :: first.tail
  expect (Law.Indexed.Order.restore wide [later,first] == some [first,later]) "wide rank"
  IO.println "512 tables · both call orders, repeated role, free column, duplicate bindings and wide ranks"

def main : IO Unit := do
  rawLookup
  scheduling
  partialSelections
  joinBudget
  orderedCandidates
  signedTriples
  stages
  footprints
  guardChecks
  wide
  relay
  ring
  graphs
