import Law.Estimate

namespace Law
namespace Book

private abbrev Env := List (String × (String × String))

/-- Extending a domain is explicit since it changes the meaning of
    quantifiers, counts, signatures and required input tables. -/
def extendDomain (b : Book) (name : String) (extra : List String) : Except String Book := do
  let some xs := b.domains.lookup name | throw s!"unknown domain {name}"
  if extra.isEmpty || !(xs ++ extra).Nodup then throw s!"need new, distinct values for {name}"
  return {b with domains := b.domains.map fun (k,vs) => (k,if k == name then vs ++ extra else vs)}

private def extend (b : Book) (env : Env) (role sort : String) : Except String (List Env) := do
  if (env.lookup role).isSome then throw s!"role {role} already bound"
  return (← b.domain sort).map fun v => (role,sort,v) :: env

private def assign (b : Book) (env : Env) (roles : Binding) : Except String (List Env) :=
  roles.foldlM (fun xs (role,sort) => do
    return (← xs.mapM (fun e => b.extend e role sort)).flatten) [env]

private def known (env : Env) : Term → Option String
  | .role x => (env.lookup x).map Prod.fst
  | .value _ => none

private def resolve (b : Book) (env : Env) (sort : String) : Term → Except String String
  | .role r => do
    let some (s,v) := env.lookup r | throw s!"unbound role {r}"
    unless s == sort do throw s!"role {r} has type {s}, expected {sort}"
    return v
  | .value v => do
    unless (← b.domain sort).contains v do throw s!"{v} outside {sort}"
    return v

private def instantiate (b : Book) (env : Env) (a : Call) : Except String Atom := do
  let sorts ← b.signature a.name
  unless sorts.length == a.args.length do throw s!"{a.name} expects {sorts.length} arguments"
  return ⟨a.name, ← (sorts.zip a.args).mapM fun (s,t) => b.resolve env s t⟩

private def amount (env : Env) (t : Term) : Except String Nat := do
  let v ← match t with
    | .value v => pure v
    | .role r => do
      let some (_,v) := env.lookup r | throw s!"unbound threshold {r}"
      pure v
  let some n := v.toNat? | throw s!"{v} is not a natural amount"
  unless toString n == v do throw s!"noncanonical amount {v}"
  return n

/-- A constant and a list of signed contributions. Quantities use
    mathematical integers internally, so comparisons never round. -/
private abbrev Form := Int × List (Int × Expr Atom)

/-- In one record the product of two indicator functions is their
    conjunction. No independence or intermediate result domain is needed. -/
private def multiply (x y : Form) : Form :=
  let (a,left) := x
  let (b,right) := y
  let pairs := left.flatMap fun (u,p) => right.map fun (v,q) => (u*v,Expr.all [p,q])
  (a*b, (left.map fun (u,p) => (u*b,p)) ++ (right.map fun (v,q) => (a*v,q)) ++ pairs)

private abbrev Grounding := StateT (Array Question) (Except String)

private def ask (q : Question) : Grounding (Expr Atom) := do
  let n ← modifyGet fun qs => (qs.size, qs.push q)
  return .var (Question.key n)

mutual
private def ground (b : Book) (env : Env) : Formula → Grounding (Expr Atom)
  | .call a => return .var (← b.instantiate env a)
  | .applies label head => do
    ask (.applies label (← b.instantiate env head))
  | .across all sources body reports => do
    let calls := fun (xs : List Call) => xs.mapM (b.instantiate env)
    let cells ← sources.mapM (m := Except String) calls
    let pairs ← reports.mapM fun (a,c) => do
      pure (← b.instantiate env a, ← b.instantiate env c)
    ask (.across all cells (← ground b env body) pairs)
  | .equal x y => do
    let some sort := known env x <|> known env y | throw "equality needs a bound role"
    return .lit ((← b.resolve env ((known env x).getD sort) x) == (← b.resolve env ((known env y).getD sort) y))
  | .neg q => return .neg (← ground b env q)
  | .and p q => return .all [← ground b env p, ← ground b env q]
  | .or p q => return .any [← ground b env p, ← ground b env q]
  | .quantify all x s q => do
    let xs ← b.extend env x s
    return .fold (if all then .all else .any) (← xs.mapM fun e => ground b e q)
  | .compare op lhs rhs => do
    let (a,left) ← expand b env 1 lhs
    let (z,right) ← expand b env (-1) rhs
    if left.isEmpty && right.isEmpty then return .lit (op.test a (-z))
    return .linear op (-(a+z)) (left ++ right)

