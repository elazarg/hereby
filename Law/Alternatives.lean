import Law.Decision

/-! A rule can ask a question of an earlier stratum in other records.
    Only the nominated findings move. The admissibility test and the
    question see the same replacement, including all its aliases. -/
namespace Law.Alternatives

open Decision

/-- Replay the prerequisites in private registers. Every occurrence of a
    parameter, including in a nested question, sees the same replacement.
    Other parameters, including provision switches, remain shared. -/
def read (scope : Nat) (hidden on : List Parameter) : Wire → Expr Wire
  | .param p => if p ∈ hidden then .lit (on.contains p) else .var (.param p)
  | k => .var (.copy scope on k)

def replay (scope : Nat) (hidden on : List Parameter) (steps : Circuit) : Circuit :=
  steps.map fun s => ⟨.copy scope on s.target, s.value.subst (read scope hidden on)⟩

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

def reduce (scope : Nat) (all : Bool) (hidden : List Parameter)
    (allowed : Expr Parameter) (q : Expr Wire) : Expr Wire :=
  let terms := (settings hidden).map fun on =>
    let see := read scope hidden on
    let guard := allowed.subst fun p => see (.param p)
    let answer := q.subst see
    if all then Expr.any [.neg guard, answer] else Expr.all [guard, answer]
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

/-- Given the values at the replay ports, the final gate implements the
    mathematical quantifier over arbitrary assignments, restricted to the
    admissible ones. Other findings and all switches retain their values. -/
theorem universal (scope : Nat) (hidden : List Parameter) (allowed : Expr Parameter)
    (q : Expr Wire) (env : Wire → Bool) (answer : (Parameter → Bool) → Bool)
    (ok : ∀ on ∈ settings hidden, q.eval (view scope hidden on env) =
      answer (overlay hidden on.contains (fun p => env (.param p)))) :
    (reduce scope true hidden allowed q).eval env = true ↔
      ∀ v, let w := overlay hidden v (fun p => env (.param p))
           allowed.eval w = true → answer w = true := by
  simp [reduce, Expr.eval, admissible, eval_read]
  constructor
  · intro h v hv
    have mem := filter_mem_settings hidden v
    have pass := h _ mem
    rw [ok _ mem,replace] at pass
    simpa [hv] using pass
  · intro h on mem
    rw [ok on mem]
    specialize h on.contains
    grind

theorem existential (scope : Nat) (hidden : List Parameter) (allowed : Expr Parameter)
    (q : Expr Wire) (env : Wire → Bool) (answer : (Parameter → Bool) → Bool)
    (ok : ∀ on ∈ settings hidden, q.eval (view scope hidden on env) =
      answer (overlay hidden on.contains (fun p => env (.param p)))) :
    (reduce scope false hidden allowed q).eval env = true ↔
      ∃ v, let w := overlay hidden v (fun p => env (.param p))
           allowed.eval w = true ∧ answer w = true := by
  simp only [reduce, Bool.false_eq_true, ↓reduceIte, Expr.eval_any_map, Expr.eval_all,
    List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp, forall_eq, admissible, eval_read]
  constructor
  · rintro ⟨on,mem,h⟩
    rw [ok on mem] at h
    exact ⟨on.contains,h⟩
  · rintro ⟨v,h⟩
    have mem := filter_mem_settings hidden v
    exact ⟨_,mem,by simpa only [ok _ mem,replace] using h⟩

end Law.Alternatives
