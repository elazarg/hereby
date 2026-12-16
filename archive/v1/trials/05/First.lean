import Law.Questions

namespace TrialFive
open Law.Rel Law.Fields Law.Questions

def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def input (name : String) := IO.FS.readFile ("trials/05/" ++ name)

def client (policy : Policy) (name : String) :
    IO (Document policy × File × List Case) := do
  let src ← input (name ++ ".rules")
  let doc ← get (Law.Rel.load src policy)
  let raw ← input (name ++ ".fields")
  let f := (← get (Law.Fields.load raw)).file
  expect (doc.body.render ++ "\n" == src && f.text ++ "\n" == raw) "recovery"
  let rs ← get (Law.Fields.evaluate doc f)
  return (doc,f,rs)

def expense (fs : List Field) (rs : List Case) (name : String) (fine : Bool)
    (t : Target) : IO Nat := do
  let p := problem fs fine name t
  let some opt := p.minimum rs | throw (IO.userError "no plan")
  return opt.cost

def names := ["A","B","C"]

def byMask (mask : Nat) := names.zipIdx.filterMap fun (x,i) =>
  if mask.testBit i then some x else none

def notify := "must communicate the change"
def inform := "must inform subject about recipient"
def link := "controller changed subject data"
def measures := ["rectification under Article 16","erasure under Article 17(1)",
  "restriction under Article 18"]

def simulate (d : Document pol) (r : Record) (facts : List Atom) : IO (List Hit) := do
  let base := {r with fixed := r.fixed ++ facts.map (·,true)}
  base.check d.body |> get
  get (run d base.frame (base.lookup []))

def article : IO Unit := do
  let (d,f,rs) ← client .roles "gdpr"
  let (template,_) ← get (compile d.body f)
  let base := {template with fixed := template.fixed.filter (fun (a,_) =>
    a.name == link || a.name == "disclosed to")}
  let mut total := 0
  let mut pairs := 0
  for action in measures ++ ["other"] do
    for subset in [0:8] do
      for profile in [0:8] do
        let audience := byMask subset
        let impossible := if profile.testBit 0 then ["A"] else []
        let undue := if profile.testBit 1 then ["A","C"] else []
        let request := profile.testBit 2
        let relevant := action != "other"
        let facts : List Atom :=
          (if relevant then [⟨action,["correction"]⟩] else []) ++
          (audience.map (fun x => Atom.mk "disclosed to" ["file",x])) ++
          (impossible.map (fun x => Atom.mk "impossible to communicate" ["correction",x])) ++
          (undue.map (fun x => Atom.mk "disproportionate effort" ["correction",x])) ++
          (if request then [⟨"requested recipient information",["Noa","correction"]⟩] else [])
        let hits ← simulate d base facts
        let actual := hits.map Hit.conclusion
        let reachable := audience.filter fun x => !(impossible ++ undue).contains x
        let expected := if !relevant then [] else
          (reachable.map (fun x => Atom.mk notify ["Office","correction",x])) ++
          (if request then audience.map (fun x => Atom.mk inform ["Office","Noa","correction",x]) else [])
        expect (sameSet expected actual && expected.length == actual.length)
          s!"GDPR failed on {action}/{subset}/{profile}"
        total := total+1
        pairs := pairs + expected.length
  let orphan := {template with fixed := template.fixed.filter (fun (a,_) => a.name != link)}
  expect ((← simulate d orphan [⟨"disclosed to",["file","B"]⟩]).isEmpty) "missing controller"
  let projected := rs.map fun x => (x.outcomes.filter (·.name == notify)).map
    (fun a => a.args.getLast?.getD "")
  expect (projected == [["A","B"],["A"],["B"]]) "field results"
  for rel in [notify,inform] do
    expect ((← expense f.fields rs rel true .existsResult) == 0 &&
      (← expense f.fields rs rel true .tuples) == 2 &&
      (← expense f.fields rs rel false .tuples) == 1) "GDPR costs"
  IO.println s!"Article 19. {total} records and {pairs} recipient duties agreed. Unlinked change gave no duty."
  IO.println "Two of three recipients. Some duty costs 0. Exact lists cost 1 field or 2 memberships."