private def expand (b : Book) (env : Env) (scale : Int) : Quantity → Grounding Form
  | .scalar t => return (scale * (← amount env t),[])
  | .measured n _ => return (scale * n,[])
  | .size s => return (scale * (← b.domain s).length,[])
  | .mul x y => do
    let lhs ← expand b env scale x
    if lhs.2.isEmpty then return ← expand b env lhs.1 y
    return multiply lhs (← expand b env 1 y)
  | .sub x y => do
    let (a,left) ← expand b env scale x
    let (z,right) ← expand b env (-scale) y
    return (a+z,left ++ right)
  | .add x y => do
    let (a,left) ← expand b env scale x
    let (z,right) ← expand b env scale y
    return (a+z,left ++ right)
  | .count x s q => do
    let xs ← b.extend env x s
    return (0,← xs.mapM fun e => do return (scale,← ground b e q))
  | .sumOver indices x unit q => do
    let xs ← b.assign env (indices ++ [(x,unit)])
    return (0,← xs.mapM fun e => do
      return (scale * (← amount e (.role x)),← ground b e q))
end

private def matchesConstants (env : Env) (tests : Binding) : Bool :=
  tests.all fun (x,v) => (env.lookup x).map Prod.snd == some v

private def table (b : Book) (plan : Estimate.Plan) (r : Relation) : Grounding Table := do
  if r.clauses.isEmpty then throw s!"no clauses for {r.name}"
  -- Witness names are disjoint from the head. Reuse their ordered
  -- assignments and origin fields across the whole output roster.
  let clauses ← r.clauses.mapM fun c => do
    let choices := (← b.assign [] c.witnesses).map fun w =>
      (w,w.reverse.map fun (k,_,v) => (k,v))
    return (c,plan.tests.getD c.label [],choices)
  let cells ← (← b.assign [] r.roles).mapM fun env => do
    let head ← b.instantiate env ⟨r.name,r.roles.map fun (x,_) => .role x⟩
    let coverage ← r.coverage.mapM (fun a => do return ← b.instantiate env a)
    let mut rules := #[]
    for (c,tests,choices) in clauses do
      for (w,bindings) in choices do
        -- A rejected pair still has a ground. Keep its address for
        -- 'applies', explanation, amendment review and provision edits.
        let e := w ++ env
        let q ← if matchesConstants e tests then
            try b.ground e c.body catch msg => throw s!"under {c.label}, {msg}"
          else pure (.lit false)
        rules := rules.push ⟨⟨c.label,head,bindings⟩,q⟩
    return Definition.mk head rules.toList coverage
  return ⟨r.name,cells⟩

/-- Conditions on input rows constrain the possible records. Restrict
    their vocabulary before grounding. Switching a clause cannot remove
    a world from consideration. -/
private def assumptionsOn (b : Book) (inputs : List (Atom × Expr Parameter)) :
    Except String (Expr Parameter) := do
  if b.assumptions.isEmpty then return .lit true
  let facts := Std.HashMap.ofList inputs
  let record := {b with relations := []}
  let (qs,questions) ← (b.assumptions.mapM (record.ground [])).run #[]
  unless questions.isEmpty do throw "assumptions cannot ask about alternatives or clause applications"
  let q := Expr.all qs
  for a in q.vars do
    unless facts.contains a do throw s!"missing {a}"
  return q.subst (fun a => facts.getD a (.lit false))

