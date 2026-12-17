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

def compile (steps : Program K) (input : K → Expr X) : State K (Expr X) :=
  fill Expr.subst input ∅ steps

/-- One simulation applies to the direct evaluator and the compiler. -/
private theorem simulate {V : Type} (op : (K → V) → Expr K → V) (see : V → Bool)
    (law : ∀ f e, see (op f e) = e.eval (fun k => see (f k)))
    (base : K → V) (writes : Std.HashMap K V) (steps : Program K) (k : K) :
    see (fill op base writes steps k) =
      denote steps (fun a => see (writes.getD a (base a))) k := by
  induction steps generalizing writes with
  | nil => rfl
  | cons step rest ih =>
    rw [fill, ih, denote]
    congr 1
    funext a
    rw [Std.HashMap.getD_insert]
    by_cases eq : a = step.target
    · subst a
      simp [law]
    · simp [eq, Ne.symm eq]

theorem run_correct (steps : Program K) (input : K → Bool) (k : K) :
    run steps input k = denote steps input k := by
  simpa [run] using simulate Expr.eval id (by intros; rfl) input ∅ steps k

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

theorem compile_correct (steps : Program K) (input : K → Expr X) (env : X → Bool) (k : K) :
    (compile steps input k).eval env =
      denote steps (fun a => (input a).eval env) k := by
  simpa [compile] using simulate Expr.subst (Expr.eval env)
    (fun f e => Expr.eval_subst e f env) input ∅ steps k

theorem specialize (steps : Program K) (input : K → Expr X) (env : X → Bool) (q : Expr K) :
    (q.subst (compile steps input)).eval env =
      q.eval (run steps (fun a => (input a).eval env)) := by
  rw [Expr.eval_subst]
  congr 1
  funext k
  rw [compile_correct, run_correct]

end Program
end Law
