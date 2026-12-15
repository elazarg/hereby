import Law.AuditReport

/-! Compare support with the archived model. A separate experimental query
    handles absence over a known set of opportunities, before dropping a key. -/
open Law.Book Law.Rel Law.Draft

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

/-- Is any enumerated opportunity supported? The roster must be total, with
    exactly the same roles as the test. No general permission to negate. -/
def anyOn (d : Checked) (roster test : String) (fixed : Env) : Except String (List Answer) := do
  let p := d.plan
  let some scope := p.program.outputs.find? (·.name == roster) | throw "unknown roster"
  let some target := p.program.outputs.find? (·.name == test) | throw "unknown test"
  unless scope.args == target.args do throw "different keys"
  Coverage.requireTotal p.coverage roster "opportunity roster"
  unless unique (fixed.map Prod.fst) do throw "duplicate key"
  for (role,x) in fixed do
    unless scope.args.contains role do throw ("unknown key " ++ role)
    let dom ← p.program.domain role
    unless (p.base.frame.domains.lookup dom).getD [] |>.contains x do throw ("outside " ++ dom)
  p.rows.mapM fun row => do
    let (hits,_) ← p.initial {p.base with fixed := p.base.fixed ++ row.facts}
    let mut grounds := []
    let mut missing := []
    for item in Law.Layers.tuples hits do
      if item.name != roster then continue
      let env := scope.args.zip item.args
      unless fixed.all env.contains do continue
      match Answer.classify p.coverage {item with name := test} hits with
      | .supported hs => grounds := grounds ++ hs
      | .absent => pure ()
      | .uncovered ms => missing := missing ++ ms
      | .pending => throw "initial stage cannot be pending"
    if !grounds.isEmpty then return .supported grounds
    if !missing.isEmpty then return .uncovered missing.eraseDups
    return .absent

private def results (d : Checked) : IO (List Names) := do
  return (← get d.run).reports.map fun row =>
    ((Law.Layers.tuples (row.results.getD [])).filter (·.name == "revoked")).flatMap Atom.args

private def review (d : Checked) (offer : String) :=
  anyOn d "acceptance.inspect" "qualifying receipt" [("offer",offer)]

private def grid (earlier current : String) : IO Unit := do
  let base := fun (s : String) => (s.splitOn "\n\nReading ").headD ""
  let more := ((base current).replace "\"R\", \"S\", \"Y\"" "\"R\", \"S\", \"T\", \"Y\"") ++
    "\nYes \"revocation notice\" for \"T\""
  let times := ["early","middle","late"]
  let mut old := #[base earlier]
  let mut updated := #[more]
  let mut expected := #[]
  for arrivals in [:8] do
    -- Position 3 means no dispatch. One notice per selected instant.
    for dispatch in [:4] do
      let header := "Reading " ++ quote (toString expected.size)
      let mut a := [header]
      let mut b := [header,"Yes \"acceptance.certified through\" for \"A\", \"late\""]
      let mut timely := false
      for ((t,id),i) in (times.zip ["R","S","T"]).zipIdx do
        if !arrivals.testBit i then continue
        a := a ++ ["Yes \"revocation arrives\" for \"A\", " ++ quote t]
        b := b ++ ["Yes \"about\" for " ++ quote id ++ ", \"A\"",
          "Yes \"Sol\" did \"send\" towards \"Bea\" concerning " ++ quote id ++ " at \"early\"",
          "Yes \"arrived\" for " ++ quote id ++ ", \"Bea\", " ++ quote t]
        if i < dispatch then timely := true
      if let some t := times[dispatch]? then
        a := a ++ ["Yes \"acceptance sent\" for \"A\", " ++ quote t]
        b := b ++ ["Yes \"about\" for \"Y\", \"A\"",
          "Yes \"Bea\" did \"send\" towards \"Sol\" concerning \"Y\" at " ++ quote t]
      old := old.push (String.intercalate "\n" a)
      updated := updated.push (String.intercalate "\n" b)
      expected := expected.push timely
  let legacy ← get (Surface.read (String.intercalate "\n\n" old.toList))
  let modern ← get (Surface.read (String.intercalate "\n\n" updated.toList))
  let original := (← results legacy).map (·.contains "A")
  let revised := (← results modern).map (·.contains "A")
  let answers ← get (review modern "A")
  let differences := (original.zip expected.toList).countP fun (x,y) => x != y
  expect (original.length == 32 && differences == 6 && revised == expected.toList) "timing grid"
  expect ((original.zip expected.toList).all fun (x,y) => !x || y) "unexpected legacy positive"
  expect (answers.length == 32 && (answers.zip expected.toList).all fun (x,y) =>
    match x with | .supported _ => y | .absent => !y | _ => false) "coverage grid"
  IO.println s!"Repeated receipts · {differences} legacy differences, 32 of 32 scoped answers match strict order"

def main : IO Unit := do
  let old ← IO.FS.readFile "trials/23/treaties/revocation.book"
  let src ← IO.FS.readFile "experiments/evidence/revocation.book"
  let original ← get (Surface.read old)
  let d ← get (Surface.read src)
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (copy.source == d.source) "changed source on round trip"
  let xs ← results d
  expect ((d.source.readings.take 7).map (·.name) == original.source.readings.map (·.name)) "case order"
  expect (xs.take 7 == (← results original)) "changed single receipt"
  expect (xs.drop 7 == [["A"],[],["A"],["A"],[],[],[]]) "identity controls"
  let answers ← get (review d "A")
  for offer in ["A","B"] do
    let checked ← get (review d offer)
    for (answer,hits) in (checked.take 12).zip xs do
      expect (if hits.contains offer then (answer matches .supported _) else answer == .absent) "scoped answer"
  let projected ← get (d.query ⟨"revoked",["A"]⟩)
  let some (_, Answer.uncovered [none]) := projected[1]? | throw (IO.userError "lost receipt must stay open")
  let some (Answer.supported [ground]) := answers[7]? | throw (IO.userError "expected one timely receipt")
  expect (ground.conclusion.args == ["A","early"]) "lost first receipt"
  let some (Answer.uncovered [some key]) := answers[12]? | throw (IO.userError "incomplete record")
  expect (key == ⟨"acceptance.covered",["A","middle"]⟩ && answers[13]? == some .absent) "cutoff"
  let .error _ := anyOn d "qualifying receipt" "acceptance.inspect" [] | throw (IO.userError "partial roster")
  let .error _ := anyOn d "protected" "qualifying receipt" [] | throw (IO.userError "wrong key")
  IO.println "CISG · 7 original cases preserved and 7 new message and certification controls"
  grid old src
