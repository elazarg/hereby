import Law.Projection
open Law.Book
open Law.Rel (Hit)

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)
def expect (b : Bool) (msg : String) : IO Unit := unless b do throw (IO.userError msg)
def reject (v : Except String α) (msg : String) : IO Unit := do
  let .error e := v | throw (IO.userError ("missing rejection " ++ msg))
  expect (e.contains msg) (e ++ " instead of " ++ msg)
def read (n : String) := IO.FS.readFile ("trials/12/" ++ n)
def compute (src : String) : Except String Trace := do (← load src).run
def observations (xs : List Hit) := xs.map (fun h => (h.label,h.conclusion))
def finalHits (t : Trace) := (t.outcomes.getD []).filter (·.conclusion.name != "common ground")
def twice (d : Checked) : IO Review := do
  let r ← get (review d)
  let z ← get (fromReview r.text)
  expect (z.doc.source == d.source) "review round trip"
  return r

#print axioms Law.Book.injective
#print axioms Law.Book.review_injective
#print axioms Law.Book.page_injective

def market (dir : String) : IO Unit := do
  let rules ← read "market.ruleset"
  let a := (← read "reader-a.txt").dropSuffix "\n" |>.toString
  let b := (← read "reader-b.txt").dropSuffix "\n" |>.toString
  let jobs := (← IO.FS.readFile (dir ++ "/market-jobs")).trimAscii.toString.splitOn "\n"
  let mut count := 0
  let mut changed := []
  let mut extra := []
  for id in jobs do
    let raw ← IO.FS.readFile s!"{dir}/{id}.framework"
    let prior ← get (Law.Across.load raw)
    let t ← get prior.run
    let [_,e] := raw.splitOn "\n\nShared evidence\n" | throw (IO.userError "evidence")
    let src := rules ++ "\nEvidence\n" ++ e
    let d ← get (load src)
    let current ← get d.run
    expect (current.statement == t.statement && finalHits current == t.finalHits) id
    let common := t.shared.filter (·.name == "common ground")
    expect (((current.outcomes.getD []).map Hit.conclusion).filter (·.name == "common ground") == common) "common"
    expect (t.reports.length == current.reports.length) "readings"
    for (x,y) in t.reports.zip current.reports do
      let keep := (x.results.getD []).filter fun h => !["initial holder","substitute"].contains h.conclusion.name
      expect (keep == y.results.getD []) ("witness drift in " ++ id)
      count := count+1
    let r ← twice d
    let old := "    under \"8.4 Takes effect\" if every reading supports \"covered\""
    let ca ← get (compute (src.replace old a))
    let cb ← get (fromReview (r.text.replace (old ++ " for \"reservation\"") b))
    let ct ← get cb.doc.run
    expect (observations (finalHits ca) == observations (finalHits ct) && ca.statement == ct.statement) "reader edits"
    let transfer := (ca.outcomes.getD []).any (·.conclusion.name == "effective")
    expect (transfer == t.shared.any (·.name == "established allegation")) "common named ground"
    if (observations (finalHits ca)).eraseDups != (observations (finalHits current)).eraseDups then
      changed := id :: changed
    else if observations (finalHits ca) != observations (finalHits current) then
      extra := id :: extra
    if id == "m3" then
      expect (src == rules ++ "\n" ++ (← read "market.evidence")) "fixture"
      expect (!transfer && ca.statement.map (·.returned) == some 3) "card 3"
      for row in d.source.readings do
        let lone ← get (compute ({d.source with readings := [row]} : Source).text)
        expect ((finalHits lone).any (·.conclusion.args.contains "Tev") &&
          lone.statement.map (·.returned) == some (if row.name == "1" then 2 else 1)) "singletons"
      reject (fromReview (r.text.replace "\"reserved by\" for \"reservation\", \"holder\" and"
        "\"reserved by\" for \"holder\", \"reservation\" and")) "argument lists"
      reject (fromReview (r.text.replace "\"fee due\" for \"reservation\", \"fee\" and"
        "\"fee due\" for \"reservation\", \"payment\" and")) "argument lists"
      let wrong ← get (compute (src.replace "every reading supports \"named and incurred\""
        "some reading supports \"named and incurred\""))
      expect (wrong.statement.map (·.returned) == some 0) "quantifier edit"
  expect (jobs.length == 64 && changed.contains "m3") "comparison size"
  IO.println s!"Market — {jobs.length} files, {count} readings. Exact retained matches, final results, common grounds and balances."
  IO.println s!"Both independent edits agreed on every disposition. Different outcomes {changed.reverse}. Only multiplicities changed {extra.reverse}."

