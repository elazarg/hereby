import Law.AuditReport
import Cases
open Law.Book Law.Compatibility

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

private def audit (name src : String) (count : Nat) : IO Unit := do
  let d ← get (Surface.read src)
  let rows ← get d.conflicts
  let clashes := rows.flatMap fun row => row.clashes.getD []
  expect (clashes.length == count) name
  if name == "one duty supported twice" then
    expect (clashes.any (·.grounds.length == 2)) "support collapsed"
  let (_,status) := Surface.conflictReport .en d rows
  expect (status == (if count == 0 then 0 else 1)) "audit status"

private def domains := r#"Roles
  "author" from "users"
  "reviewer" from "offices"
  "item" from "files"

Findings
  fixed "required" for "author", "item"
  fixed "barred" for "reviewer", "item"

In each reading
  "author" must "publish" concerning "item"
    under "duty" if "required"
  "reviewer" must not "publish" concerning "item"
    under "restriction" if "barred"

Evidence
Domain "users" contains "A"
Domain "offices" contains "A"
Domain "files" contains "X"
Yes "required" for "A", "X"
Yes "barred" for "A", "X""#

private def service : Interface where
  key := "Duty"
  roles := [("sender","people"),("case","files")]
  exports := [⟨⟨"assigned",["sender","case"]⟩,false,none⟩,
    ⟨⟨"[did] mail",["sender","case"]⟩,true,none⟩]
  rules := r#"  "sender" must "serve" concerning "case"
    under "service" if "assigned"
    fulfilled as "served"
    under "mail service" if "sender" did "mail" concerning "case""#

private def client := r#"Roles
  "agent" from "people"
  "case" from "files"

Findings
  import "Duty" using "agent" as "sender"

In each reading
  "proof" for "agent", "case"
    under "client" if "served"

Evidence
Domain "people" contains "A"
Domain "files" contains "X"
Yes "assigned" for "A", "X"
Field "mail" fills "case" in "agent" did "mail" concerning "case" fixing "A"
  choose any subset of "X""#

private def plan (src : String) (n accepted size : Nat) : IO Unit := do
  let d ← get (Surface.read src)
  let report ← get (Planning.search d)
  expect (report.candidates.length == n) "number of choices"
  expect ((report.candidates.filter (·.failed.isEmpty)).length == accepted) "number of witnesses"
  match report.answer with
  | .blocked core _ => expect (core.length == size && accepted == 0) "conflict size"
  | .witness _ => expect (size == 0 && accepted > 0) "missing conflict"
  for lang in [Surface.Language.he,.en] do
    let p ← get (Surface.articles d lang)
    let again ← get (Planning.search (← get (Surface.read p.text)))
    expect (again.candidates == report.candidates) "translation changed candidate failures"

/-- Exhaust all nonempty families of failure sets for three requirements.
    Use plain membership and every proper subset as an independent oracle. -/
private def exhaust : IO Unit := do
  let subsets : List (List Nat) := Law.Fields.choices .any [0,1,2]
  let mut count := 0
  for rows in Law.Fields.choices .any subsets do
    if rows.isEmpty then continue
    count := count + 1
    let answer : Answer rows ← get (solve rows)
    match answer with
    | .witness _ => expect (rows.contains []) "spurious witness"
    | .blocked core _ =>
      let doable := fun (group : List Nat) =>
        rows.any (fun row => !row.any group.contains)
      expect (!doable core) "spurious conflict"
      for smaller in subsets do
        if smaller.length < core.length && smaller.all core.contains then
          expect (doable smaller) "nonminimal conflict"
  expect (count == 255) "incomplete search"

#print axioms Law.Compatibility.incompatible

def main : IO Unit := do
  exhaust
  for (label,src,count) in Trial21.cases do audit label src count
  audit "shared spelling in different domains" domains 0
  let same := (domains.replace "Domain \"offices\" contains \"A\"\n" "").replace "offices" "users"
  audit "different roles in one domain" same 1
  let final := same.replace "In each reading\n" "In each reading\n  \"seed\" for \"author\", \"item\"\n    under \"seed rule\" if \"required\"\n\nAcross readings\n"
  audit "final conflict" final 1
  let separate := same.replace "  \"reviewer\" must" "\nAcross readings\n  \"reviewer\" must"
  audit "do not merge different stages" separate 0
  let d ← get (loadWith [service] client)
  let report ← get (Planning.search d)
  expect (report.candidates.map (·.failed.length) == [1,0]) "imported fulfillment"
  let notice ← IO.FS.readFile "examples/compatibility/notice.book"
  let shift ← IO.FS.readFile "examples/compatibility/shift.book"
  audit "no direct clash among alternatives" notice 0
  plan notice 4 0 3
  for name in ["paper barred", "email barred", "notice required"] do
    plan (notice.replace ("Yes \"" ++ name ++ "\"") ("No \"" ++ name ++ "\"")) 4 1 0
  plan shift 3 0 2
  plan (shift.replace "at most one" "any subset") 4 1 0
  -- The positive authorization coexists with a ban. Abstention remains possible.
  let tie := shift.replace "guide must lead" "guide may lead\n    under authorization\n      if guide is assigned to tour\n  guide must not lead"
  plan tie 3 1 0
  audit "permission and prohibition for each tour and plan" tie 6
  for invalid in [shift.replace "guide must lead" "guide must supervise",
      shift.replace "  varying \"guide\" did \"lead\" concerning \"tour\"" "  varying \"attendance\" for \"guide\", \"tour\"" |>.replace "in \"guide\" did \"lead\" concerning \"tour\"" "in \"attendance\"",
      ← IO.FS.readFile "examples/panel.book"] do
    let bad ← get (Surface.read invalid)
    if let .ok _ := Planning.search bad then throw (IO.userError "unsafe planning query")
  IO.println "Clashes, reading and stage separation, typed slots, alternatives, capacity and planning checks passed."