private def domainCondition (b : Book) (inputs : List (Atom × Expr Parameter)) :
    Except String (Expr Parameter) := do
  let allowed ← b.assumptionsOn inputs
  let ps := allowed.vars.eraseDups
  for p in ps do
    unless p.isFinding do throw "assumptions can depend only on findings"
  return allowed

private def byEnumeration (allowed : Expr Parameter) : Evaluation (Expr Parameter) := do
  let d ← decideOnChecked allowed.vars.eraseDups {} (fun w => allowed.eval w) (stage := .admission)
  if d == .result false then throw Failure.inconsistent
  return if d == .result true then .lit true else allowed

/-- The declared product, before applying the omission policy. -/
private def rows (b : Book) (i : Input) : Except String (List Atom) := do
  let roles := i.sorts.zipIdx.map fun (s,n) => (toString n,s)
  return (← b.assign [] roles).map fun env => Atom.mk i.name (env.reverse.map fun (_,_,v) => v)

def inputRows (b : Book) (i : Input) : Except String (List Atom) := do
  Evaluation.text (Estimate.checkInputs b [i])
  b.rows i

private def evidenceIndex (b : Book) : Except String (Std.HashMap Atom (Expr Parameter)) := do
  let raw := Std.HashMap.ofList b.evidence
  unless raw.size == b.evidence.length do throw "duplicate evidence"
  for (a,_) in b.evidence do
    unless b.inputs.any (·.name == a.name) do throw s!"not an input {a.name}"
    discard <| b.instantiate [] ⟨a.name,a.args.map Term.value⟩
  for i in b.inputs do
    i.checkRoles
    for t in i.sorts do discard <| b.domain t
  return raw

private def omitted (i : Input) (a : Atom) : Option (Expr Parameter) :=
  match i.mode with
  | .required => none
  | .closed => some (.lit false)
  | .openRows => some (.var (.pending a))

/-- A catalogue selects a few declared cells before any query is known.
    Use the same evidence checks and omission policy as record completion,
    without constructing unrelated products while loading an assembly. -/
def inputLookup (b : Book) : Except String (Atom → Option (Expr Parameter)) := do
  let raw ← b.evidenceIndex
  return fun a => do
    let i ← b.inputs.find? (·.name == a.name)
    guard (b.instantiate [] ⟨a.name,a.args.map Term.value⟩).isOk
    raw[a]? <|> omitted i a

private def complete (b : Book) : Except String (List (Atom × Expr Parameter)) := do
  let raw ← b.evidenceIndex
  let mut inputs := b.evidence.toArray
  for i in b.inputs do
    for a in ← b.rows i do
      unless raw.contains a do
        if let some e := omitted i a then inputs := inputs.push (a,e)
  return inputs.toList

/-- Projection and evaluation use the same completed record. -/
def record (b : Book) : Except String (List (Atom × Expr Parameter)) := do
  Evaluation.text (Estimate.checkInputs b b.inputs)
  b.complete

/-- Grounding is independent of the search for an admissible setting.
    The witness path checks the original assumptions here, in pure code.
    Both paths still validate all references and components before use. -/
structure Request where
  private mk ::
  domain : Expr Parameter
  private finish : Expr Parameter → Evaluation Schedule

def Request.admitChecked (r : Request) (on : List Parameter) : Evaluation Schedule := do
  unless on.Nodup && on.all r.domain.vars.contains do
    throw (Failure.rejected .admission "assumptions — unexpected witness parameter")
  unless r.domain.eval on.contains do
    throw (Failure.rejected .admission "assumptions — invalid admission witness")
  r.finish r.domain

def Request.admit (r : Request) (on : List Parameter) :=
  Evaluation.text (r.admitChecked on)

def Request.referenceChecked (r : Request) : Evaluation Schedule := do
  let d ← (byEnumeration r.domain).mapError (Failure.under "assumptions")
  r.finish d

def Request.reference (r : Request) := Evaluation.text r.referenceChecked

def Request.evaluate (r : Request) : Evaluation Model := do
  (← r.referenceChecked).expandChecked

