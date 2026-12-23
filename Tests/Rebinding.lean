import Law.Book
import Law.Estimate
import Law.Text

/-! Bind witnesses separately and compare the two books. A request that
    needs this is too large to check as written, so compare small books
    with every eligible clause rewritten. -/
namespace Tests.Rebinding

open Law

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError s!"rebinding failure · {what}")

private def get [ToString ε] : Except ε α → IO α
  | .ok x => pure x
  | .error e => throw (IO.userError (toString e))

/-- Count the requests that rewrite something. Each must give the same
    answers and grounds with every provision in turn repealed. A faulty
    book must stay faulty. Its first complaint can name another loop. -/
private def rebound (name : String) (b : Book) : IO Nat := do
  let checked ← get b.elaborate
  let mut changed := 0
  for r in b.relations do
    let other := Estimate.rebind b (← get (Estimate.rebindings checked [r.name]))
    if other.relations == b.relations then continue
    changed := changed+1
    let (m,n) ← match b.buildRelations [r.name], other.buildRelations [r.name] with
      | .ok m, .ok n => pure (m,n)
      | .error x, .error y =>
        expect (x == y || x.contains "cycle through" && y.contains "cycle through") s!"{x}, now {y}"
        continue
      | .error x, .ok _ => throw (IO.userError s!"rebinding hid {x} in {name}")
      | .ok _, .error y => throw (IO.userError s!"rebinding caused {y} in {name}")
    expect (m.outputs == n.outputs && m.grounds == n.grounds && m.provisions == n.provisions)
      s!"{name} {r.name} lost an address"
    let labels := (b.relations.flatMap (·.clauses.map Clause.label)).map ([·])
    -- Compare the full explanations, or the refusals.
    let reply := fun (m : Model) (k : Atom) (repeal : List String) =>
      toString (repr ((m.why k {repeal}).mapError toString,(m.ask k {repeal}).mapError toString))
    for k in m.outputs do
      for repeal in [] :: labels do
        expect (reply m k repeal == reply n k repeal) s!"{name} {k} without {repeal}"
  return changed

private def rebinding : IO Unit := do
  let base := "type P = a, b, c
input p(P) open
input q(P,P) closed
vary q(a,b) = first
vary q(b,c) = second
yes q(c,c)
"
  -- A chain, a star, an unused witness, a constant, both sides of a
  -- negation, a count, a clause reference and a positive loop.
  let rules := "define chain(x:P)
  under Chain for y:P, z:P, w:P if q(x,y) and q(y,z) and q(z,w)
  under Constant for y:P, z:P if y = @b and q(x,z) and not p(y)
define star()
  under Star for x:P, y:P, z:P if p(x) and not q(x,y) and q(x,z) and not x = y
  under Unused for x:P, y:P if p(x)
define counted(x:P)
  under Counted for y:P, z:P if count w:P (q(w,y)) >= 2 and q(z,x)
define loop(x:P, y:P)
  under Direct if q(x,y)
  under Through for z:P, w:P if loop(x,z) and loop(z,y) and p(w)
define asks()
  under Asks if applies \"Chain\" chain(@a) or not star()
define top(x:P)
  under Top for y:P if chain(x) and loop(x,y) and not counted(y)
  under Other if asks() and star()
