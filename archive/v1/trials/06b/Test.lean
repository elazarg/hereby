import Law.Handoff
open Law.Rel Law.Fields Law.Register

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)
def test (x : Bool) (msg : String) : IO Unit := unless x do throw (IO.userError msg)
def fails (x : Except String α) := match x with | .error _ => true | _ => false
def read (f : String) := IO.FS.readFile ("trials/06" ++ f)
def proj (rs : List Report) (name : String) := rs.flatMap fun r =>
  (r.results.getD []).filterMap fun h => if h.conclusion.name == name then some h.conclusion.args else none

def exported (rules fields : String) : IO (List (String × Atom)) := do
  let d ← get (Law.Rel.load rules)
  let f ← get (Law.Fields.load fields)
  let rs ← get (Law.Fields.evaluate (← get (publish .roles
    {d.body with rules := d.body.rules.filter (·.result.name == "qualifying response")})) f.file)
  return rs.flatMap fun c => c.hits.map fun h => (h.label,h.conclusion)

#print axioms Law.Handoff.projection_iff
#print axioms Law.Handoff.injective

def main : IO Unit := do
  let old ← read "/default.rules"
  let ow ← read "/default.window"
  let new ← read "b/default.rules"
  let nw ← read "b/default.window"
  let both ← read "b/competing.fields"
  let permit := "may permit change"
  let barred := "use against party prohibited"
  let run := fun r f w => get (Law.Handoff.study r f w 30 30)
  let legacy := fun r f => get (Law.Register.study r f ow 30 30)
  let a ← legacy old both
  let b ← run new both nw
  test ((proj a permit).length == 2 && (proj b permit).isEmpty &&
    fails (Law.Handoff.study old both ow 30 30)) "merged requesters"
  let shadow := both.replace "Yes \"served\" for \"first\", \"D\", \"P\"" "Yes \"served\" for \"first\", \"D\", \"X\""
  let only := shadow.replace "Yes \"request\" for \"A\", \"delivery\", \"X\", \"D\", \"start\", \"end\"\n" ""
  let sole := only.replace "prejudice on merits\" for \"A\", \"delivery\", \"X\"" "prejudice on merits\" for \"A\", \"delivery\", \"P\""
  let noGuard := fun s : String => s.replace
    "Under \"36b motion\"\n  require \"request\" for \"action\", \"matter\", \"requester\", \"respondent\", \"service\", \"cutoff\"\n"
    "Under \"36b motion\"\n"
  test ((proj (← legacy old sole) permit).isEmpty &&
    fails (Law.Register.study (noGuard old) sole ow 30 30) &&
    (proj (← run (noGuard new) sole nw) permit).isEmpty &&
    fails (Law.Handoff.study (noGuard old) sole ow 30 30)) "nontrigger"
  IO.println "Two requesters expose false grounds. The core now rejects the missing guard itself."
  let f ← read "/response.fields"
  let left := f.replace "Field " "Yes \"request\" for \"A\", \"delivery\", \"P\", \"X\", \"start\", \"end\"\nField "
  let right := left.replace "\"first\", \"D\"" "\"first\", \"X\""
  test ((← exported old left) == (← exported old right) &&
    (← exported new left) != (← exported new right)) "hidden keys"
  for (src,who) in [(left,"X"),(right,"D")] do
    let target := List.replicate 2 ["B","delivery",who]
    test (proj (← legacy old src) barred == target && proj (← run new src nw) barred == target)
      "public handoff"
  test (fails (Law.Handoff.load old ("Keep each trigger separate\n" ++ ow))) "short event"
  test ((← run (new.replace "36a3" "changed provider") both nw) == b) "relabeling"
  IO.println "Identical old exports changed downstream parties. Public events distinguish them and ignore provider names."
  let uk ← read "b/qualification.rules"
  let uf ← read "/qualification.fields"
  let uw ← read "b/qualification.window"
  let extra := uf.replace "Field " "Yes \"fees notice given\" for \"other\", \"file\", \"Council\", \"A\", \"last\"\nField "
  let grouped ← get (Law.Handoff.study uk extra uw 111 111)
  test ((proj grouped "section 9 removes obligation").length == 3 &&
    (proj grouped "obligation remains").isEmpty) "existential group"
  IO.println "The explicitly existential policy groups two fee notices. One unpaid notice suffices in this synthetic extension."
