import Law.BookRun

/- No bundled edition, regional library or natural-language adapter. -/
open Law.Book Law.Draft

private def bridge (input output : String) : Interface where
  key := output
  roles := [("agent","people"),("matter","items")]
  exports := [⟨⟨input,["agent","matter"]⟩,true,none⟩]
  rules := "  " ++ quote output ++ " for \"agent\", \"matter\"\n    under " ++
    quote output ++ " if " ++ quote input

private def doc := r#"Roles
  "agent" from "people"
  "matter" from "items"

Findings
  import "acknowledged" providing "recorded"
  import "recorded" providing "met"
  varying "trigger" for "agent", "matter"
  varying "done" for "agent", "matter"

In each reading
  "agent" must "file" concerning "matter"
    under "duty" if "trigger"
    fulfilled as "met"
    under "compliance" if "done"
  "closed" for "agent", "matter"
    under "end" if "acknowledged"

Evidence
Domain "people" contains "A"
Domain "items" contains "B"
Complete "trigger"
Complete "done"

Reading "voluntary"
Yes "done" for "A", "B"

Reading "required"
Yes "trigger" for "A", "B"
Yes "done" for "A", "B""#

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def main : IO Unit := do
  let downstream := bridge "recorded" "acknowledged"
  let upstream := bridge "met" "recorded"
  let catalog := [downstream,upstream]
  let d ← get (loadWith catalog doc)
  let t ← get d.run
  let answers := t.reports.map fun r => (r.results.getD []).any (·.conclusion.name == "closed")
  unless answers == [false,true] do throw (IO.userError "incorrect provider chain")
  let reordered := doc.replace "  import \"acknowledged\" providing \"recorded\"\n  import \"recorded\" providing \"met\""
    "  import \"recorded\" providing \"met\"\n  import \"acknowledged\" providing \"recorded\""
  let d' ← get (loadWith catalog.reverse reordered)
  unless (← get d'.run) == t do throw (IO.userError "import order changed the trace")
  for (libs,input) in [([],doc), (upstream :: catalog,doc),
      (catalog,doc.replace "fulfilled as \"met\"" "fulfilled as \"other\""),
      ([downstream,bridge "acknowledged" "recorded"],
       doc.replace "providing \"met\"" "providing \"acknowledged\""),
      (catalog,doc.replace "Complete \"done\"" "Complete \"done\"\nComplete \"recorded\"")] do
    if let .ok _ := loadWith libs input then throw (IO.userError "invalid dependency accepted")
  IO.println "Portable checker passed with a client catalog, no locale or jurisdiction."
