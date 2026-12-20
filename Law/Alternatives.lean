import Law.Decision

/-! A rule can ask a question of an earlier stratum in other records.
    Selected inputs or the whole record can vary. Compare reports before
    testing the body, using the same replacement for every alias. -/
namespace Law.Alternatives

open Decision

private def heldFixed : Parameter → Bool
  | .provision _ | .fixed .. => true
  | _ => false

/-- A complete alternative can change any unsettled answer in the record.
    Provisions and edits to settled inputs stay fixed. -/
def record (alternative base : Parameter → Bool) (p : Parameter) :=
  if heldFixed p then base p else alternative p

def recordParameters (part : Program.Slice Wire) (allowed : Expr Parameter) :=
  let roots := part.inputs.toList.filterMap fun k => do
    let .param p := k | none
    return p
  ((roots ++ allowed.vars).filter fun p => !(heldFixed p)).eraseDups

/-- Only three things matter about a proposed alternative. -/
def observe (steps : Circuit) (allowed : Expr Parameter) (body : Expr Wire)
    (reports : List Wire) (w : Parameter → Bool) :=
  let state := Program.run steps (fun k => (Model.input k).eval w)
  (allowed.eval w, reports.map state.read, body.eval state)

/-- Varying only the selected roots and running only the selected writes
    gives exactly the admissibility, reports and result of a full record
    replacement on the complete program. No independence is assumed. -/
