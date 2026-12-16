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

def main : IO Unit := do
  relay
  ring
  graphs
