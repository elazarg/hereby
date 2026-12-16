import Law.Questions

open Law.Rel Law.Fields Law.Questions

def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def expect (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def read (s : String) := IO.FS.readFile ("trials/" ++ s)

def cost (f : File) (rs : List Case) (fine : Bool) (relation : String) (t : Target) :
    IO Nat := do
  let p := problem f.fields fine relation t
  let some opt := p.minimum rs | throw (IO.userError "missing plan")
  if opt.cost > 0 then expect (!(p.starts rs opt.cost).isEmpty) "missing initial step"
  return opt.cost

def profiles : IO Unit := do
  let mut total := 0
  for n in [1:7] do
    let xs := (List.range n).map toString
    let masks := List.range (2^n)
    let allSets := masks.map fun m =>
      xs.zipIdx.filterMap fun (x,i) => if m.testBit i then some x else none
    for s in [Shape.one,.optional,.any] ++ (List.range (n+2)).map Shape.exactly do
      let want := allSets.filter fun ys =>
        match s with
        | .one => ys.length == 1
        | .optional => ys.length ≤ 1
        | .any => true
        | .exactly k => ys.length == k
      let actual := choices s xs
      expect (sameSet actual want && actual.length == want.length) "Boolean enumeration"
      total := total + 1
  IO.println s!"{total} profiles through six candidates matched direct mask enumeration."

def probe (name rules record : String) : IO (Document .roles × File × List Case) := do
  let d ← get (Law.Rel.load (← read ("04/" ++ rules ++ ".rules")))
  let legacy ← read ("04/" ++ record ++ ".record")
  let raw ← read ("05/" ++ name ++ ".fields")
  let f := (← get (Law.Fields.load raw)).file
  expect (f.text ++ "\n" == raw) "field document"
  let rs ← get (Law.Fields.evaluate d f)
  let old ← get (Law.Rel.evaluate d (← get (readRecord legacy)))
  expect (sameSet (old.map Row.hits) (rs.map Case.hits) && old.length == rs.length)
    "legitimate outcomes and supports"
  let [c,h] := old | throw (IO.userError "two legacy rows expected")
  expect (distance c h == 2) "two changed bits"
  let [a,b] := rs | throw (IO.userError "two records expected")
  expect (a.evidence.selected.length == 1 && a.evidence.selected != b.evidence.selected)
    "one changed value"
  IO.println s!"{name} matched both records including hits. Bytes {legacy.utf8ByteSize} to {raw.utf8ByteSize}. Distance 2 bits to 1 field."
  return (d,f,rs)

def desk : IO Unit := do
  let (d,f,rs) ← probe "desk" "desk" "desk"
  let rel := "delivery credited"
  expect ((← cost f rs true rel .existsResult) == 0 && (← cost f rs true rel .tuples) == 1)
    "desk question"
  let (_,g,gs) ← probe "german" "bgb" "bgb"
  let grant := "authority conferred under this section"
  expect ((← cost g gs true grant .tuples) == 0 && (← cost g gs true grant .grounds) == 1)
    "grant and grounds"
  let optional ← get (Law.Fields.load (f.text.replace "choose one" "choose at most one"))
  let maybe ← get (Law.Fields.evaluate d optional.file)
  expect (maybe.length == 3 && maybe.any (·.hits.isEmpty) &&
    (← cost optional.file maybe true rel .existsResult) == 2) "lack of delivery"
  let both ← get (Law.Fields.load (f.text.replace "choose one" "choose any subset"))
  let sets ← get (Law.Fields.evaluate d both.file)
  expect (sets.length == 4 && sets.any (·.hits.length == 2)) "joint delivery"
  let base ← read "05/accounts.rules"
  let sorted ← get (Law.Rel.load base .sorts)
  expect ((Law.Rel.load base .roles).toOption.isNone) "role reuse"
  expect ((← get (Law.Fields.evaluate sorted f)).map Case.outcomes == rs.map Case.outcomes)
    "one person in two roles"
  let noAda := {f with base := f.base.replace "Yes \"has an account\" for \"Ada\"" "No \"has an account\" for \"Ada\""}
  expect ((← get (Law.Fields.evaluate sorted noAda)).all (·.hits.isEmpty)) "sender matters"
  let [col] := f.fields | throw (IO.userError "wrong count")
  for invalid in [
    {f with fields := [col,{col with name := "overlapping"}]},
    {f with fields := [{col with shape := .exactly 3}]},
    {f with fields := [{col with people := ["Ada","Ada"]}]},
    {f with fields := [{col with people := ["nobody"]}]},
    {f with fields := [{col with role := "sender"}]},
    {f with fields := [{col with people := ["Ada"]}]},
    {f with base := f.base ++ "\nNo \"delivered to\" for \"letter\", \"Ada\""},
    {f with base := f.base ++ "\nOpen \"O\" on \"delivered to\" for \"letter\", \"Ben\""}] do
    expect ((Law.Fields.evaluate d invalid).toOption.isNone) "accepted invalid field"
  let evalText := fun (s : String) => do
    let p ← Law.Fields.load s
    Law.Fields.evaluate d p.file
  for bad in [f.text.replace "choose one" "choose some", f.text ++ "\n\n",
      f.text.replace "Field " "Field  ", f.text.replace "one of" "exactly 01 of"] do
    expect ((evalText bad).toOption.isNone) "accepted malformed text"
  let linked := (← get (Law.Fields.load (← read "05/linked.fields"))).file
  let independent ← get (Law.Fields.evaluate d linked)
  let aligned ← get (Law.Rel.evaluate d (← get (readRecord (← read "05/linked.record"))))
  let samePerson := fun (xs : List Atom) => (xs.map (·.args[2]?)).eraseDups.length == 1
  expect (aligned.length == 2 && aligned.all (fun r => samePerson r.outcomes) &&
    independent.length == 4 && (independent.filter (fun r => samePerson r.outcomes)).length == 2)
    "cross-field constraint"
  IO.println "Linked deliveries. Two valid records. Independent fields admitted four."

/-- For n distinct possible recipients, unasked candidates cannot be
    distinguished on an all-negative path. With no non-delivery possibility
    the last remaining candidate can be inferred. -/
def budgets : IO Unit := do
  for n in [1:6] do
    for absent in [false,true] do
      let options := if absent then List.range (n+1) else List.range n
      let fine : Problem Nat Nat Bool :=
        ⟨List.range n,fun q x => q == x,fun x y => x == y⟩
      let whole : Problem Nat Unit Nat := ⟨[()], fun _ x => x,fun x y => x == y⟩
      let some a := fine.minimum options | throw (IO.userError "no membership result")
      let some b := whole.minimum options | throw (IO.userError "no field result")
      expect (a.cost == options.length-1 && b.cost == min 1 (options.length-1)) "access bound"
  let impossible : Problem Nat Unit Bool := ⟨[()],fun _ _ => true,fun x y => x == y⟩
  expect ((impossible.minimum [0,1]).isNone) "invented access"
  -- One selector bit and one of two data bits. No fixed pair of
  -- observations works. The selector followed by the right bit works.
  let target := fun x : Nat => x.testBit (if x.testBit 0 then 2 else 1)
  let p : Problem Nat Nat Bool := ⟨[0,1,2], fun i x => x.testBit i,fun x y => target x == target y⟩
  let rs := List.range 8
  let some opt := p.minimum rs | throw (IO.userError "no adaptive result")
  expect (opt.cost == 2 && p.starts rs 2 == [0]) "adaptive strategy"
  for i in p.menu do
    for j in p.menu do
      expect (rs.any fun x => rs.any fun y => x.testBit i == y.testBit i &&
        x.testBit j == y.testBit j && target x != target y) "fixed pair suffices"
  IO.println "Identity costs matched 10 lower bounds. Adaptive questions 2, fixed questions 3."

#print axioms Law.Fields.choices_iff
#print axioms Law.Fields.injective
#print axioms Law.Questions.Problem.exact
#print axioms Law.Questions.Problem.certify

def main : IO Unit := do
  profiles
  desk
  budgets