theorem record_complete (steps : Circuit) (allowed : Expr Parameter) (body : Expr Wire)
    (reports : List Wire) (v w : Parameter → Bool) :
    let part := Program.slice steps (body.vars ++ reports)
    let ps := recordParameters part allowed
    observe part.steps allowed body reports (overlay ps v w) =
      observe steps allowed body reports (record v w) := by
  intro part ps
  have agree (p : Parameter) (hp : Wire.param p ∈ part.inputs ∨ p ∈ allowed.vars) :
      overlay ps v w p = record v w p := by
    have mem : p ∈ ps ↔ heldFixed p = false := by
      simp only [ps,recordParameters,List.mem_eraseDups,List.mem_filter,List.mem_append,
        Bool.not_eq_true']
      refine ⟨fun h => h.2, fun h => ⟨?_,h⟩⟩
      exact hp.imp_left fun h => List.mem_filterMap.mpr ⟨.param p,by simpa using h,rfl⟩
    cases h : heldFixed p <;> simp [overlay,record,mem,h]
  have same (k : Wire) (hk : k ∈ body.vars ++ reports) :
      Program.run part.steps (fun t => (Model.input t).eval (overlay ps v w)) k =
      Program.run steps (fun t => (Model.input t).eval (record v w)) k := by
    apply Program.slice_correct steps (body.vars ++ reports) _ _ _ k hk
    intro t ht
    cases t with
    | param p => exact agree p (.inl ht)
    | _ => rfl
  exact Prod.ext (allowed.eval_congr (fun p hp => agree p (.inr hp)))
    (Prod.ext (List.map_congr_left fun k hk => same k (List.mem_append_right _ hk))
      (body.eval_congr (fun k hk => same k (List.mem_append_left _ hk))))

/-- Replay the prerequisites in private registers. Every occurrence of a
    parameter, including in a nested question, sees the same replacement.
    Other parameters, including provision switches, remain shared. -/
def read (scope : Nat) (hidden on : List Parameter) : Wire → Expr Wire
  | .param p => if p ∈ hidden then .lit (on.contains p) else .var (.param p)
  | k => .var (.copy scope on k)

def replay (scope : Nat) (hidden on : List Parameter) (steps : Circuit) : Circuit :=
  steps.map fun s => ⟨.copy scope on s.target, s.value.subst (read scope hidden on)⟩

/-- Allocate one private replay of the same slice for each setting.
    The accumulated prefix is kept intact for reports in the current world. -/
def batch (scope : Nat) (hidden : List Parameter) (steps : Circuit)
    (worlds : List (List Parameter)) (code : Array (Assignment Wire)) :=
  worlds.foldl (fun out on => out ++ (replay scope hidden on steps).toArray) code

def view (scope : Nat) (hidden on : List Parameter) (env : Wire → Bool) (k : Wire) :=
  (read scope hidden on k).eval env

/-- Reading a private copy after replay agrees with running the original
    steps in the corresponding alternative. Parameter ports are read-only. -/
theorem replay_correct (scope : Nat) (hidden on : List Parameter) (steps : Circuit)
    (constant : ∀ s ∈ steps, ∀ p, s.target ≠ .param p) (env : Wire → Bool) :
    view scope hidden on (Program.denote (replay scope hidden on steps) env) =
      Program.denote steps (view scope hidden on env) := by
  induction steps generalizing env with
  | nil => rfl
  | cons s rest ih =>
    simp only [replay, List.map_cons, Program.denote]
    rw [show (rest.map _) = replay scope hidden on rest from rfl, ih (by
      intro t ht
      exact constant t (by simp [ht]))]
    congr 1
    funext k
    cases k with
    | param p => simp [view, read, Ne.symm (constant s (by simp) p)]; split <;> rfl
    | _ => simp [view, read, Expr.eval_subst, Expr.eval]; rfl

/-- Each pair compares a question here with a question in the proposed
    alternative. A repeated question is the ordinary observation test. -/
def agreement (reports : List (Wire × Wire)) (see : Wire → Expr Wire) : Expr Wire :=
  .all (reports.map fun (here,there) =>
    .any [.all [.var here, see there], .all [.neg (.var here), .neg (see there)]])

theorem eval_agreement (reports : List (Wire × Wire)) (see : Wire → Expr Wire) (env : Wire → Bool) :
    (agreement reports see).eval env = true ↔
      reports.map (fun pair => (see pair.2).eval env) = reports.map (fun pair => env pair.1) := by
  induction reports with
  | nil => simp [agreement]
  | cons pair ks ih =>
    obtain ⟨here,there⟩ := pair
    simp only [List.map_cons, List.cons.injEq, ← ih]
    have eq : (Expr.any [.all [.var here, see there], .all [.neg (.var here), .neg (see there)]]).eval env =
        true ↔ (see there).eval env = env here := by
      cases h : env here <;> cases e : (see there).eval env <;> simp [Expr.eval,h,e]
    simp only [agreement, List.map_cons, Expr.eval_all, List.mem_cons, forall_eq_or_imp, eq]

/-- The empty set of matching alternatives makes a universal true and
    an existential false. This also matters on a completely fixed record. -/
def test (all : Bool) (guard answer : Expr Wire) :=
  if all then Expr.any [.neg guard, answer] else Expr.all [guard, answer]

def reduce (scope : Nat) (all : Bool) (hidden : List Parameter)
    (allowed : Expr Parameter) (q : Expr Wire) (reports : List (Wire × Wire) := []) : Expr Wire :=
  let terms := (settings hidden).map fun on =>
    let see := read scope hidden on
    let admitted := allowed.subst fun p => see (.param p)
    let guard := Expr.all [admitted, agreement reports see]
    let answer := q.subst see
    test all guard answer
  if all then Expr.all terms else Expr.any terms

private theorem eval_read (scope : Nat) (hidden on : List Parameter)
    (q : Expr Wire) (env : Wire → Bool) :
    (q.subst (read scope hidden on)).eval env = q.eval (view scope hidden on env) :=
  Expr.eval_subst ..

private theorem admissible (scope : Nat) (hidden on : List Parameter)
    (allowed : Expr Parameter) (env : Wire → Bool) :
    (allowed.subst fun p => read scope hidden on (.param p)).eval env =
      allowed.eval (overlay hidden on.contains (fun p => env (.param p))) := by
  rw [Expr.eval_subst]
  congr 1
  funext p
  by_cases hp : p ∈ hidden <;> simp [read,overlay,hp,Expr.eval]

private theorem replace (xs : List Parameter) (v w : Parameter → Bool) :
    overlay xs (xs.filter v).contains w = overlay xs v w := by
  funext p
  by_cases hp : p ∈ xs <;> simp [overlay,hp]

private theorem observed (scope : Nat) (hidden on : List Parameter)
    (reports : List (Wire × Wire)) (env : Wire → Bool) :
    (agreement reports (read scope hidden on)).eval env = true ↔
      reports.map (fun pair => view scope hidden on env pair.2) = reports.map (fun pair => env pair.1) :=
  eval_agreement ..

/-- Given the answers and observations at the replay ports, the universal
    test holds exactly when the body holds in every admitted alternative
    matching the listed reports. With no reports this is the
    unrestricted universal test. -/
theorem universal (scope : Nat) (hidden : List Parameter) (allowed : Expr Parameter)
    (q : Expr Wire) (reports : List (Wire × Wire)) (env : Wire → Bool)
    (answer : (Parameter → Bool) → Bool) (signal : (Parameter → Bool) → List Bool)
    (ok : ∀ on ∈ settings hidden, q.eval (view scope hidden on env) =
      answer (overlay hidden on.contains (fun p => env (.param p))))
    (obs : ∀ on ∈ settings hidden, reports.map (fun pair => view scope hidden on env pair.2) =
      signal (overlay hidden on.contains (fun p => env (.param p)))) :
    (reduce scope true hidden allowed q reports).eval env = true ↔
      ∀ v, let w := overlay hidden v (fun p => env (.param p))
           allowed.eval w = true → signal w = reports.map (fun pair => env pair.1) → answer w = true := by
  simp [-List.map_inj_left, reduce, test, Expr.eval, admissible, eval_read, ← Bool.not_eq_true, observed]
  constructor
  · intro h v hv hs
    have mem := filter_mem_settings hidden v
    have pass := h _ mem
    simpa [ok _ mem,obs _ mem,replace,hv,hs] using pass
  · intro h on mem
    rw [ok on mem,obs on mem]
    specialize h on.contains
    grind

theorem existential (scope : Nat) (hidden : List Parameter) (allowed : Expr Parameter)
    (q : Expr Wire) (reports : List (Wire × Wire)) (env : Wire → Bool)
    (answer : (Parameter → Bool) → Bool) (signal : (Parameter → Bool) → List Bool)
    (ok : ∀ on ∈ settings hidden, q.eval (view scope hidden on env) =
      answer (overlay hidden on.contains (fun p => env (.param p))))
    (obs : ∀ on ∈ settings hidden, reports.map (fun pair => view scope hidden on env pair.2) =
      signal (overlay hidden on.contains (fun p => env (.param p)))) :
    (reduce scope false hidden allowed q reports).eval env = true ↔
      ∃ v, let w := overlay hidden v (fun p => env (.param p))
           (allowed.eval w = true ∧ signal w = reports.map (fun pair => env pair.1)) ∧ answer w = true := by
  simp only [reduce, test, Bool.false_eq_true, ↓reduceIte, Expr.eval_any_map, Expr.eval_all,
    List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp, forall_eq, admissible, eval_read, observed]
  constructor
  · rintro ⟨on,mem,h⟩
    rw [ok on mem,obs on mem] at h
    exact ⟨on.contains,h⟩
  · rintro ⟨v,h⟩
    have mem := filter_mem_settings hidden v
    exact ⟨_,mem,by simpa only [ok _ mem,obs _ mem,replace] using h⟩

end Law.Alternatives
