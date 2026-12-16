import Law.Hebrew
open Law.Book

#print axioms Law.Book.Library.Shares.conserved

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def results (s : String) : Except String Trace := do (← Surface.read s).run

def main : IO Unit := do
  let s := (← IO.FS.readFile "examples/shares.ruleset") ++ "\n" ++
           (← IO.FS.readFile "examples/shares.evidence")
  let d ← get (Surface.read s)
  let trace ← get d.run
  for lang in [Surface.Language.en,.he] do
    for verbose in [false,true] do
      let back ← get (Surface.read (← get (Surface.print d lang verbose)).text)
      unless back.source == d.source && (← get back.run) == trace do
        throw (IO.userError "changed projection")
  let final := (trace.outcomes.getD []).map (·.conclusion)
  let expected := ["Ada","Bo"].flatMap fun person => ["night","morning"].map fun t =>
    Law.Rel.Atom.mk "undisputed co-owner" ["orchard",person,t]
  unless final == expected ++ [⟨"always overdrawn",["resale"]⟩] do
    throw (IO.userError "wrong consensus")
  let alias ← get (results (s.replace "At 2" "At 1"))
  let some second := alias.reports[1]? | throw (IO.userError "missing reading")
  let hits := (second.results.getD []).map (·.conclusion)
  unless hits.contains ⟨"overdrawn",["later sale"]⟩ &&
      ["night","morning"].all (fun t => hits.contains ⟨"closing units",["orchard","Cy",t,"3"]⟩) do
    throw (IO.userError "timestamp aliases split a single batch")
  let edits := [
    ("Complete \"move\"\n",""),
    ("Complete \"authorized\"","Complete \"executed\"\nComplete \"authorized\""),
    ("Complete \"authorized\"","Complete \"authorized\"\nYes \"executed\" for \"gift\""),
    ("if \"authorized\"","if \"executed\""),
    ("At 2 in \"times\" place \"night\"\n",""),
    ("Yes \"issued\" for \"orchard\", \"6\"","Yes \"issued\" for \"orchard\", \"5\""),
    ("Yes \"move\" for \"gift\"","Yes \"move\" for \"sale\""),
    ("\"Ada\", \"Cy\", \"3\"","\"Ada\", \"Ada\", \"3\""),
    ("\"Ada\", \"Cy\", \"3\"","\"Ada\", \"Cy\", \"0\""),
    ("Domain \"units\" contains \"0\", ","Domain \"units\" contains ")]
  for (before,after) in edits do
    let bad := s.replace before after
    if bad == s then throw (IO.userError ("stale edit " ++ before))
    if let .ok _ := results bad then throw (IO.userError ("accepted edit " ++ before))
  IO.println "Four renderings, consensus, timestamp aliases and ten rejection controls passed."
