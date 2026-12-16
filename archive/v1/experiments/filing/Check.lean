import Law.Strategy
import Law.Hebrew

open Law.Book Law.Rel Law.Strategy

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

private def people := ["Cy","Di"]
private def days := ["today","tomorrow","later"]

private def book (src : String) (released : Names) (day arrival due : String) : IO Checked := do
  let rows := String.join (released.map fun h => "Yes \"released\" for \"" ++ h ++ "\", \"F\"\n")
  let text := src.replace "Yes \"released\" for \"Cy\", \"F\"\n" rows
    |>.replace "Yes \"decision day\" for \"F\", \"today\"" ("Yes \"decision day\" for \"F\", " ++ Law.Draft.quote day)
    |>.replace "Yes \"report arrives\" for \"F\", \"tomorrow\"" ("Yes \"report arrives\" for \"F\", " ++ Law.Draft.quote arrival)
    |>.replace "Yes \"due\" for \"F\", \"tomorrow\"" ("Yes \"due\" for \"F\", " ++ Law.Draft.quote due)
  get (Surface.read text)

private def affordable (budget fee : Nat) (b : Planning.Bundle) :=
  match b with
  | [("recipients",xs)] => decide (fee + xs.length ≤ budget)
  | _ => false

private def checkEffects (d : Checked) (released : Names) (inTime : Bool) : IO Unit := do
  let (t,plans) ← get (Planning.searchWithTrace d)
  expect (t.reports.length == 4 && plans.candidates.length == 4) "menu"
  for (r,c) in t.reports.zip plans.candidates do
    let some hits := r.results | throw (IO.userError "unresolved plan")
    let some recipients := c.choices.lookup "recipients" | throw (IO.userError "missing field")
    for h in people do
      let act := fun status => Action.mk status "Jo" "file" (some h) "F" none
      let has := fun a => hits.any (·.conclusion == a)
      let owes := !released.contains h
      let sent := recipients.contains h
      expect (has (act .must).atom == owes && has (act .forbidden).atom == !owes) "holder"
      expect (has ⟨"registered",["Jo",h,"F"]⟩ == sent) "effect of defective act"
      expect (has ⟨"timely filing",["Jo",h,"F"]⟩ == (owes && sent && inTime)) "fulfillment"
      expect (c.failed.contains (act .must) == (owes && !(sent && inTime)) &&
        c.failed.contains (act .forbidden) == (!owes && sent)) "compliance"

private def matrix (src : String) : IO Unit := do
  let mut count := 0
  for (day,fee) in (days.take 2).zipIdx do
    for (arrival,a) in days.zipIdx do
      for (deadline,due) in (days.take 2).zipIdx do
        let worlds ← (Law.Fields.choices .any people).mapM fun release => do
          let d ← book src release day arrival deadline
          checkEffects d release (fee <= due)
          return (release,d)
        let table ← get (Planning.strategy (worlds.map Prod.snd) ["visible release"])
        for budget in [:4] do
          let restricted := table.map fun r => {r with good := r.good.filter (affordable budget fee)}
          for family in Law.Fields.choices .any ((worlds.map Prod.fst).zip restricted) do
            if family.isEmpty then continue
            let rs := family.map Prod.snd
            -- This fictional policy determines a unique correct recipient set,
            -- the complement of the releases. Each different set needs a
            -- different action. This oracle does not inspect the plan results.
            let possible := family.all fun (released,_) =>
              let n := people.length - released.length
              fee + n <= budget && (n == 0 || fee <= due)
            let guaranteed := possible && (family.length == 1 || a <= fee)
            expect (feasible rs == possible && wins rs == guaranteed)
              s!"wrong answer on {day}, arrival {arrival}, due {deadline}, budget {budget}"
            count := count + 1
  expect (count == 720) "incomplete matrix"
  IO.println "48 backgrounds × 4 bundles. 720 information and budget comparisons agreed."

#print axioms Law.Strategy.wins_iff

private def information (src : String) : IO Unit := do
  -- Identical candidate failures. Only the time of disclosure changes.
  let pair := fun arrival => people.mapM fun h => book src [h] "today" arrival "tomorrow"
  let early ← pair "today"
  let late ← pair "tomorrow"
  for (x,y) in early.zip late do
    expect ((← get (Planning.search x)).candidates == (← get (Planning.search y)).candidates)
      "disclosure changed legal requirements"
  let visible ← get (Planning.strategy early ["visible release"])
  let hidden ← get (Planning.strategy late ["visible release"])
  expect (wins visible && feasible hidden && !wins hidden) "information did not separate strategies"
  -- Multiple moves can succeed. Pick the one in the intersection, even
  -- when it is neither world's first choice.
  let overlap : Table Nat Nat := [⟨0,[1,3]⟩,⟨0,[2,3]⟩,⟨1,[4]⟩]
  expect (wins overlap && choose overlap 0 == some 3 && choose overlap 1 == some 4)
    "wrong common move"

def main : IO Unit := do
  let src ← IO.FS.readFile "experiments/filing/office.book"
  information src
  matrix src
  -- The clerk knows exactly one release occurred. The clerk must decide
  -- whether to pay for the report before learning which release it was.
  for (arrival,due,budget,after) in
      [("tomorrow","tomorrow",1,false),("tomorrow","tomorrow",2,true),
       ("later","tomorrow",2,false),("tomorrow","today",2,false),
       ("today","today",1,false)] do
    let mut answers := []
    for (day,fee) in (days.take 2).zipIdx do
      let books ← people.mapM fun h => book src [h] day arrival due
      let rows ← get (Planning.strategy books ["visible release"] (affordable budget fee))
      if fee == 0 then expect (feasible rows) "individual feasibility"
      if wins rows then
        for (r,h) in rows.zip people do
          expect (choose rows r.signal == some [("recipients",people.erase h)]) "wrong policy"
      answers := answers ++ [wins rows]
    expect (answers == [arrival == "today",after]) "guarantee"
    IO.println s!"Report {arrival}, due {due}, budget {budget} · guarantee [now, inquire] = {answers}"
  let d ← get (Surface.read src)
  let other ← get (Surface.read (src.replace "any subset" "at most one"))
  for test in [Planning.strategy [d] ["registered"], Planning.strategy [d] ["unknown"],
               Planning.strategy [d,other] [], Planning.strategy (catalog := Edition.catalog) [] []] do
    if let .ok _ := test then throw (IO.userError "invalid information problem accepted")
  let rows ← get (Planning.strategy [d] [])
  expect ((choose rows [⟨"unknown",[]⟩]).isNone && !wins (rows.take 0)) "vacuous policy"
