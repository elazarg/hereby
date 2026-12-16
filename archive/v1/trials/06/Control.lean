import Law.Protocol
open Law.Rel Law.Fields Law.Questions Law.Procedure

def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def read (s : String) := IO.FS.readFile ("trials/" ++ s)

/-- A second calculation using bottom-up minimax over the entire legal tree. -/
def audit (p : PolicyDoc) (s : State) (fuel : Nat) : IO (List (Option Nat) × Nat) := do
  let mut count := 1
  let mut edges := #[]
  for m in s.menu do
    let mut children := #[]
    for r in m.replies s do
      match fuel with
      | 0 => throw (IO.userError "one-use violation")
      | n+1 =>
        let s' ← get (s.play ⟨m.name,r⟩)
        expect (!s'.records.isEmpty && !s'.menu.contains m) "empty or repeated step"
        if m.other.contains r then expect (s.records == s'.records) "non-answer"
        let (v,k) ← audit p s' n
        count := count + k
        children := children.push v
    expect (!children.isEmpty) "dead action"
    edges := edges.push children
  let mut values := []
  for (goal,i) in [Goal.know,.finish].zipIdx do
    let mut prices := []
    if done p goal s then prices := [0]
    for children in edges do
      let costs := children.toList.filterMap (fun v => v[i]?.join)
      if costs.length == children.size then prices := (1 + costs.foldl max 0) :: prices
    let v := prices.min?
    expect (cost p goal s == v) "minimax disagreement"
    values := values ++ [v]
  return (values,count)

def testCase (name : String) (will : Bool) (know finish : Option Nat) :
    IO (PolicyDoc × State) := do
  let steps ← read ("06/" ++ name ++ ".steps")
  let (p,s) ← get (prepare (← read (if will then "05/revised.rules" else "04/desk.rules"))
    (← read (if will then "05/will.fields" else "05/desk.fields"))
    steps (if will then .sorts else .roles))
  expect (p.text ++ "\n" == steps) "canonical form"
  let (values,n) ← audit p s s.remaining.length
  expect (values == [know,finish]) name
  let fmt := fun x : Option Nat => (x.map toString).getD "impossible"
  IO.println s!"{name} — {n} histories, know {fmt know}, determine or close {fmt finish}"
  return (p,s)

def fails (x : Except String α) := match x with
  | .ok _ => false
  | .error _ => true

def main : IO Unit := do
  let (_,locked) ← testCase "unavailable" false none none
  let (_,r) ← testCase "registry" false (some 2) (some 2)
  let (p,s) ← testCase "referral" false none (some 2)
  let (_,a) ← testCase "indirect" true (some 3) (some 3)
  let (_,b) ← testCase "direct" true none none
  let static : Problem Case Question Names :=
    ⟨[.member "delivery" "Ada"],query,agree p.relation p.target⟩
  expect (locked.records == s.records && r.records == s.records &&
    (static.minimum s.records).map (·.cost) == some 1) "static comparison"
  let x ← get (s.play ⟨"holder","refused"⟩)
  let y ← get (s.play ⟨"holder","no reply"⟩)
  expect (x.records == y.records && x.remaining == y.remaining &&
    x.menu.map Step.name == ["register"] && y.menu.isEmpty &&
    p.routes x == [] && p.routes y == ["refer to the panel"] &&
    !p.known y && cost p .finish y == some 0) "two non-answers"
  IO.println "Same two records and unspent steps. Refusal opens the register. Silence permits referral."
  let u ← get (a.play ⟨"A","no"⟩)
  let v ← get ((← get (b.play ⟨"C","declined"⟩)).play ⟨"A","no"⟩)
  expect (u.records == v.records && u.records.length == 2 &&
    (u.menu.map Step.name).contains "intent record" &&
    !(v.menu.map Step.name).contains "intent record") "testimony or inference"
  IO.println "A absent entails C present. It supplies no reply from C."
  expect (fails (s.play ⟨"register","yes"⟩) && fails (x.play ⟨"holder","yes"⟩) &&
    fails (s.play ⟨"holder","typo"⟩) && fails (u.play ⟨"B","no"⟩)) "invalid traces"
  let rules ← read "04/desk.rules"
  let fields ← read "05/desk.fields"
  for (old,new) in [("Ada","missing"),("refused\"","yes\""),("Ask","ask"),
      ("after \"holder","after \"missing"),("returns \"refused","returns \"wrong"),
      ("register","holder"),("delivery credited","fake"),("  after"," after")] do
    expect (fails (prepare rules fields (p.text.replace old new))) ("invalid edit " ++ new)
  IO.println "Rejected 4 bad traces and 8 invalid edits."

#print axioms Law.Procedure.optimal
#print axioms Law.Procedure.impossible
#print axioms Law.Procedure.nonanswer
#print axioms Law.Procedure.needs_history
#print axioms Law.Procedure.injective
