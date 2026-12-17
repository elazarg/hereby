import Std

/-!
A condition is a finite expression in parameters. Substitution can identify
parameters, replace them by conditions or close them altogether. No assumption
of independence is implicit in a count.
-/
namespace Law

inductive Comparison where
  | lt | le | eq | ge | gt
  deriving DecidableEq, Repr

def Comparison.test (op : Comparison) (x y : Int) : Bool :=
  match op with
  | .lt => x < y
  | .le => x ≤ y
  | .eq => x == y
  | .ge => x ≥ y
  | .gt => x > y

/-- Signed weights allow quantities on both sides of a comparison.
    The smart constructor below supplies exactly one weight per candidate. -/
inductive Test where
  | all | any
  | linear (op : Comparison) (threshold : Int) (weights : List Int)
  deriving Repr

def Test.accepts (bs : List Bool) : Test → Bool
  | .all => bs.all id
  | .any => bs.any id
  | .linear op n ws =>
    op.test ((bs.zip ws).map fun (b,w) => if b then w else 0).sum n

inductive Expr (X : Type) where
  | lit (b : Bool)
  | var (x : X)
  | neg (body : Expr X)
  | group (op : Test) (n : Nat) (term : Fin n → Expr X)

namespace Expr
variable {X Y : Type}

def fold (op : Test) (qs : List (Expr X)) : Expr X :=
  let a := qs.toArray
  .group op a.size (fun i => a[i])

def all (qs : List (Expr X)) := fold .all qs
def any (qs : List (Expr X)) := fold .any qs
def linear (op : Comparison) (threshold : Int) (terms : List (Int × Expr X)) :=
  fold (.linear op threshold (terms.map Prod.fst)) (terms.map Prod.snd)

def count (op : Comparison) (n : Nat) (qs : List (Expr X)) :=
  linear op n (qs.map fun q => (1,q))

def total (op : Comparison) (n : Nat) (xs : List (Nat × Expr X)) :=
  linear op n (xs.map fun (k,q) => (k,q))

def eval (env : X → Bool) : Expr X → Bool
  | .lit b => b
  | .var x => env x
  | .neg q => !(eval env q)
  | .group op _ q => op.accepts (List.ofFn fun i => eval env (q i))

def subst (f : X → Expr Y) : Expr X → Expr Y
  | .lit b => .lit b
  | .var x => f x
  | .neg q => .neg (subst f q)
  | .group op _ q => fold op (List.ofFn fun i => subst f (q i))

def vars : Expr X → List X
  | .lit _ => []
  | .var x => [x]
  | .neg q => vars q
  | .group _ _ q => (List.ofFn fun i => vars (q i)).flatten

theorem eval_congr (q : Expr X) {u v : X → Bool} (h : ∀ x ∈ q.vars, u x = v x) :
    q.eval u = q.eval v := by
  induction q with
  | lit => rfl
  | var x => exact h x (by simp [vars])
  | neg q ih => rw [eval,eval,ih h]
  | group op n f ih =>
    simp only [eval]
    apply congrArg op.accepts
    apply congrArg List.ofFn
    funext i
    apply ih i
    exact fun x hx => h x (List.mem_flatten.mpr ⟨_,List.mem_ofFn.mpr ⟨i,rfl⟩,hx⟩)

theorem eval_fold (qs : List (Expr X)) (op : Test) (env : X → Bool) :
    (fold op qs).eval env = op.accepts (qs.map (eval env)) := by
  simp only [fold, eval]
  congr 1
  apply List.ext_getElem <;> simp

theorem eval_linear (op : Comparison) (threshold : Int) (terms : List (Int × Expr X))
    (env : X → Bool) :
    (linear op threshold terms).eval env =
      op.test (terms.map fun (w,q) => if q.eval env then w else 0).sum threshold := by
  rw [linear, eval_fold, Test.accepts]
  congr 2
  induction terms with
  | nil => rfl
  | cons term terms ih => simp only [List.map_cons, List.zip_cons_cons, ih]

theorem eval_subst (q : Expr X) (f : X → Expr Y) (env : Y → Bool) :
    (q.subst f).eval env = q.eval (fun x => (f x).eval env) := by
  induction q <;> simp_all [subst, eval, eval_fold, List.map_ofFn, Function.comp_def]

@[simp] theorem eval_all (qs : List (Expr X)) (env : X → Bool) :
    (all qs).eval env = true ↔ ∀ q ∈ qs, q.eval env = true := by
  simp [all, eval_fold, Test.accepts, List.all_eq_true]

