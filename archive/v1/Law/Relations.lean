import Law.Relations.Validation

/-! Evaluate a validated program against a frame and a fact lookup. -/
namespace Law.Rel
open Draft

abbrev Env := List (String × String)

structure Frame where
  domains : List (String × Names)
  times : List ((String × String) × Nat) := []
  deriving Repr, DecidableEq

/-- A coordinate is a role name. Different roles may take the same value. -/
def product : List (String × Names) → List Env
  | [] => [[]]
  | (k,xs) :: more =>
    let rest := product more
    xs.flatMap fun x => rest.map ((k,x) :: ·)

def bindColumns (p : Program) (f : Frame) (label : String) (fixed : Names) :
    Names → Nat → Except String (List (String × Names))
  | [], _ => .ok []
  | k :: roles, n => do
    let d ← p.domain k
    let some xs := f.domains.lookup d | throw s!"missing domain {d}"
    let next := if fixed.contains k then n else n * xs.length
    if next > 65536 then throw s!"too many assignments in {label}"
    return (k,xs) :: (← bindColumns p f label fixed roles next)

def bindRoles (p : Program) (f : Frame) (roles : Names) (label : String) : Except String (List Env) :=
  (bindColumns p f label [] roles 1).map product

def bind (p : Program) (f : Frame) (r : Rule) := bindRoles p f r.vars r.label

def value (env : Env) (k : String) : Except String String :=
  needSome s!"unbound role {k}" (env.lookup k)

def ground (env : Env) (a : Atom) : Except String Atom := do
  return ⟨a.name,← a.args.mapM (value env)⟩

def moment (p : Program) (f : Frame) (env : Env) (k : String) : Except String Nat := do
  let key := (← p.domain k, ← value env k)
  needSome s!"missing time for {key}" (f.times.lookup key)

abbrev Lookup := Atom → Except String Bool

/-- Fix every other argument. Query the whole column, even after exceeding
    a bound, so an undecided tuple can never be treated as absent. -/
def countColumn (ask : Lookup) (values : Names) (env : Env) (role : String) (a : Atom) :
    Except String Nat :=
  values.eraseDups.foldlM (fun n x => do
    if ← ask (← ground ((role,x) :: env) a) then return n+1
    return n) 0

def keep (t : Nat) (times : List Nat) := times.all (fun u => decide (t ≤ u))

def viewed (p : Program) (frame : Frame) (raw : Lookup) (a : Atom) : Except String Bool := do
  if !(← raw a) then return false
  let some v := p.views.find? (·.relation == a.name) | return true
  let some sig := p.inputs.find? (·.name == a.name) | throw "missing relation"
  let i := sig.args.idxOf v.clock
  let some x := a.args[i]? | throw "missing clock"
  let dom ← p.domain v.clock
  let some xs := frame.domains.lookup dom | throw "missing clock domain"
  let now ← moment p frame [(v.clock,x)] v.clock
  let times ← xs.foldlM (fun times other => do
    if ← raw {a with args := a.args.set i other} then
      return (← moment p frame [(v.clock,other)] v.clock) :: times
    return times) []
  return keep now times

def quantity (s : String) : Except String Nat := do
  let some n := s.toNat? | throw "expected a natural quantity"
  unless toString n == s do throw "use canonical decimal quantities"
  return n

/-- Evaluate the authored expressions without rounding or bounded arithmetic.
    No intermediate total needs to be a member of the evidence domain. -/
def sumTerms (env : Env) (side : List Summand) : Except String Nat :=
  side.foldlM (fun total term => do
    match term with
    | .role n x => return total + n * (← quantity (← value env x))
    | .amount n _ => return total + n) 0

def Comparison.totals (c : Comparison) (env : Env) : Except String (Nat × Nat) := do
  return (← sumTerms env c.left, ← sumTerms env c.right)

def column (p : Program) (f : Frame) (x : String) : Except String Names := do
  let d ← p.domain x
  needSome ("missing column domain " ++ d) (f.domains.lookup d)

/-- Count distinct index values, optionally weighted by the amount column.
    Each supported tuple contributes once, regardless of proof multiplicity.
    Every lookup, even for zero weight, must succeed. -/
def Reduction.observe (m : Reduction) (p : Program) (f : Frame) (ask : Lookup)
    (env : Env) (a : Atom) : Except String Nat := do
  match m with
  | .count k => countColumn ask (← column p f k) env k a
  | .total w k =>
    let xs ← column p f k
    let amounts ← column p f w
    if xs.length * amounts.length > 65536 then throw "too many assignments for a total"
    amounts.eraseDups.foldlM (fun result item => do
      let n ← quantity item
      let count ← countColumn ask xs ((w,item) :: env) k a
      return result + n * count) 0

def Measure.observe (m : Measure) := m.reduction.observe