def watch (dir : String) : IO Unit := do
  let src ← read "quay.ruleset"
  let rules ← IO.FS.readFile "trials/10/quay.rules"
  let spec := (← IO.FS.readFile "trials/10/quay.window") ++ "\n" ++ (← IO.FS.readFile "trials/10/roll.txt")
  let mut n := 0
  for k in ["1","2","3","4","5","6","7","8","9","extra","swap"] do
    let path := if k == "extra" then "trials/10/shared.fields" else s!"{dir}/{k}.fields"
    let d ← get (Law.Framework.pack rules (← IO.FS.readFile path) spec)
    let rs ← get (d.run 9 9)
    let some expected := d.source.decision.bind (·.answer rs) | throw (IO.userError "old answer")
    let doc := src ++ "\n" ++ (← IO.FS.readFile s!"{dir}/{k}.evidence")
    let candidate ← get (load doc)
    discard <| twice candidate
    let t ← get (candidate.run (some ⟨9,9⟩))
    expect (t.reports.length == rs.length) "watch readings"
    for (x,y) in rs.zip t.reports do
      let keep := y.results.getD []
      expect (x.checks == y.checks && observations (x.results.getD []) == observations keep) ("watch " ++ k)
      for (u,v) in (x.results.getD []).zip keep do
        expect (u.binding.filter (·.1 != "entry") == v.binding) "watch witnesses"
      n := n+1
    expect ((t.outcomes.getD []).map Hit.conclusion == [⟨expected,["K"]⟩]) "unexpected disposition"
    if k == "6" then
      expect ((← get (candidate.run (some ⟨9,8⟩))).outcomes.isNone) "gap"
      reject (load (doc.replace "every reading supports" "more than half of the listed readings support")) "majority requires"
      reject (load (doc.replace "using \"entry\" as \"flare\"" "using \"entry\" as \"owner\"")) "has no role"
      reject (load (doc.replace "using \"entry\" as \"flare\"" "using \"flare\" as \"flare\"")) "identity"
  IO.println s!"Watches — 11 files, {n} readings, identical register checks and downstream matches after dropping the redundant entry alias."

def desk (dir : String) : IO Unit := do
  let prior ← get (Law.Framework.load (← IO.FS.readFile "trials/10/desk.framework"))
  let doc ← get (load ((← read "desk.ruleset") ++ "\n" ++ (← IO.FS.readFile (dir ++ "/desk.evidence"))))
  discard <| twice doc
  for (now,coverage) in [(1,1),(2,1),(2,2)] do
    let xs ← get (prior.run now coverage)
    let ys := (← get (doc.run (some ⟨now,coverage⟩))).reports
    expect (xs.length == 8 && ys.length == xs.length) "desk"
    for (x,y) in xs.zip ys do
      expect (x.checks == y.checks && (if x.complete then x.results else none) == y.results) "desk"
  IO.println "Earliest receipt — 8 subsets at 3 cutoffs, identical checks and settled matches, pending rows withheld."

def controls : IO Unit := do
  let s ← read "accounts.book"
  let t ← get (compute s)
  expect (t.reports.map (·.results) == [some []]) "case"
  let wrong ← get (compute (s.replace " using \"sender\" as \"recipient\"" ""))
  expect ((wrong.reports.head?.bind (·.results)).map List.length == some 1) "missing sender check"
  let edited := s.replace "\"Desk 1\"" "\"name if A and B for C\"" |>.replace "\"has an account\"" "\"if and for using as\""
  discard <| twice (← get (load edited))
  reject (load (s.replace " for some \"closing\"" "")) "expected witnesses"
  reject (load (s.replace " for some \"closing\"" " for some \"closing\", \"recipient\"")) "shadowed"
  reject (compute (s.replace "contains \"end\"" "contains \"end\", \"appeal\"")) "singleton"
  reject (load (s.replace "using \"sender\" as" "using \"closing\" as")) "another sort"
  let m := (← read "market.ruleset") ++ "\n" ++ (← read "market.evidence")
  reject (load (m.replace "fixed \"notice names\" for \"reservation\", \"ground\"" "fixed \"notice names\" for \"reservation\", \"ground\" with one \"ground\"")) "Found 2"
  reject (load (m.replace "varying \"pass\"" "fixed \"pass\"")) "fixed finding"
  reject (load (m.replace "every reading supports \"served\"" "\"served\"")) "unknown or unavailable"
  reject (load (m.replace "every reading supports \"served\"" "\"pass\"")) "unknown or unavailable"
  reject (load (m.replace "Yes \"paid\" for \"stall\", \"1\"" "Yes \"paid\" for \"stall\", \"1\"\nYes \"paid\" for \"stall\", \"0\"")) "Found 2"
  reject (compute (m.replace "Yes \"pass\" for \"stall\"\n" "")) "no finding"
  IO.println "Scope, role, timing, variation, quantity and display controls passed. An omitted sender test and a wrong quantifier both run and change results."

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "supply control directory")
  controls
  market dir
  desk dir
  watch dir