def qualifies := "witness requirement satisfied or treated as satisfied"
def fallback := "6110(c)(2) intent"
def intent := "proponent clearly and convincingly established testamentary intent at signing"
def sees := "present and observing"
def understands := "understands this is the testator's will"
def observed := ["signing observed","signature acknowledged","will acknowledged"]
def grounds := ["6110(c)(1) signing","6110(c)(1) acknowledgment of signature",
  "6110(c)(1) acknowledgment of will"]

def records (r : Record) (kind : Nat) (attend : Names) (proof : Bool) : Record :=
  let other := r.fixed.filter fun (a,_) => !observed.contains a.name
  let facts :=
    (if let some k := observed[kind]? then [(Atom.mk k ["W","meeting"],true)] else []) ++
    attend.map (fun x => (Atom.mk sees ["meeting",x],true)) ++
    (if proof then [(Atom.mk intent ["W","S"],true)] else [])
  {r with fixed := other ++ facts}

def expectedBasis (kind : Nat) (eligible : Names) (attending : Names) (proof : Bool) : Names :=
  let qualified := eligible.filter (attending.contains ·)
  if kind < 3 && qualified.eraseDups.length ≥ 2 then [grounds[kind]?.getD ""]
  else if proof then [fallback] else []

def witness : IO Unit := do
  let (d,f,rs) ← client .sorts "will"
  expect ((Law.Rel.load d.body.render .roles).toOption.isNone) "pinned role surprise"
  let (base,_) ← get (compile d.body f)
  let mut fails := 0
  let mut total := 0
  for kind in [0:4] do
    for mask in [0:8] do
      for proof in [false,true] do
        let audience := byMask mask
        let want := expectedBasis kind ["A","B"] audience proof
        let r := records base kind audience proof
        let hits ← simulate d r []
        let actual := (hits.map Hit.label).eraseDups
        expect (actual.isEmpty == want.isEmpty && hits.all
          (fun h => h.conclusion == Atom.mk qualifies ["W"])) "wrong substantive result"
        if actual != want then
          expect (actual == want ++ [fallback] && want.length == 1) "unexpected discrepancy"
          fails := fails + 1
        total := total+1
  let signed := records base 0 names false
  let earlyTimes := signed.frame.times.map fun (k,t) => (k,if k.2 == "ink C" then 4 else t)
  let early := {signed with frame := {signed.frame with times := earlyTimes}}
  expect ((← simulate d early []).length == 6) "three distinct people"
  let confused := {signed with fixed := signed.fixed.filter fun (a,_) =>
    !(a.name == understands && a.args == ["W","B"])}
  expect ((← simulate d confused []).isEmpty) "missing understanding"
  let duplicate := {signed with fixed := signed.fixed.filter fun (a,_) =>
    !(a.name == "witness signed" && a.args == ["W","B","ink B"])}
  expect ((← simulate d duplicate [⟨"witness signed",["W","A","ink B"]⟩]).isEmpty)
    "one witness signed twice"
  let frame := {base.frame with domains := base.frame.domains.map fun (k,xs) =>
    (k,if k == "occurrences" then "later"::xs else xs)}
  let separate := records {base with frame := frame} 1 ["A"] false
  expect ((← simulate d separate [⟨"signature acknowledged",["W","later"]⟩,
    ⟨sees,["later","B"]⟩]).isEmpty) "merged separate occasions"
  let sigFrame := {base.frame with domains := base.frame.domains.map fun (k,xs) =>
    (k,if k == "testator signatures" then "another"::xs else xs)}
  expect ((← simulate d {base with frame := sigFrame}
    [⟨intent,["W","another"]⟩]).isEmpty) "wrong signing"
  expect ((rs.filter (fun c => !c.hits.isEmpty)).length == 4 &&
    (← expense f.fields rs qualifies true .tuples) == 2 &&
    (← expense f.fields rs qualifies false .grounds) == 2) "will fields"
  IO.println s!"Section 6110(c). All {total} substantive results agreed. {fails}/{total} incorrect basis sets."
  IO.println "Three observers, understanding, repeated signer, split occasions and unrelated proof checked."
  IO.println "Four of six field records supported a result. Both question menus need two in the worst case."

end TrialFive

def main : IO Unit := do
  TrialFive.article
  TrialFive.witness
