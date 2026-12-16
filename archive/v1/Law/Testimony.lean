import Law.Alternatives

/-! A statement is a bundle of signed judgments about this file.
   Its registration time and the time it describes may differ.
   The file supplies the set of permissible reconstructions. -/
namespace Law.Testimony
open Law.Rel

structure Stamp where
  recorded : Nat
  effective : Nat
  deriving Repr, DecidableEq

def Stamp.visible (v : Stamp) (onDay known : Nat) :=
  decide (v.effective ≤ onDay ∧ v.recorded ≤ known)

structure Statement where
  id : String
  bySource : String
  stamp : Stamp
  claims : Answers
  deriving Repr, DecidableEq

structure Retraction where
  target : String
  bySource : String
  stamp : Stamp
  deriving Repr, DecidableEq

inductive Policy where
  | strict
  | together
  | apart
  | requireSource (name : String)
  deriving Repr, DecidableEq

structure File where
  policy : Policy
  statements : List Statement
  withdrawals : List Retraction
  deriving Repr, DecidableEq

def active (f : File) (day known : Nat) := f.statements.filter fun s =>
  s.stamp.visible day known && !f.withdrawals.any fun r =>
    r.target == s.id && r.bySource == s.bySource && r.stamp.visible day known

/-- No later filing can change a reconstruction made with the old cutoff. -/
theorem no_leak (f : File) (s : Statement) (r : Retraction) (d k : Nat)
    (hs : k < s.stamp.recorded) (hr : k < r.stamp.recorded) :
    active {f with statements := s :: f.statements, withdrawals := r :: f.withdrawals}
      d k = active f d k := by
  have a : s.stamp.visible d k = false := by simp [Stamp.visible,Nat.not_le.mpr hs]
  have b : r.stamp.visible d k = false := by simp [Stamp.visible,Nat.not_le.mpr hr]
  simp [active,a,b]

theorem prospective (f : File) (r : Retraction) (d k : Nat) (h : d < r.stamp.effective) :
    active {f with withdrawals := r :: f.withdrawals} d k = active f d k := by
  have b : r.stamp.visible d k = false := by simp [Stamp.visible,Nat.not_le.mpr h]
  simp [active,b]

/-- Whole statements are the default units of disagreement. Splitting one
    deliberately changes the semantics. Identity includes the claim. -/
def units (p : Policy) (xs : List Statement) :=
  match p with
  | .apart => xs.flatMap fun (x : Statement) => x.claims.map fun c => {x with claims := [c]}
  | _ => xs

def accepts (r : Row) (s : Statement) :=
  s.claims.all fun (key,b) => r.answers.lookup key == some b

def support (ss : List Statement) (r : Row) := ss.filter (accepts r)

def required (p : Policy) (s : Statement) : Bool := match p with
  | .strict => true
  | .requireSource src => s.bySource == src
  | _ => false

def contains [DecidableEq α] (xs ys : List α) := ys.all xs.contains

theorem contains_iff [DecidableEq α] (xs ys : List α) :
    contains xs ys = true ↔ ys ⊆ xs := by
  simp [contains,List.subset_def]

/-- Prefer a reconstruction only when it keeps everything the other
    kept and at least one additional unit. No voting or file-order ties. -/
def frontier {W U : Type} [DecidableEq U] (rs : List W) (kept : W → List U) :=
  rs.filter fun r => rs.all fun other =>
    !contains (kept other) (kept r) || contains (kept r) (kept other)

/-- A subset of the units is jointly tenable if at least one permitted
    reconstruction accepts every member. -/
def tenable {W U : Type} (rs : List W) (kept : W → List U) (us : List U) :=
  ∃ r ∈ rs, us ⊆ kept r

theorem frontier_iff {W U : Type} [DecidableEq U] (rs : List W) (kept : W → List U) (r : W) :
    r ∈ frontier rs kept ↔ r ∈ rs ∧
      ∀ us, tenable rs kept us → kept r ⊆ us → us ⊆ kept r := by
  have eq (x y : List U) : (!contains x y || contains y x) = true ↔ (y ⊆ x → x ⊆ y) := by
    cases h : contains x y with
    | true => simp [contains_iff,(contains_iff x y).mp h]
    | false =>
      have bad : ¬ y ⊆ x := fun sub => by simp [(contains_iff x y).mpr sub] at h
      simp [bad]
  simp only [frontier,List.mem_filter,List.all_eq_true,eq]
  constructor
  · rintro ⟨mem,maximal⟩
    refine ⟨mem,?_⟩
    rintro us ⟨v,h,sub⟩ below
    exact List.Subset.trans sub (maximal v h (List.Subset.trans below sub))
  · rintro ⟨mem,maximal⟩
    exact ⟨mem,fun v h => maximal _ ⟨v,h,List.Subset.refl _⟩⟩

def resolve (p : Policy) (live : List Statement) (rs : List Row) :=
  let us := units p live
  let eligible := rs.filter fun r => (us.filter (required p)).all (accepts r)
  frontier eligible (support us)

def subsets : List α → List (List α)
  | [] => [[]]
  | x :: xs => let ss := subsets xs; ss ++ ss.map (x :: ·)

/-- Diagnose minimal inconsistent sets of original statements, even for
    a policy allowing their individual findings to be considered apart. -/
def clashes (rs : List Row) (ss : List Statement) :=
  let possible := fun xs => rs.any fun r => xs.all (accepts r)
  (subsets ss).filter fun xs =>
    !possible xs && xs.all fun s => possible (xs.erase s)

structure Review where
  policy : Policy
  current : List Statement
  all : List Row
  retained : List Row
  conflicts : List (List Statement)
  deriving Repr

def review (f : File) (day known : Nat) (rs : List Row) : Review :=
  let xs := active f day known
  ⟨f.policy,xs,rs,resolve f.policy xs rs,clashes rs xs⟩

end Law.Testimony
