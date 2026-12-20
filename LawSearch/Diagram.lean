import LawSearch.Gates
import Law.Failure

/-! Bounded reduced ordered decision diagrams for scoped questions. An
    edge is a node number and a complement bit. Edges 0 and 1 denote
    false and true. Report placeholders precede all record variables. -/
namespace Law.Diagram
open Law

structure Node where
  level : Nat
  low : Nat
  high : Nat
  deriving BEq, Hashable, Inhabited

structure Store where
  nodes : Array Node := #[]
  unique : Std.HashMap Node Nat := ∅
  cache : Std.HashMap (Nat × Nat × Nat) Nat := ∅
  budget : Nat := 100000

abbrev Build := StateT Store Evaluation

/-- Preserve the original budget diagnostics for clients of the older
    diagram API. Typed callers retain the requested and permitted sizes. -/
def text (x : Evaluation α) : Except String α :=
  x.mapError fun e => match e.stage,e.reason with
    | .diagram,.limit "nodes" .. => "diagram node budget exhausted"
    | .diagram,.limit "operations" .. => "diagram operation budget exhausted"
    | _,_ => e.render

def Build.runChecked (x : Build α) (s : Store) : Evaluation (α × Store) := StateT.run x s

def Build.run (x : Build α) (s : Store) : Except String (α × Store) := text (x.runChecked s)

def inv (x : Nat) := x ^^^ 1

def branch (level low high : Nat) : Build Nat := do
  if low == high then return low
  let sign := low % 2
  let n : Node := ⟨level,low ^^^ sign,high ^^^ sign⟩
  if let some k := (← get).unique[n]? then return k + sign
  let k := 2 * ((← get).nodes.size + 1)
  let bound := (← get).budget
  if k / 2 > bound then throw (Failure.limit .diagram "nodes" (k / 2) bound)
  modify fun s => {s with nodes := s.nodes.push n, unique := s.unique.insert n k}
  return k + sign

def Store.read (s : Store) (k : Nat) : Node :=
  let n := s.nodes[k / 2 - 1]!
  ⟨n.level,n.low ^^^ (k % 2),n.high ^^^ (k % 2)⟩

/-- Split the three operands at their earliest variable. Every recursive
    call advances at least one operand and leaves the order intact. -/
partial def choose (test yes no : Nat) : Build Nat := do
  if test == 1 || yes == no then return yes
  if test == 0 then return no
  if yes == 1 && no == 0 then return test
  if yes == 0 && no == 1 then return inv test
  let key := (test,yes,no)
  if let some x := (← get).cache[key]? then return x
  let a := (← get).read test
  let split := fun (s : Store) k => if k < 2 then Node.mk a.level k k else s.read k
  let b := split (← get) yes
  let c := split (← get) no
  let i := min a.level (min b.level c.level)
  let part := fun k (n : Node) => if n.level == i then (n.low,n.high) else (k,k)
  let (l,r) := part test a
  let (u,v) := part yes b
  let (p,q) := part no c
  let result ← branch i (← choose l u p) (← choose r v q)
  let bound := (← get).budget * 4
  let requested := (← get).cache.size + 1
  if requested > bound then throw (Failure.limit .diagram "operations" requested bound)
  modify fun s => {s with cache := s.cache.insert key result}
  return result

def ops : Search.Gates Build Nat :=
  ⟨Bool.toNat, inv, fun a b => choose a b 0, fun a b => choose a 1 b,
    fun a b => choose a (inv b) b⟩

/-- The child functions of an ordinary node mention only later variables.
    OR the two cofactors for a hidden variable. Placeholder substitution
    happens last, so a left report can still depend on the current value
    of a variable hidden in the *alternative* record. -/
private partial def project (hidden : Nat → Bool) (left : Array Nat) (root : Nat) :
    StateT (Std.HashMap Nat Nat) Build Nat := do
  if root < 2 then return root
  if let some k := (← get)[root]? then return k
  let n ← liftM (m := Build) (do pure ((← get).read root))
  let l ← project hidden left n.low
  let r ← project hidden left n.high
  let k ← liftM (m := Build) (if let some x := left[n.level]? then choose x r l
    else if hidden n.level then ops.disj l r else branch n.level l r)
  modify (·.insert root k)
  return k