@[simp] theorem eval_any (qs : List (Expr X)) (env : X → Bool) :
    (any qs).eval env = true ↔ ∃ q ∈ qs, q.eval env = true := by
  simp [any, eval_fold, Test.accepts, List.any_eq_true]

theorem eval_any_map (xs : List Y) (f : Y → Expr X) (p : X → Bool) :
    (any (xs.map f)).eval p = true ↔ ∃ a ∈ xs, (f a).eval p = true := by
  simp only [eval_any, List.mem_map]
  constructor
  · rintro ⟨_,⟨a,ha,rfl⟩,ok⟩
    exact ⟨a,ha,ok⟩
  · rintro ⟨a,ha,ok⟩
    exact ⟨_,⟨a,ha,rfl⟩,ok⟩

/-- Partial assignments may leave other choices free. The family is inhabited. -/
def every (q : Expr X) (first : X → Expr Y) (rest : List (X → Expr Y)) :=
  all ((first :: rest).map fun f => q.subst f)

theorem eval_every (q : Expr X) (first : X → Expr Y) (rest : List (X → Expr Y))
    (w : Y → Bool) :
    (q.every first rest).eval w = true ↔
      ∀ f ∈ first :: rest, q.eval (fun x => (f x).eval w) = true := by
  simp only [every, eval_all, List.forall_mem_map, eval_subst]

/-! Simplify only what follows from literal inputs. A false conjunct or a
    true disjunct can remove a dependency entirely. This pass runs after
    validation, so a discarded branch cannot hide a missing reference. -/

private def isLit (v : Bool) : Expr X → Bool
  | .lit b => b == v
  | _ => false

private def reduceGroup (op : Test) (xs : List (Expr X)) : Expr X :=
  match op with
  | .all => if xs.any (isLit false) then .lit false
            else if xs.all (isLit true) then .lit true else all xs
  | .any => if xs.any (isLit true) then .lit true
            else if xs.all (isLit false) then .lit false else any xs
  | op => fold op xs

private theorem eval_reduceGroup (op : Test) (xs : List (Expr X)) (w : X → Bool) :
    (reduceGroup op xs).eval w = op.accepts (xs.map (eval w)) := by
  have lit (b : Bool) (q : Expr X) (h : isLit b q = true) : q.eval w = b := by
    cases q <;> simp_all [isLit, eval]
  cases op with
  | all =>
    simp only [reduceGroup]
    split
    · next h =>
      obtain ⟨x,hx,h⟩ := List.any_eq_true.mp h
      simp [eval, Test.accepts]
      exact ⟨x,hx,lit false x h⟩
    split
    · next h =>
      simp [eval, Test.accepts, List.all_eq_true]
      exact fun x hx => lit true x (List.all_eq_true.mp h x hx)
    exact eval_fold ..
  | any =>
    simp only [reduceGroup]
    split
    · next h =>
      obtain ⟨x,hx,h⟩ := List.any_eq_true.mp h
      simp [eval, Test.accepts, List.any_eq_true]
      exact ⟨x,hx,lit true x h⟩
    split
    · next h =>
      simp [eval, Test.accepts]
      exact fun x hx => lit false x (List.all_eq_true.mp h x hx)
    exact eval_fold ..
  | linear => exact eval_fold ..

private def reduceNeg : Expr X → Expr X
  | .lit b => .lit (!b)
  | q => .neg q

def specialize (known : X → Option Bool) : Expr X → Expr X
  | .lit b => .lit b
  | .var x => match known x with | some b => .lit b | none => .var x
  | .neg q => reduceNeg (specialize known q)
  | .group op _ q => reduceGroup op (List.ofFn fun i => specialize known (q i))

theorem eval_specialize (q : Expr X) (known : X → Option Bool) (w : X → Bool)
    (agrees : ∀ x b, known x = some b → w x = b) :
    (q.specialize known).eval w = q.eval w := by
  induction q with
  | lit => rfl
  | var x =>
    cases h : known x with
    | none => simp [specialize, h, eval]
    | some b => simp [specialize, h, eval, agrees x b h]
  | neg q ih =>
    simp only [specialize, eval, ← ih]
    cases specialize known q <;> simp [reduceNeg, eval]
  | group op n q ih =>
    simp [specialize, eval_reduceGroup, eval, List.map_ofFn, Function.comp_def, ih]

end Expr
end Law