def Measure.test (m : Measure) (env : Env) (observed : Nat) : Except String Bool := do
  match m with
  | .count op target _ => return op.test observed target
  | .total lhs op .. => return op.test (← sumTerms env lhs) observed

def checkGuard (p : Program) (f : Frame) (ask : Lookup) (env : Env) :
    Guard → Except String Bool
  | .ask sign a => do return (← ask (← ground env a)) == sign
  | .aggregate m a => do m.test env (← m.observe p f ask env a)
  | .same sign x y => do return ((← value env x) == (← value env y)) == sign
  | .literal x v => do
    let d ← p.domain x
    unless ((f.domains.lookup d).getD []).contains v do throw s!"{v} outside {d}"
    return (← value env x) == v
  | .numeric c => do
    let (lhs,rhs) ← c.totals env
    return c.op.test lhs rhs
  | .within n event start => do
    let t ← moment p f env event
    let a ← moment p f env start
    return a ≤ t && t ≤ a + n
  | .before strict x y => do
    let u ← moment p f env x
    let v ← moment p f env y
    return if strict then u < v else u ≤ v

structure Hit where
  label : String
  binding : Env
  conclusion : Atom
  deriving DecidableEq, Repr

/-- Deliberately eager. A missing input cannot silently become a negative
    finding, even on a path blocked by a different test. -/
abbrev Assignments := Program → Frame → Rule → Except String (List Env)

/-- A clause appends one ground for each successful binding. All guards
    run before conjunction, even after a test has returned false. -/
def Rule.visit (r : Rule) (p : Program) (f : Frame) (ask : Lookup)
    (hits : Array Hit) (env : Env) : Except String (Array Hit) := do
  let tests ← r.tests.mapM (checkGuard p f ask env)
  if tests.all id then
    return hits.push ⟨r.label,env,← ground env r.result⟩
  return hits

def Rule.evaluate (r : Rule) (p : Program) (f : Frame) (ask : Lookup)
    (hits : Array Hit) (envs : List Env) :=
  envs.foldlM (r.visit p f ask) hits

/-- Defer the recursive premise as an obligation. Keep the original
    rule for binding so variables used only by this premise still range. -/
def Rule.active (r : Rule) : Option String → Rule
  | none => r
  | some key => {r with tests := r.tests.filter fun
      | .ask true a => key != a.name
      | _ => true}

theorem Rule.active_subset (r : Rule) (key : Option String) :
    (r.active key).tests ⊆ r.tests := by
  cases key
  · exact fun _ h => h
  · exact fun _ h => (List.mem_filter.mp h).1

def runRules (assign : Assignments) (p : Program) (f : Frame) (ask : Lookup)
    (key : Option String) (rules : List Rule) (start : Array Hit) :=
  rules.foldlM (fun hits r => do
    (r.active key).evaluate p f ask hits (← assign p f r)) start

/-- A witness chosen by a comparison or exclusion alone must either be
    visible in the conclusion or come from a singleton parameter domain. -/
def Program.singleton (p : Program) (f : Frame) (k : String) :=
  ((p.roles.lookup k).bind (fun d => f.domains.lookup d)).map List.length == some 1

def Program.scoped (p : Program) (f : Frame) :=
  p.rules.all fun r => r.hidden.all (p.singleton f)

private def rangeError (p : Program) (f : Frame) := Id.run do
  for r in p.rules do
    for k in r.hidden do
      unless p.singleton f k do
        return "Under " ++ quote r.label ++ ", hidden role " ++ quote k ++
          " needs a singleton domain, a positive finding or a place in the result"
  return "invalid role scope"

def runDeferring (key : Option String) (assign : Assignments) (doc : Document pol)
    (f : Frame) (ask : Lookup) : Except String (List Hit) :=
  if doc.body.scoped f then
    (runRules assign doc.body f (viewed doc.body f ask) key doc.body.rules #[]).map Array.toList
  else .error (rangeError doc.body f)

def runWith (assign : Assignments) (doc : Document pol) (f : Frame) (ask : Lookup) :=
  runDeferring none assign doc f ask

def run (doc : Document pol) (f : Frame) (ask : Lookup) := runWith bind doc f ask

theorem run_hidden_singleton {doc : Document pol} {f : Frame} {ask : Lookup} {hits : List Hit}
    (ok : run doc f ask = .ok hits) {r : Rule} (hr : r ∈ doc.body.rules)
    {k : String} (hk : k ∈ r.hidden) :
    ((doc.body.roles.lookup k).bind (fun d => f.domains.lookup d)).map List.length = some 1 := by
  unfold run runWith runDeferring at ok
  split at ok
  next h =>
    exact beq_iff_eq.mp (List.all_eq_true.mp (List.all_eq_true.mp h r hr) k hk)
  next => contradiction

end Law.Rel