"
  let b ← get (Text.read (base ++ rules))
  expect ((← rebound "small" b) == 6) "a definition was not rebound"
  let loops ← get (Estimate.rebindings (← get b.elaborate) [])
  expect (loops.all fun x => !["Direct","Through"].contains x.clause.label) "rebound a loop"
  -- A private question belongs to its own application.
  let private_ ← get (Text.read (base ++ "define own()
  under Own for x:P, y:P if across some (p(x)) (p(x)) and p(y)
define reader()
  under Reader if own()
"))
  expect ((← get (Estimate.rebindings (← get private_.elaborate) ["reader"])).isEmpty) "moved a private question"
  let mut n := 0
  for entry in ← System.FilePath.readDir "books" do
    if entry.path.extension == some "law" then
      if let .ok b := Text.read (← IO.FS.readFile entry.path) then
        if b.build.isOk then n := n + (← rebound entry.fileName b)
  expect (n > 0) "no book was rebound"

/-- Six people make six witnesses too many, so these requests rebind. -/
private def large : String := "type P = a, b, c, d, e, f
input live(P) closed
yes live(a)
define wide()
  under Wide for u:P, v:P, w:P, x:P, y:P, z:P if u = v and w = x and y = z
define alias()
  under Alias if wide()
"

/-- One true witness must not erase the reference that makes a loop
    invalid. Grounding every witness finds the reference at the others. -/
private def faults : IO Unit := do
  let goal := Atom.mk "goal" []
  for loop in [
      "define bad()\n  under Bad for x:P if live(x) or not bad()\n",
      "define bad()\n  under Bad for x:P if live(x) or not other()\ndefine other()\n  under Other if bad()\n",
      "define bad()\n  under Bad for x:P if live(x) or count y:P (bad()) >= 1\n",
      "define bad()\n  under Bad for x:P if live(x) or other()\ndefine other() when bad()\n  under Other if live(@a)\n",
      "define bad()\n  under Bad for x:P if live(x) or other()\ndefine other()\n  under Other if across some record (bad())\n",
      "define bad()\n  under Bad for x:P if live(x) or other()\ndefine other()\n  under Other if applies \"Bad\" bad()\n"] do
    let b ← get (Text.read (large ++ loop ++ "define goal()\n  under G if wide() and bad()\n"))
    let .error e := b.buildFor [goal] | throw (IO.userError s!"rebinding hid {loop}")
    expect (e.contains "cycle through") e
    -- That request rebinds only the widest clause. Rebind all of them.
    let small := {b with domains := [("P",["a","b"])]}
    expect ((← rebound loop small) > 0) s!"nothing to rebind beside {loop}"

/-- A request keeps the grounds that it explains, and only those. -/
private def demands : IO Unit := do
  let b ← get (Text.read large)
  let (wide,alias) := (Atom.mk "wide" [],Atom.mk "alias" [])
  let .error e := b.buildFor [wide] | throw (IO.userError "dropped a requested ground")
  expect (e.contains "witness bindings") e
  for k in [wide,alias] do
    let m ← get (b.buildFor [k] (explain := false))
    expect ((← get (m.ask k)) == .result true && m.grounds.isEmpty) s!"{k} without its grounds"
    expect ((← get (m.ask k {repeal := ["Wide"]})) == .result false) "lost a provision switch"
    expect (m.why k).toOption.isNone "explained an answer without its grounds"
    let rows ← get (b.value (.count "p" "P" (.call ⟨k.name,[]⟩)))
    expect (rows.map Prod.fst == [6]) s!"counted {k} as {rows.map Prod.fst}"

/-- Rewrite no more than the request needs. -/
private def selection : IO Unit := do
  let names := String.intercalate ", " ((List.range 500).map fun i => s!"n{i}")
  -- As written, the second clause expands one witness in 500. Bound
  -- separately, it alone would exceed the quantifier branches.
  let b ← get (Text.read s!"type P = a, b, c, d, e, f
type N = {names}
input seen(N) closed
yes seen(n1)
yes seen(n2)
define wide()
  under Wide for u:P, v:P, w:P, x:P, y:P if u = v and w = x and y = @a
define fixed(h:N)
  under Fixed for a:N if a = @n1 and seen(h) and some b:N (seen(b) and not b = a)
define unread()
  under Unread for x:P, y:P if x = y
define goal()
  under Goal if wide() and fixed(@n1)
")
  let goal := Atom.mk "goal" []
  expect ((← get ((← get (b.buildFor [goal])).ask goal)) == .result true) "lost the constant filter"
  let checked ← get b.elaborate
  let demand : Estimate.Demand := {reads := ["goal"]}
  let keep ← get (Estimate.focus checked demand)
  let some other ← get (Estimate.factor checked none demand keep.contains)
    | throw (IO.userError "nothing fits")
  let changed := (b.relations.zip other.relations).filter fun (x,y) => x != y
  expect (changed.map (·.1.name) == ["wide"]) s!"rewrote {changed.map (·.1.name)}"

/-- The clause that saves most can exhaust another limit. Splitting A
    saves 253,952 bindings and needs 128,960 more quantifier branches,
    which C has left too few of. The small clauses are enough. -/
private def scarce (branches : Nat) (small : List String) : IO Unit := do
  let roster := fun (p : String) (n : Nat) =>
    String.intercalate ", " ((List.range n).map fun i => s!"{p}{i}")
  let b ← get (Text.read (s!"type N = {roster "n" 31}
type P = {roster "p" 64}
type Q = {roster "q" 2}
type R = {roster "r" 16}
type S = {roster "s" branches}
input live(Q) closed
yes live(q1)
define c()
  under C if some u:P (some v:P (some s:S (u = v)))
" ++ String.join (small.map fun name => s!"define {name}()
  under {name.toUpper} for x:R, y:R, z:R if x = y and y = z
") ++ s!"define a(h:N)
  under A for u:P, v:P if (u = v or some s:Q (live(s))) and c() and {String.intercalate " and " (small.map (· ++ "()"))}
"))
  let k := Atom.mk "a" ["n0"]
  expect ((← get ((← get (b.buildFor [k])).why k)).length == 4096) "lost a ground"
  expect ((← get ((← get (b.buildFor [k] (explain := false))).ask k)) == .result true)
    "refused an answer that it can explain"
  if small.length == 1 then
    -- Even without the attempt that keeps the grounds of A, the choice
    -- has to weigh both limits.
    let checked ← get b.elaborate
    let some other ← get (Estimate.factor checked none ⟨[],[]⟩ (fun _ => true))
      | throw (IO.userError "spent a scarce limit")
    let changed := (b.relations.zip other.relations).filter fun (x,y) => x != y
    expect (changed.map (·.1.name) == small) s!"rewrote {changed.map (·.1.name)}"

/-- Whatever the limits, an answer fits if its explanation does. -/
private def tighter (b : Book) : IO Nat := do
  let checked ← get b.elaborate
  let mut fits := 0
  for r in b.relations do
    for witnesses in [0,4,8,16,32] do
      for quantified in [0,4,8,16,32] do
        let budget : Estimate.Budget := {witnesses, quantified}
        let try_ := fun explains => Estimate.factor checked none ⟨[r.name],explains⟩ (fun _ => true) budget
        if (← get (try_ [r.name])).isSome then
          fits := fits+1
          expect (← get (try_ [])).isSome s!"explains {r.name} but cannot answer it"
  return fits

/-! Random books over two values. Three facts are open or disputed. Most
    definitions read each other, so many of the books are invalid. -/

private abbrev Random := StateM StdGen

private def below (n : Nat) : Random Nat := modifyGet fun g => randNat g 0 (n-1)

private def pick (xs : List String) : Random String := return xs.getD (← below xs.length) ""

private def callTo (names vars : List String) : Random String := do
  let name ← pick names
  let n := if name == "q" then 2 else if ["p","g","h"].contains name then 1 else 0
  let args ← (List.range n).mapM fun _ => pick (vars ++ ["@a","@b"])
  return s!"{name}({String.intercalate "," args})"

private def defined := ["f","g","h","k"]

private def condition (vars : List String) (questions : Bool) : Nat → Random String
  | 0 => do
    let call ← callTo (["p","q","p","q"] ++ defined) vars
    match ← below 5 with
    | 0 => return s!"not {call}"
    | 1 => if vars.isEmpty then return call else return s!"{← pick vars} = {← pick (vars ++ ["@a","@b"])}"
    | _ => return call
  | d+1 => do
    let one := condition vars questions d
    let bound := condition (s!"v{d}" :: vars) questions d
    match ← below 12 with
    | 0 => return s!"({← one} and {← one})"
    | 1 | 2 | 3 => return s!"({← one} or {← one})"
    | 4 => return s!"not ({← one})"
    | 5 => return s!"(some v{d}:P ({← bound}))"
    | 6 => return s!"count v{d}:P ({← bound}) {← pick [">=","<=","="]} {← pick ["1","2"]}"
    | 7 =>
      if !questions then one else
      return s!"across some (p({← pick ("@a" :: vars)})) ({← callTo defined vars})"
    | 8 =>
      if !questions then one else
      let call ← callTo defined vars
      return s!"applies \"{call.take 1}0\" {call}"
    | _ => one

private def book : Random String := do
  let mut out := "type P = a, b\ninput p(P) open\ninput q(P,P) closed\nvary q(a,b) = first\nyes q(b,b)\n"
  for name in defined do
    let head := if ["g","h"].contains name then ["x"] else []
    out := out ++ s!"define {name}({String.intercalate "," (head.map (· ++ ":P"))})"
    if (← below 6) == 0 then out := out ++ s!" when {← callTo ("p" :: defined) head}"
    out := out ++ "\n"
    for i in [0:1+(← below 2)] do
      let ws := ["y","z","w"].take (← below 4)
      let questions := (← below 5) == 0
      let parts ← (List.range (1+(← below 2))).mapM fun _ => condition (head ++ ws) questions 1
      let binds := if ws.isEmpty then "" else " for " ++ String.intercalate ", " (ws.map (· ++ ":P"))
      out := out ++ s!"  under {name}{i}{binds} if {String.intercalate " and " parts}\n"
  return out

private def generated : IO Unit := do
  let mut n := 0
  let mut fits := 0
  for seed in [0:250] do
    let text := (book.run (mkStdGen (1000003*seed))).1
    if let .ok b := Text.read text then
      if b.elaborate.isOk then
        n := n + (← rebound text b)
        fits := fits + (← tighter b)
  expect (fits > 0) "no request fits a tighter budget"
  expect (n > 250) s!"only {n} generated requests were rebound"

def run : IO Unit := do
  rebinding
  faults
  demands
  selection
  scarce 48 ["b"]
  -- Here splitting A comes closest at first and then nothing helps.
  scarce 34 ["b","d"]
  generated
  IO.println "rebinding · equal answers and grounds, loops, separate demands, choice of clauses and generated books"

end Tests.Rebinding
