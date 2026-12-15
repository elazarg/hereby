import Law.AuditReport

open Law.Draft Law.Book Law.Rel

private def get (e : Except String α) : IO α := do
  match e with
  | .ok x => return x
  | .error msg => throw (IO.userError msg)

private def expect (b : Bool) (msg : String) : IO Unit :=
  unless b do throw (IO.userError msg)

private def roundTrip (d : Checked) : IO Unit := do
  let result ← get d.run
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (copy.source == d.source && (← get copy.run) == result) "round trip"

private def prices := r#"Roles
  "price" from "units"

Findings
  fixed "offered" for "price"

In each reading
  "cheap" for "price"
    under "Test" if "offered" and "price" is below 10 "units"

Evidence
Domain "units" contains "9"
Complete "offered"
Yes "offered" for "9""#

private def quantities : IO Unit := do
  let d ← get (Surface.read prices)
  let [(_, .supported _)] ← get (d.query ⟨"cheap",["9"]⟩)
    | throw (IO.userError "bound required an extra value")
  let values := (List.range 257).map toString
  let many := (prices.replace "contains \"9\"" ("contains " ++ namesText values)).replace
    "Yes \"offered\" for \"9\"" (String.intercalate "\n" (values.map ("Yes \"offered\" for " ++ quote ·)))
  for (op,first,n) in [("is below",0,10),("is at most",0,11),("exceeds",11,246),("is at least",10,247)] do
    let checked ← get (Surface.read (many.replace "is below" op))
    let [r] := (← get checked.run).reports | throw (IO.userError op)
    let args := (r.results.getD []).map (·.conclusion.args)
    let expected := (List.range n).map (fun i => [toString (first+i)])
    expect (args.length == n && expected.all args.contains) op
    roundTrip checked
  for (src,why) in [
      (prices.replace "10 \"units\"" "10 \"days\"", "quantity bound requires domain"),
      (prices.replace "contains \"9\"" "contains \"9\", \"N/A\"", "expected a natural quantity"),
      (prices.replace "below 10" "below -1",""),
      (prices.replace "below 10" "below 010","")] do
    let .error msg := Surface.read src | throw (IO.userError ("accepted " ++ src))
    expect (msg.contains why) msg
  -- Role and domain intentionally share a name in the provider.
  let provider : Interface := {
    key := "Catalog"
    roles := [("units","units")]
    exports := [⟨⟨"offered",["units"]⟩,false,none⟩]
    rules := r#"  "small" for "units"
    under "Bound" if "offered" and "units" is at most 9 "units""# }
  let client := prices.replace "fixed \"offered\" for \"price\""
      "import \"Catalog\" using \"price\" as \"units\""
  let linked ← get (loadWith [provider] (client.replace "if \"offered\" and" "if \"small\" and"))
  let [(_, .supported _)] ← get (linked.query ⟨"cheap",["9"]⟩)
    | throw (IO.userError "import changed units")
  IO.println "Bounds · four comparisons × 257 quantities, invalid inputs, imported unit and bilingual round trips"

private def pilot (name : String) : IO Checked := do
  let d ← get (Surface.read (← IO.FS.readFile s!"experiments/structure/{name}.book"))
  roundTrip d
  return d

private def checkKeys (d : Checked) (key : String) (expected : List (List (List String))) : IO Unit := do
  let got := (← get d.run).reports.map fun r =>
    (r.results.getD []).filterMap fun hit =>
      if hit.conclusion.name == key then some hit.conclusion.args else none
  -- Retain multiple grounds for the same conclusion.
  expect (got == expected) s!"{key}: {got}"

/-- Enumerate all single deliveries in the fixture's domains, including a
    matching delivery in a case where the sentence concerns another file. -/
private def deliveries : IO Unit := do
  let src ← IO.FS.readFile "experiments/structure/send.book"
  let base := (src.splitOn "\n\nReading ").headD ""
  let mut cases := #[]
  let mut expected := #[]
  for file in ["ראשון","שני"] do
    for actor in ["טל","גל","אור"] do
      for recipient in ["טל","גל","אור"] do
        for doc in ["תסקיר א","תסקיר ב"] do
          for time in ["א","ב","ג"] do
            cases := cases.push <| String.intercalate "\n" [
              "Reading " ++ quote (toString cases.size),
              "Yes \"נגזר מאסר\" for " ++ quote file ++ ", \"ב\"",
              "Yes " ++ quote actor ++ " did \"לשלוח העתק\" towards " ++ quote recipient ++
                " concerning " ++ quote doc ++ " at " ++ quote time]
            let duty := file == "ראשון"
            let sent := [actor,recipient,doc,time] == ["טל","גל","תסקיר א","ג"]
            expected := expected.push (duty, duty && sent)
  let d ← get (Surface.read (String.intercalate "\n\n" (base :: cases.toList)))
  let actual := (← get d.run).reports.map fun row =>
    let labels := (row.results.getD []).map Hit.label
    (labels.contains "37ג — מטלה", labels.contains "בדיקת ביצוע לאחר גזירה")
  expect (actual == expected.toList && actual.length == 108) "delivery product"
  IO.println "Delivery · 108 combinations, 54 duties, 1 fulfilled"

def main : IO Unit := do
  deliveries
  quantities
  let limits ← pilot "limits"
  let a := ["א","תחילה"]
  checkKeys limits "חריגה מתקרת התקנה" [[],[a],[a,["א","עדכון"],a],[["ב","תחילה"]]]
  let status ← pilot "status"
  let who := ["נועה","אירוע","ב","אזרחות נועה"]
  let atReview := [who ++ ["ג"]]
  checkKeys status "זיקת אזרחות" [atReview,atReview,[],[],[]]
  checkKeys status "חריג לדרישת פליליות כפולה" [[who],[],[],[],[]]
  let src ← IO.FS.readFile "experiments/structure/status.book"
  let shorter ← get (Surface.read (src.replace
    "\"history certified through\" for \"אזרחות נועה\", \"ג\""
    "\"history certified through\" for \"אזרחות נועה\", \"ב\""))
  let [(_, .supported _),(_, .uncovered _),_,_,_] ← get
      (shorter.query ⟨"זיקת אזרחות",who ++ ["ג"]⟩)
    | throw (IO.userError "missing certification at review")
  let send ← pilot "send"
  checkKeys send "המשלוח קיים את המטלה" [[["טל","גל","תסקיר א"]],[],[],[],[],[],[]]
  let counts := (← get send.conflicts).map fun row => row.clashes.map List.length
  expect (counts == [0,0,0,0,0,1,0].map some) "opposition on a different report"
  IO.println "Structure · 16 readings, missing history, distinct grounds and matching oppositions"