/-- Try the book as it is written. If that is over a limit and the request
    names its results, rebind some witnesses of definitions that it need not
    explain and check the new book from the start. So a request within the
    limits is never changed, and one that remains too large reports the
    first count. -/
private def planFor (checked : CheckedBook) (quantity : Option Quantity)
    (demand : Option Estimate.Demand) (keep : String → Bool) :
    Evaluation (CheckedBook × Estimate.Plan) :=
  match checked.groundPlan quantity (keep := keep), demand with
  | .ok plan, _ => return (checked,plan)
  | .error e, none => throw e
  | .error e, some demand => (do
      let some b ← Estimate.factor checked quantity demand keep | throw e
      let other ← Evaluation.validate .validation b.elaborate
      return (other,← other.groundPlan quantity (keep := keep))).mapError fun _ => e

private def requestWith (checked : CheckedBook) (query : Grounding α)
    (select : List Table → Option (List Atom)) (dependencies : α → List Atom := fun _ => [])
    (quantity : Option Quantity := none) (demand : Option Estimate.Demand := none) :
    Evaluation (Request × α) := do
  let needed ← demand.mapM (Estimate.focus checked)
  let keep := fun name => needed.all (·.contains name)
  let (checked,plan) ← planFor checked quantity demand keep
  let b := checked.source
  let inputs ← Evaluation.validate .grounding b.complete
  let (tables,questions) ← Evaluation.validate .grounding (((b.relations.filter (keep ·.name)).mapM (b.table plan)).run #[])
  let domain ← (Evaluation.validate .admission (b.domainCondition inputs)).mapError (Failure.under "assumptions")
  let (result,questions) ← Evaluation.validate .grounding (query.run questions)
  let finish := fun d => do
    let s ← scheduleTablesChecked inputs tables questions d (select tables) (dependencies result)
    -- Every domain is nonempty, so each clause of the book has a ground.
    -- Repealing one that was left out is still a valid question.
    let some demand := demand | return s
    return {s with
      grounds := s.grounds.filter (demand.explains.contains ·.head.name)
      provisions := b.relations.flatMap (·.clauses.map Clause.label)}
  return (⟨domain,finish⟩,result)

def buildChecked (b : Book) : Evaluation Model := do
  let (r,_) ← requestWith (← Evaluation.validate .validation b.elaborate) (pure ()) (fun _ => none)
  r.evaluate

def build (b : Book) := Evaluation.text b.buildChecked

/-- Keep settled facts adjustable without turning them into findings. Validate
    the source record first, then retain the full assumption test for edits. -/
def editableModel (b : Book) : Except String (Model × Option String) := do
  let checked ← b.elaborate
  let plan ← Evaluation.text checked.groundPlan
  let record ← b.complete
  let (tables,questions) ← (b.relations.mapM (b.table plan)).run #[]
  let allowed ← (b.domainCondition record >>= fun d => Evaluation.text (byEnumeration d)).mapError fun msg => s!"assumptions — {msg}"
  let original ← link record tables questions allowed
  let inputs := record.map fun (a,e) => match e with
    | .lit v => (a,Expr.var (.fixed a v))
    | _ => (a,e)
  match link inputs tables questions (← b.assumptionsOn inputs) with
  | .ok m => return (m,none)
  | .error reason => return (original,some reason)

def requestForChecked (b : Book) (targets : List Atom) (explain := true) : Evaluation Request := do
  let checked ← Evaluation.validate .validation b.elaborate
  let names := targets.map Atom.name
  return (← requestWith checked (pure ()) (fun _ => some targets)
    (demand := some ⟨names,if explain then names else []⟩)).1

def requestFor (b : Book) (targets : List Atom) (explain := true) :=
  Evaluation.text (b.requestForChecked targets explain)

/-- Check the whole book and emit only the components required for these
    public tuples. A definition that they never read is not grounded if
    grounding could find no fault in it. The model exports all supplied
    inputs, and the grounds of these tuples unless explain is false. An
    empty request keeps the record and admissibility test alone. -/
def buildForChecked (b : Book) (targets : List Atom) (explain := true) : Evaluation Model := do
  (← b.requestForChecked targets explain).evaluate

def buildFor (b : Book) (targets : List Atom) (explain := true) :=
  Evaluation.text (b.buildForChecked targets explain)

def requestRelationsChecked (b : Book) (names : List String) : Evaluation Request := do
  let checked ← Evaluation.validate .validation b.elaborate
  for name in names do
    unless b.relations.any (·.name == name) do
      throw (Failure.invalid .validation s!"unknown output relation {name}")
  let selected := Std.HashSet.ofList names
  let select := fun (tables : List Table) =>
    some <| (tables.filter (fun t => selected.contains t.name)).flatMap (·.cells.map Definition.head)
  return (← requestWith checked (pure ()) select (demand := some {reads := names})).1

def requestRelations (b : Book) (names : List String) :=
  Evaluation.text (b.requestRelationsChecked names)

/-- Request every tuple of the named outputs, including replies that are
    false throughout. Use this for consumers of complete relations. -/
def buildRelationsChecked (b : Book) (names : List String) : Evaluation Model := do
  (← b.requestRelationsChecked names).evaluate

def buildRelations (b : Book) (names : List String) := Evaluation.text (b.buildRelationsChecked names)

/-- Calculate the range on admissible records. A result needs no domain of
    candidate numbers. Only the rows counted or summed need finite types. -/
def valueChecked (b : Book) (q : Quantity) (o : Options := {}) :
    Evaluation (List (Int × Decision Parameter)) := do
  unless o.hide.isEmpty && o.someOf.isEmpty do
    throw (Failure.invalid .query "value returns a condition per amount, use across inside the quantity")
  let checked ← Evaluation.validate .validation b.elaborate
  discard <| Evaluation.validate .validation (checked.measure q)
  let reads := fun (form : Form) => form.2.flatMap fun (_,p) => p.vars
  let (request,form) ← requestWith checked (b.expand [] 1 q) (fun _ => some []) reads (some q)
    (some ⟨q.references,[]⟩)
  let m ← request.evaluate
  let cells := Std.HashSet.ofList (reads form)
  let (offset,terms) := form
  let project := fun (on : List Parameter) (state : State Wire Bool) =>
    let n := terms.foldl (fun total (k,p) =>
      if p.eval (fun a => state (.cell a)) then total + k else total) offset
    (on.contains,n)
  let (ps,rows) ← m.enumerateChecked (cells.toList.map Wire.cell) project o
  let values := (Std.HashSet.ofList (rows.map Prod.snd)).toList.mergeSort
  return values.map fun n =>
    (n,Decision.fit ps (rows.map fun (w,v) => (w,v == n)))

def value (b : Book) (q : Quantity) (o : Options := {}) :=
  Evaluation.text (b.valueChecked q o)

/-! A justification for the equality filter, using the original
    grounder to interpret the unfiltered formula. -/

private abbrev ConstantsAgree (env : Env) (f : Std.HashMap String String) : Prop :=
  ∀ x v, f[x]? = some v → (env.lookup x).map Prod.snd = some v

private theorem insert_constant {env : Env} {f : Std.HashMap String String} {x v : String}
    (prior : ConstantsAgree env f) (sameValue : (env.lookup x).map Prod.snd = some v) :
    ConstantsAgree env (f.insert x v) := by
  intro name value test
  rw [Std.HashMap.getElem?_insert] at test
  split at test
  · rename_i same
    simp_all
  · exact prior name value test

private theorem amount_spelling (z : Term) {env : Env} {n : Nat} (h : amount env z = .ok n) :
    (match z with
    | .role x => (env.lookup x).map Prod.snd
    | .value x => some x) = some (toString n) := by
  cases z
  case' role x => cases hx : env.lookup x <;> simp [amount,hx] at h
  case' value x => simp [amount] at h
  all_goals
    simp only [Functor.map,Except.map,pure,Except.pure,throw,throwThe,MonadExceptOf.throw,bind,Except.bind] at h
    repeat' split at h <;> simp_all
    all_goals simp_all

private theorem constants_sound (q : Formula) {b : Book} {env : Env} {f : Std.HashMap String String}
    {s t : Array Question} {e : Expr Atom} {w : Atom → Bool}
    (h : (b.ground env q).run s = .ok (e,t)) (he : e.eval w = true) (prior : ConstantsAgree env f) :
    ConstantsAgree env (Estimate.constants f q) := by
  induction f, q using Estimate.constants.induct generalizing s t e with
  | case1 f p q ihp ihq =>
    simp [ground] at h
    cases hp : (b.ground env p).run s with
    | error => simp [hp,bind,Except.bind] at h
    | ok pair =>
      obtain ⟨left,mid⟩ := pair
      cases hq : (b.ground env q).run mid with
      | error => simp [hp,hq,bind,Except.bind,Functor.map,Except.map] at h
      | ok pair =>
        obtain ⟨right,fin⟩ := pair
        simp [hp,hq,bind,Except.bind,Functor.map,Except.map] at h
        obtain ⟨rfl,rfl⟩ := h
        simp [Expr.eval_all] at he
        exact ihq hq he.2 (ihp hp he.1 prior)
  | case2 f x v | case3 f v x =>
    apply insert_constant prior
    cases ht : env.lookup x with
    | none =>
      simp [ground,known,ht] at h
      contradiction
    | some p =>
      obtain ⟨sort,value⟩ := p
      simp [ground,known,ht,resolve] at h
      cases hd : b.domain sort <;> simp [hd,bind,Except.bind] at h
      split at h <;> simp [Functor.map,Except.map,pure,Except.pure,throw,throwThe,MonadExceptOf.throw] at h
      obtain ⟨rfl,rfl⟩ := h
      simp [Expr.eval] at he
      simp [he]
  | case4 f x v | case5 f v x =>
    apply insert_constant prior
    cases hp : amount env (.role x) <;> cases hv : amount env (.value v) <;>
      simp [ground,expand,hp,hv,Comparison.test] at h
    all_goals simp only [bind,Except.bind,Functor.map,Except.map] at h
    all_goals try contradiction
    obtain ⟨rfl,rfl⟩ := h
    simp [Expr.eval] at he
    have := Int.ofNat_inj.mp he
    subst_vars
    exact (amount_spelling _ hp).trans (amount_spelling _ hv).symm
  | case6 f x n u | case7 f n u x =>
    apply insert_constant prior
    cases hp : amount env (.role x) <;> simp [ground,expand,hp,Comparison.test] at h
    all_goals simp only [Functor.map,Except.map] at h
    all_goals try contradiction
    obtain ⟨rfl,rfl⟩ := h
    simp [Expr.eval] at he
    have := Int.ofNat_inj.mp he
    subst_vars
    exact amount_spelling _ hp
  | case8 x f a b c d j k l => rwa [Estimate.constants.eq_8 f x a b c d j k l]

/-- A missed constant test permits a false body in any world, even
    with arbitrary values for the other calls. This assumes successful
    ordinary grounding. The planner separately checks whether skipping
    the body could hide a validation error or a private question. -/
theorem rejected_body_false {b : Book} {env : Env} {q : Formula} {s t : Array Question}
    {e : Expr Atom} (h : (b.ground env q).run s = .ok (e,t))
    (miss : matchesConstants env (Estimate.constants ∅ q).toList = false) (w : Atom → Bool) :
    e.eval w = false := by
  cases he : e.eval w with
  | false => rfl
  | true =>
    have all := constants_sound q (f := ∅) h he (by simp [ConstantsAgree])
    suffices yes : matchesConstants env (Estimate.constants ∅ q).toList = true by
      rw [yes] at miss
      contradiction
    simp only [matchesConstants, List.all_eq_true]
    rintro ⟨x,v⟩ hx
    exact beq_iff_eq.mpr (all x v (Std.HashMap.mem_toList_iff_getElem?_eq_some.mp hx))

end Book
end Law
