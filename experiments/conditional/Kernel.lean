import Law.Relations.Quantities

/-!
Finite conditions after grounding. A leaf is an explicit parameter. The same
parameter has one value throughout a world. Clause switches act on every
application of the named provision. Closing a roster and identifying its
distinct members belong to the caller.
-/
namespace Conditional

inductive Fold where
  | all
  | any
  | count (op : Law.Rel.Bound) (threshold : Nat)

def Fold.apply (votes : List Bool) : Fold → Bool
  | .all => votes.all id
  | .any => votes.any id
  | .count op k => op.test (votes.count true) k

inductive Expr (X : Type) where
  | lit (b : Bool)
  | input (x : X)
  | neg (q : Expr X)
  | clause (label : String) (body : Expr X)
  | group (op : Fold) (n : Nat) (term : Fin n → Expr X)

namespace Expr
variable {X Y : Type}

def fold (op : Fold) (qs : List (Expr X)) : Expr X :=
  .group op qs.length (fun i => qs[i])

def all (qs : List (Expr X)) := fold .all qs
def any (qs : List (Expr X)) := fold .any qs
def count (op : Law.Rel.Bound) (k : Nat) (qs : List (Expr X)) :=
  fold (.count op k) qs

def eval (w : X → Bool) (enabled : String → Bool) : Expr X → Bool
  | .lit b => b
  | .input x => w x
  | .neg q => !(eval w enabled q)
  | .clause label q => enabled label && eval w enabled q
  | .group op _ q => op.apply (List.ofFn fun i => eval w enabled (q i))

def run (q : Expr X) (w : X → Bool) := q.eval w (fun _ => true)

/-- Substitute conditions, including correlated conditions, for inputs. -/
def subst (f : X → Expr Y) : Expr X → Expr Y
  | .lit b => .lit b
  | .input x => f x
  | .neg q => .neg (subst f q)
  | .clause l q => .clause l (subst f q)
  | .group op n q => .group op n (fun i => subst f (q i))

theorem eval_subst (q : Expr X) (f : X → Expr Y) (w : Y → Bool) (on : String → Bool) :
    (q.subst f).eval w on = q.eval (fun x => (f x).eval w on) on := by
  induction q <;> simp_all [subst, eval]

theorem eval_fold (qs : List (Expr X)) (op : Fold) (w : X → Bool) (on : String → Bool) :
    (fold op qs).eval w on = op.apply (qs.map (eval w on)) := by
  simp only [fold, eval]
  congr 1
  apply List.ext_getElem <;> simp

@[simp] theorem eval_all (qs : List (Expr X)) (w : X → Bool) (on : String → Bool) :
    (all qs).eval w on = true ↔ ∀ q ∈ qs, q.eval w on = true := by
  simp [all, eval_fold, Fold.apply, List.all_eq_true]

@[simp] theorem eval_any (qs : List (Expr X)) (w : X → Bool) (on : String → Bool) :
    (any qs).eval w on = true ↔ ∃ q ∈ qs, q.eval w on = true := by
  simp [any, eval_fold, Fold.apply, List.any_eq_true]

@[simp] theorem eval_any_map (xs : List Y) (f : Y → Expr X)
    (p : X → Bool) (on : String → Bool) :
    (any (xs.map f)).eval p on = true ↔ ∃ a ∈ xs, (f a).eval p on = true := by
  simp only [eval_any, List.mem_map]
  constructor
  · rintro ⟨_,⟨a,ha,rfl⟩,ok⟩
    exact ⟨a,ha,ok⟩
  · rintro ⟨a,ha,ok⟩
    exact ⟨_,⟨a,ha,rfl⟩,ok⟩

/-- Eliminate explicit alternatives, leaving the other parameters free.
    The family must be inhabited. A roster inside a clause can still be empty. -/
def every (q : Expr X) (first : X → Expr Y) (others : List (X → Expr Y)) :=
  all ((first :: others).map fun f => q.subst f)

theorem eval_every (q : Expr X) (first : X → Expr Y) (others : List (X → Expr Y))
    (w : Y → Bool) (on : String → Bool) :
    (q.every first others).eval w on = true ↔
      ∀ f ∈ first :: others, q.eval (fun x => (f x).eval w on) on = true := by
  simp only [every, eval_all, List.forall_mem_map, eval_subst]

def someWorld (q : Expr X) (first : X → Expr Y) (others : List (X → Expr Y)) :=
  any ((first :: others).map fun f => q.subst f)

theorem eval_someWorld (q : Expr X) (first : X → Expr Y) (others : List (X → Expr Y))
    (w : Y → Bool) (on : String → Bool) :
    (q.someWorld first others).eval w on = true ↔
      ∃ f ∈ first :: others, q.eval (fun x => (f x).eval w on) on = true := by
  simp only [someWorld, eval_any_map, eval_subst]

/-- A missing mandatory observation aborts grounding, even under a disabled
    clause or false conjunct. The provider explicitly returns a parameter
    when it promises an unsettled value. -/
def resolve (read : X → Except String (Expr Y)) : Expr X → Except String (Expr Y)
  | .lit b => pure (.lit b)
  | .input x => read x
  | .neg q => return .neg (← resolve read q)
  | .clause l q => return .clause l (← resolve read q)
  | .group op _ q => return fold op (← List.ofFnM fun i => resolve read (q i))

end Expr
end Conditional