def forget (hidden : Nat → Bool) (root : Nat) (left : Array Nat := #[]) : Build Nat :=
  (project hidden left root).run' ∅

private def scope (g : Gate) (read : Wire → Nat) (allowed : Nat) (hidden : Nat → Bool) :
    Build Nat := do
  let body ← ops.lower read g.question
  let mut guard ← ops.conj allowed (if g.all then inv body else body)
  let mut left := #[]
  for (here,there) in g.reports do
    let placeholder ← branch left.size 0 1
    left := left.push (read here)
    guard ← ops.conj guard (inv (← ops.diff placeholder (read there)))
  let someMatch ← forget hidden guard left
  return if g.all then inv someMatch else someMatch

structure Result where
  store : Store
  levels : Array Parameter
  offset : Nat
  domain : Nat
  outputs : List Nat

/-- Ignore temporary nodes introduced during projection. Both the portable
    answer and the residual Law program share this traversal. -/
def Result.reachable (d : Result) (roots : List Nat) : Std.HashSet Nat := Id.run do
  let mut live := Std.HashSet.ofList (roots.map (· / 2))
  for j in [:d.store.nodes.size] do
    let k := d.store.nodes.size - j
    if live.contains k then
      let n := d.store.nodes[k-1]!
      live := (live.insert (n.low / 2)).insert (n.high / 2)
  return live

private def varying (o : Law.Options) : Parameter → Bool
  | .fixed .. => false
  | .provision name => o.vary.contains name
  | _ => true

/-- A schedule contains all source inputs. Keep its full roster even when
    a rule or a projected answer becomes constant. -/
private def inputs (s : Schedule) (direct : List Parameter) : Array Parameter := Id.run do
  let mut seen : Std.HashSet Parameter := ∅
  let mut ps := #[]
  for p in direct ++ s.admissible.vars ++ (s.stages.flatMap fun stage =>
    match stage with
    | .writes steps => steps.flatMap fun step => step.value.vars.filterMap fun
        | .param p => some p
        | _ => none
    | .scope _ g => g.question.vars.filterMap fun
        | .param p => some p
        | _ => none) do
    if !seen.contains p then
      seen := seen.insert p
      ps := ps.push p
  return ps

private def interpretWith (direct : List Parameter) (s : Schedule) (ports : List Wire) (o : Law.Options := {})
    (budget : Nat := 100000) : Evaluation Result := do
  for name in o.vary ++ o.repeal do
    unless s.provisions.contains name || s.grounds.any (·.label == name) do
      throw (Failure.invalid .diagram s!"unknown clause {name}")
    if o.vary.contains name && o.repeal.contains name then throw (Failure.invalid .diagram s!"both varied and disabled {name}")
  let roster := inputs s direct
  let ps := roster.filter (varying o)
  let offset := s.stages.foldl (fun n stage => match stage with
    | .scope _ g => max n g.reports.length
    | _ => n) 0
  let work : Build (Nat × List Nat) := do
    let mut vars : Std.HashMap Parameter Nat := ∅
    for (p,i) in ps.zipIdx do vars := vars.insert p (← branch (offset+i) 0 1)
    let input := fun p => vars.getD p (o.base p).toNat
    let allowed ← ops.lower input s.admissible
    if allowed == 0 then throw Failure.inconsistent
    let base := fun k => match k with
      | Wire.param p => input p
      | _ => 0
    let mut state : Std.HashMap Wire Nat := ∅
    for stage in s.stages do
      match stage with
      | .writes steps => state ← ops.execute base steps state
      | .scope a g =>
        let hidden := fun i => Id.run do
          if i < offset then return false
          let some p := ps[i - offset]? | return false
          return match g.hidden with
          | some xs => xs.contains p
          | none => !(p matches .fixed .. | .provision ..)
        let reply ← scope g (fun k => state.getD k (base k)) allowed hidden
        state := state.insert (.cell a) reply
    let output ← ports.mapM fun k => do
      if let .param p := k then
        unless roster.contains p do throw (Failure.incomplete .diagram s!"missing diagram parameter {p}")
        return input p
      let some v := state[k]? | throw (Failure.incomplete .diagram "missing diagram port")
      return v
    unless o.hide.isEmpty || o.someOf.isEmpty do throw (Failure.invalid .diagram "cannot mix every and some")
    let names := o.hide ++ o.someOf
    if names.isEmpty then return (allowed,output)
    for name in names do
      unless ps.contains (.finding name) do throw (Failure.invalid .diagram s!"unknown finding {name}")
    let hide := fun i => match ps[i-offset]? with
      | some (.finding name) => names.contains name
      | _ => false
    let domain ← forget hide allowed
    let all := o.someOf.isEmpty
    let answers ← output.mapM fun q => do
      let y ← forget hide (← ops.conj allowed (if all then inv q else q))
      return if all then inv y else y
    return (domain,answers)
  let ((domain,answers),store) ← work.runChecked {budget}
  return ⟨store,ps,offset,domain,answers⟩

def interpretChecked (s : Schedule) (ports : List Wire) (o : Law.Options := {})
    (budget : Nat := 100000) : Evaluation Result :=
  interpretWith [] s ports o budget

def interpret (s : Schedule) (ports : List Wire) (o : Law.Options := {})
    (budget : Nat := 100000) : Except String Result :=
  text (interpretChecked s ports o budget)

/-- Evaluate only the instructions needed by the requested ports.
    The original model remains available for replay. -/
def evaluateChecked (m : Model) (ports : List Wire) (budget : Nat := 100000) : Evaluation Result := do
  Evaluation.validate .diagram (m.checkPorts ports)
  let q := m.focus ports
  -- A requested parameter may be read only in a write removed by focus.
  -- Keep it after validation, including a pinned provision's base value.
  let direct := ports.filterMap fun
    | .param p => some p
    | _ => none
  interpretWith direct ⟨[.writes q.steps],m.outputs,m.grounds,m.admissible,m.provisions⟩ ports (budget := budget)

def evaluate (m : Model) (ports : List Wire) : Except String Result :=
  text (evaluateChecked m ports)

def Result.eval (d : Result) (w : Parameter → Bool) (root : Nat) : Except String Bool := do
  let mut k := root
  for _ in [:d.levels.size+1] do
    if k < 2 then return k == 1
    let n := d.store.read k
    if n.level < d.offset then throw "unbound report"
    let some p := d.levels[n.level-d.offset]? | throw "bad level"
    k := if w p then n.high else n.low
  throw "unordered diagram"

/-- Pick a satisfying path. The complete record sets skipped bits false. -/
def Result.witness (d : Result) (root : Nat) : Except String (List Parameter) := do
  let mut k := root
  let mut on := []
  for _ in [:d.levels.size+1] do
    if k == 1 then return on
    if k == 0 then throw "empty diagram"
    let n := d.store.read k
    if n.level < d.offset then throw "unbound report"
    if n.low == 0 then
      let some p := d.levels[n.level-d.offset]? | throw "bad level"
      on := p :: on
      k := n.high
    else k := n.low
  throw "unordered diagram"

/-- The diagram backend can admit a book without calling an external solver. -/
def admitChecked (r : Book.Request) (budget : Nat := 100000) : Evaluation Schedule := do
  let d ← interpretChecked ⟨[],[],[],r.domain,[]⟩ [] (budget := budget)
  let on ← (d.witness d.domain).mapError (Failure.rejected .diagram)
  r.admitChecked on

def admit (r : Book.Request) (budget : Nat := 100000) : Except String Schedule :=
  text (admitChecked r budget)

def Result.classify (d : Result) (root : Nat) : Except String String := do
  let outcome : Build String := do
    if (← ops.conj d.domain root) == 0 then return "never"
    if (← ops.conj d.domain (inv root)) == 0 then return "always"
    return "depends"
  text (outcome.run' d.store)

end Law.Diagram
