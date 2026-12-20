import Law.Logic

/-!
A ground program assigns named cells. Each right hand side reads the previous
state. A cell can be a conclusion, a clause application, or a temporary.
The mathematical state is a total function. The executable stores only writes.
-/
namespace Law

structure Assignment (K : Type) where
  target : K
  value : Expr K

abbrev Program (K : Type) := List (Assignment K)

/-- Wrap the result so a consumer reading several ports computes one state.
    Returning a curried function here would rerun the program per port. -/
structure State (K V : Type) where
  read : K → V

instance : CoeFun (State K V) (fun _ => K → V) := ⟨State.read⟩

namespace Program
variable {K X : Type} [DecidableEq K]

/-- Reference semantics. The order here schedules dependencies, never priority. -/
def denote : Program K → (K → Bool) → K → Bool
  | [], env => env
  | step :: rest, env => denote rest fun k =>
      if k = step.target then step.value.eval env else env k

theorem denote_append (p q : Program K) (e : K → Bool) :
    denote (p ++ q) e = denote q (denote p e) := by
  induction p generalizing e <;> simp_all [denote]

theorem untouched (p : Program K) (e : K → Bool) (k : K)
    (h : k ∉ p.map Assignment.target) : denote p e k = e k := by
  induction p generalizing e with
  | nil => rfl
  | cons s p ih =>
    simp only [List.map_cons, List.mem_cons, not_or] at h
    rw [denote, ih _ h.2, ite_eq_right h.1]

variable [Hashable K]

private def fill {V : Type} (interpret : (K → V) → Expr K → V) (base : K → V)
    (writes : Std.HashMap K V) : Program K → State K V
  | [] => ⟨fun k => writes.getD k (base k)⟩
  | step :: rest =>
    let read := fun k => writes.getD k (base k)
    fill interpret base (writes.insert step.target (interpret read step.value)) rest

def run (steps : Program K) (input : K → Bool) : State K Bool :=
  fill Expr.eval input ∅ steps

/-- A backwards pass selects the writes needed by the requested ports.
    Removing a target *before* adding the reads keeps a previous write
    when this step updates a cell using its value from an earlier round. -/
structure Slice (K : Type) [DecidableEq K] [Hashable K] where
  steps : Program K
  inputs : Std.HashSet K

def retain (s : Assignment K) (rest : Slice K) : Slice K :=
  if s.target ∈ rest.inputs then
    ⟨s :: rest.steps, (rest.inputs.erase s.target).insertMany s.value.vars⟩
  else rest

def slice (steps : Program K) (ports : List K) : Slice K :=
  steps.foldr retain ⟨[],.ofList ports⟩

/-- Specialization with bounds folds even a closed weighted comparison. -/
private def constant : Expr K → Option Bool
  | .lit b => some b
  | _ => none

omit [DecidableEq K] [Hashable K] in
private theorem constant_correct (e : Expr K) (env : K → Bool) (v : Bool)
    (h : constant e = some v) : e.eval env = v := by
  cases e <;> simp_all [constant,Expr.eval]

/-- Propagate known inputs through the writes in order. A new unknown
    must shadow both an earlier constant and any initial value. -/
private def propagate (known : K → Option Bool) (writes : Std.HashMap K (Option Bool)) :
    Program K → Program K → Program K
  | [], acc => acc.reverse
  | step :: rest, acc =>
    let e := step.value.specialize (fun k => writes.getD k (known k)) (bounds := true)
    propagate known (writes.insert step.target (constant e)) rest ({step with value := e} :: acc)

private theorem propagate_acc (known : K → Option Bool)
    (writes : Std.HashMap K (Option Bool)) (steps acc : Program K) :
    propagate known writes steps acc = acc.reverse ++ propagate known writes steps [] := by
  induction steps generalizing writes acc with
  | nil => simp [propagate]
  | cons s rest ih =>
    rw [propagate, propagate, ih, ih _ [_]]
    simp

private theorem propagate_correct (known : K → Option Bool)
    (writes : Std.HashMap K (Option Bool)) (steps : Program K) (env : K → Bool)
    (agree : ∀ k b, writes.getD k (known k) = some b → env k = b) (k : K) :
    denote (propagate known writes steps []) env k = denote steps env k := by
  induction steps generalizing writes env with
  | nil => rfl
  | cons s rest ih =>
    rw [propagate, propagate_acc, List.reverse_singleton, List.singleton_append, denote, denote, ih]
    · simp [Expr.eval_specialize _ _ env agree true]
    · intro x b h
      rw [Std.HashMap.getD_insert] at h
      by_cases hx : x = s.target
      · subst x
        simp only [↓reduceIte]
        exact constant_correct _ env b (by simpa using h)
      · simp [hx,Ne.symm hx] at h ⊢
        exact agree x b h

def compile (steps : Program K) (input : K → Expr X) : State K (Expr X) :=
  fill Expr.subst input ∅ steps

/-- Any interpretation that preserves a relation on one expression preserves
    it after any sequence of writes, including overwrites of the same key. -/
