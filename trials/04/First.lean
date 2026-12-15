import Law.Alternatives
import Law.Edits

/-! First test clients, before any repair. -/
namespace TrialFour
open Law.Rel

def get (v : Except String α) : IO α :=
  match v with
  | .ok x => pure x
  | .error s => throw (IO.userError s)

def expect (v : Bool) (s : String) : IO Unit := unless v do throw (IO.userError s)

def input (base : String) := IO.FS.readFile ("trials/04/" ++ base)

def read (base : String) : IO (Document .roles × Record) := do
  let s ← input (base ++ ".rules")
  let d ← get (load s)
  expect (d.body.render ++ "\n" == s) "round trip"
  let r ← get (readRecord (← input (base ++ ".record")))
  IO.println base
  IO.println (mutations d.body)
  return (d,r)

def removeFacts (r : Record) (names : Names) :=
  {r with fixed := r.fixed.filter fun (a,_) => !names.contains a.name}

def german : IO Unit := do
  let (d,r) ← read "bgb"
  let limited ← get (evaluate d r)
  let free ← get (evaluate d {r with limits := []})
  let grant := "authority conferred under this section"
  let grantAtom : Atom := ⟨grant,["Pat","Alex","T"]⟩
  let exempt : Atom := ⟨"transaction form need not be copied",["D","T","F"]⟩
  let direct : List Answers := [[("to agent",false),("to third party",true)],
    [("to agent",true),("to third party",false)]]
  expect (limited.map Row.answers == direct && limited.all (supports grantAtom) &&
    free.map (supports grantAtom) == [false,true,true,true]) "two routes"
  expect (limited.map (fun row => row.hits.head?.map Hit.label) ==
    [some "BGB 167(1) third party",some "BGB 167(1) agent"]) "route identity"
  let other := {r with disputed := r.disputed.map fun (a,k) =>
    if k == "to agent" then (a,k) else ({a with args := ["D","Kim"]},k)}
  let variants ← get (evaluate d other)
  let some w ← get (contrast variants (supports grantAtom))
    | throw (IO.userError "lost third-party contrast")
  expect (distance w.yes w.no == 2) "bad paired contrast"
  let mut grants := 0
  let mut forms := 0
  for mask in [0:64] do
    let mut base := {r with disputed := [], limits := []}
    if !mask.testBit 0 then base := removeFacts base ["declares appointment"]
    if !mask.testBit 1 then base := removeFacts base ["form prescribed"]
    if !mask.testBit 2 then
      base := {base with fixed := base.fixed.filter fun (a,_) =>
        a.name != "representation intended before" || a.args.head? != some "T"}
    let people := ["Alex","Dana","Kim"]
    let delivered := people.zipIdx.filterMap fun (x,i) =>
      if mask.testBit (3+i) then some x else none
    let receipts := delivered.map fun x => (Atom.mk "communicated to" ["D",x],true)
    let [row] ← get (evaluate d {base with fixed := base.fixed ++ receipts})
      | throw (IO.userError "not a fixed record")
    let targets := if mask.testBit 2 then ["Alex","Dana"] else ["Alex"]
    let ok := mask.testBit 0 && delivered.any (targets.contains ·)
    let form := mask.testBit 0 && mask.testBit 1
    let expected := (if ok then [grantAtom] else []) ++ (if form then [exempt] else [])
    expect (row.outcomes == expected) s!"BGB case {mask}"
    if ok then grants := grants+1
    if form then forms := forms+1
  IO.println s!"BGB matched all 64 records, {grants} grants, {forms} form results."
  IO.println "Single recipient. 2/2 with constraints, 3/4 independent. Kim instead of Dana gives 1/2."

def notice := "acceptance notice delivered to"
def knowledge := "learned of section 6(a) acceptance"
def withdrawal := "withdrawal delivered to"
def outcome : Atom := ⟨"may withdraw by this notice",["Noa","sale","W"]⟩

/-- Three possible observations of the same type, for one sale. Their
    timestamp is their index. No assumption about the order of the list. -/
def timed (r : Record) (kind : String) (mask t : Nat) : Record := Id.run do
  let indices := [2,0,1]
  let f := r.frame
  let times := (("withdrawal deliveries","W"),t) ::
    indices.map (fun i => (("acceptance events",toString i),i))
  let domains := f.domains.map fun (k,xs) =>
    (k,if k == "acceptance events" then indices.map toString else xs)
  let observations := indices.filterMap fun i =>
    if mask.testBit i then some (Atom.mk kind [toString i,"sale","Tal"],true) else none
  let base := removeFacts r [notice,knowledge]
  return {base with frame := ⟨domains,times⟩, fixed := base.fixed ++ observations}

def reference (mask t : Nat) : Bool :=
  match [0,1,2].find? (mask.testBit ·) with
  | none => false
  | some first => t ≤ first

def single (d : Document pol) (r : Record) : IO Bool := do
  let [row] ← get (evaluate d r) | throw (IO.userError "expected one case")
  return supports outcome row

def replaceValue (r : Record) (name : String) (i : Nat) (value : String) : Record :=
  {r with fixed := r.fixed.map fun (a,b) =>
    if a.name == name then ({a with args := a.args.set i value},b) else (a,b)}

def addOtherAcceptance (r : Record) : Record :=
  {r with frame := {r.frame with domains := r.frame.domains.map fun (key,xs) =>
    (key,if key == "acceptances" then "other"::xs else xs)}}

def israel : IO Unit := do
  let (d,r) ← read "il"
  let mut misses := 0
  let mut uniqueCases := 0
  for kind in [notice,knowledge] do
    for mask in [0:8] do
      for t in [0:3] do
        let q := timed r kind mask t
        let actual ← single d q
        let expected := reference mask t
        if mask == 0 || [1,2,4].contains mask then
          expect (actual == expected) "single endpoint"
          uniqueCases := uniqueCases + 1
        if actual != expected then
          expect (actual && !expected) "unexpected loss"
          misses := misses+1
    let good := addOtherAcceptance (timed r kind 2 1)
    expect (← single d good) "equal times"
    for bad in [replaceValue good withdrawal 1 "Noa",
      replaceValue good "withdrawal sent by" 1 "Tal",
      replaceValue good "withdrawal concerns" 1 "other",
      replaceValue good kind 1 "other", replaceValue good kind 2 "Noa",
      removeFacts good ["acceptance between"]] do
      expect (!(← single d bad)) "wrong identity or missing acceptance"
  let good := timed r notice 2 1
  let wrong := replaceValue good withdrawal 1 "Noa"
  let key := "\"withdrawal delivered to\" for \"withdrawal\", \"offeror\""
  let swapped := key.replace "\"offeror\"" "\"offeree\""
  let one := d.body.render.replace ("  require " ++ key) ("  require " ++ swapped)
  expect ((load one).toOption.isNone) "role mismatch"
  let lax ← get (load one .sorts)
  let consistent ← get (load (d.body.render.replace key swapped))
  expect (!(← single lax good) && (← single lax wrong) &&
    !(← single consistent good) && (← single consistent wrong)) "recipient error"
  expect (← single d r) "duplicate did not expose the failure"
  IO.println s!"IL matched {uniqueCases} empty/single observations and 12 identity or missing-premise controls."
  IO.println s!"IL missed {misses}/48 timing records against the earliest matching observation."
  IO.println "The second copy at 4 made withdrawal at 3 pass despite first receipt at 2."
  IO.println "A consistent recipient change passes role checking and reverses both test answers."

end TrialFour

def main : IO Unit := do
  TrialFour.german
  TrialFour.israel
