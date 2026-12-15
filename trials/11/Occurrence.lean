import Law.Framework

/-! Trial 10's cards score sets of conclusions. Here we also compare the
    occurrences paired by each derivation of the stipend. -/
open Law.Rel Law.Register

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

private def expect (ok : Bool) (msg : String) : IO Unit :=
  unless ok do throw (IO.userError msg)

private def evaluate (rules fields spec : String) : IO (List Report × String) := do
  let doc ← get (Law.Framework.pack rules fields spec)
  let some test := doc.source.decision | throw (IO.userError "missing Roll")
  let rows ← get (doc.run 9 9)
  let some result := test.answer rows | throw (IO.userError "unresolved watch")
  return (rows, result)

private def named (hits : List Hit) :=
  (hits.map fun h => (h.label, h.conclusion)).eraseDups

private def witnesses (hits : List Hit) : IO (List (String × String)) :=
  (hits.filter (·.label == "Earn")).mapM fun h => do
    return (← get (value h.binding "flare"), ← get (value h.binding "entry"))

private def compareCard (rules mutant spec fields card : String) :
    IO (Nat × Nat × Nat × Nat) := do
  let (base, result) ← evaluate rules fields spec
  let (edit, changed) ← evaluate mutant fields spec
  expect (result == changed && base.length == edit.length) s!"{card} changed Roll or row count"
  let mut differing := 0
  let mut before := 0
  let mut after := 0
  for a in base, b in edit do
    expect (a.evidence == b.evidence && a.checks == b.checks) s!"{card} changed evidence or checks"
    let some xs := a.results | throw (IO.userError "missing original results")
    let some ys := b.results | throw (IO.userError "missing edited results")
    let left := named xs
    let right := named ys
    expect (left.all right.contains && right.all left.contains) s!"{card} changed named sets"
    let old ← witnesses xs
    let new ← witnesses ys
    expect (old == new.filter (fun (flare, entry) => flare == entry)) s!"{card} lost a witness"
    if old != new then differing := differing + 1
    before := before + old.length
    after := after + new.length
  return (base.length, differing, before, after)

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "supply the card directory including swap.fields")
  let read := fun (name : String) => IO.FS.readFile ("trials/10/" ++ name : String)
  let rules ← read "quay.rules"
  let spec := (← read "quay.window") ++ "\n" ++ (← read "roll.txt")
  let start := "Under \"Earn\"\n  require \"present\" for \"entry\"\n"
  let [pre, post] := rules.splitOn (start ++ "  \"entry\" equals \"flare\"\n")
    | throw (IO.userError "expected one identity test at the start of Earn")
  let mutant := pre ++ start ++ post
  let mut totals := (0, 0, 0, 0)
  for i in [1:10] do
    let fields ← IO.FS.readFile s!"{dir}/{i}.fields"
    let (n, d, x, y) ← compareCard rules mutant spec fields (toString i)
    let (rows, diffs, before, after) := totals
    totals := (rows + n, diffs + d, before + x, after + y)
  expect (totals == (15, 6, 6, 21)) "unexpected witness counts on the nine cards"
  IO.println "Cards 1–9 agree on all 15 named result sets and 9 decisions."
  IO.println "Earn bindings differ on 6 readings, growing from 6 to 21 in total."
  let extra ← compareCard rules mutant spec (← read "shared.fields") "Extra"
  expect (extra == (2, 1, 2, 6)) "unexpected witness counts on Extra"
  IO.println "Extra agrees on both readings and Roll. Earn bindings grow from 2 to 6."

  let swap ← IO.FS.readFile s!"{dir}/swap.fields"
  let ([a, b], result) ← evaluate rules swap spec | throw (IO.userError "expected two readings")
  let ([c, d], changed) ← evaluate mutant swap spec | throw (IO.userError "edited reading count")
  expect (result == "Hold" && changed == "Pay") "the new card must separate the two rules"
  expect (a.evidence.selected == [("mark 1", ["a:KAx2"])] && a == c &&
    b.evidence.selected == [("mark 1", ["Ax2"])] && b.evidence == d.evidence &&
    b.checks == d.checks && b.results == some []) "unexpected change to the swap readings"
  let some hits := d.results | throw (IO.userError "missing flash reading")
  expect (named hits == [("Earn", Atom.mk "stipend" ["K"])] &&
    (← witnesses hits) == [("a:KAx2", "Ax2")]) "expected one unrelated flash as witness"
  IO.println "{a:KAx2 | Ax2} changes Hold to Pay. Earn pairs the absent flare a:KAx2 with Ax2."