private theorem simulate {V : Type} (op : (K → V) → Expr K → V) (R : V → Bool → Prop)
    (law : ∀ f g, (∀ k, R (f k) (g k)) → ∀ e, R (op f e) (e.eval g))
    (base : K → V) (writes : Std.HashMap K V) (steps : Program K) (env : K → Bool)
    (agree : ∀ k, R (writes.getD k (base k)) (env k)) (k : K) :
    R (fill op base writes steps k) (denote steps env k) := by
  induction steps generalizing writes env with
  | nil => exact agree k
  | cons step rest ih =>
    rw [fill, denote]
    apply ih
    intro a
    rw [Std.HashMap.getD_insert]
    by_cases eq : a = step.target
    · subst a
      simpa using law _ _ agree step.value
    · simpa [eq, Ne.symm eq] using agree a

theorem run_correct (steps : Program K) (input : K → Bool) (k : K) :
    run steps input k = denote steps input k := by
  apply simulate Expr.eval Eq _ input ∅ steps input (by simp) k
  intro f g h
  rw [show f = g from funext h]
  exact fun _ => rfl

/-- A known Boolean holds for every completion. An unknown result may
    reflect loose bounds, including correlations between weighted terms. -/
def analyze (steps : Program K) (known : K → Option Bool) : State K (Option Bool) :=
  fill (fun f e => constant (e.specialize f (bounds := true))) known ∅ steps

theorem analyze_correct (steps : Program K) (known : K → Option Bool) (env : K → Bool)
    (agree : ∀ k b, known k = some b → env k = b) (k : K) :
    ∀ b, analyze steps known k = some b → run steps env k = b := by
  rw [run_correct]
  apply simulate (fun f e => constant (e.specialize f (bounds := true)))
    (fun v x => ∀ b, v = some b → x = b) _ known ∅ steps env (by simpa using agree) k
  intro f g h e b hb
  rw [← Expr.eval_specialize e f g h true]
  exact constant_correct _ g b hb

/-- A query can discard irrelevant steps and vary any unobserved input.
    This holds even for programs writing the same key many times. -/
theorem slice_correct (steps : Program K) (ports : List K) (u v : K → Bool)
    (agree : ∀ k ∈ (slice steps ports).inputs, u k = v k) (k : K) (hk : k ∈ ports) :
    run (slice steps ports).steps u k = run steps v k := by
  rw [run_correct,run_correct]
  induction steps generalizing u v with
  | nil => exact agree k (by simpa [slice] using hk)
  | cons s rest ih =>
    change ∀ x ∈ (retain s (slice rest ports)).inputs, u x = v x at agree
    change denote (retain s (slice rest ports)).steps u k = denote (s :: rest) v k
    by_cases live : s.target ∈ (slice rest ports).inputs
    · simp only [retain, ite_eq_left live, denote] at agree ⊢
      apply ih
      intro x hx
      by_cases eq : x = s.target
      · simp only [ite_eq_left eq]
        apply Expr.eval_congr
        exact fun y hy => agree y (Std.HashSet.mem_insertMany_list.mpr (.inr (by simpa using hy)))
      · simp only [ite_eq_right eq]
        apply agree
        exact Std.HashSet.mem_insertMany_list.mpr (.inl (by simp [Ne.symm eq,hx]))
    · simp only [retain, ite_eq_right live, denote] at agree ⊢
      apply ih
      intro x hx
      have ne : x ≠ s.target := fun e => live (e ▸ hx)
      simpa [ne] using agree x hx

/-- Constant propagation can make a whole dependency irrelevant. Slice
    again so that the remaining computation can be run for many inputs. -/
def residual (steps : Program K) (ports : List K) (known : K → Option Bool) : Program K :=
  (slice (propagate known ∅ steps []) ports).steps

theorem residual_correct (steps : Program K) (ports : List K) (known : K → Option Bool)
    (env : K → Bool) (agree : ∀ k b, known k = some b → env k = b) (k : K) (hk : k ∈ ports) :
    run (residual steps ports known) env k = run steps env k := by
  unfold residual
  rw [slice_correct _ _ env env (fun _ _ => rfl) k hk, run_correct, run_correct]
  apply propagate_correct
  simpa using agree

theorem compile_correct (steps : Program K) (input : K → Expr X) (env : X → Bool) (k : K) :
    (compile steps input k).eval env =
      denote steps (fun a => (input a).eval env) k := by
  apply simulate Expr.subst (fun q b => q.eval env = b) _ input ∅ steps
    (fun a => (input a).eval env) (by simp) k
  intro f g h e
  rw [Expr.eval_subst, show (fun a => (f a).eval env) = g from funext h]

theorem specialize (steps : Program K) (input : K → Expr X) (env : X → Bool) (q : Expr K) :
    (q.subst (compile steps input)).eval env =
      q.eval (run steps (fun a => (input a).eval env)) := by
  rw [Expr.eval_subst]
  congr 1
  funext k
  rw [compile_correct, run_correct]

end Program
end Law
