import Std

/-! A finite query may be asked about a world, an observation or a whole
    family. Libraries choose the two types and how to transport a test.
    Only positive, non-vacuous operators share these two laws. -/
namespace Law.Modal

abbrev Test (X : Type) := X → Bool

structure Operator (X Y : Type) where
  eval : Test Y → Test X
  strict : ∀ x, eval (fun _ => false) x = false
  mono : ∀ {p q : Test Y}, (∀ y, p y = true → q y = true) →
    ∀ x, eval p x = true → eval q x = true

variable {X Y Z : Type}

/-- First use the outer operator, then the inner one. The intermediate
    type distinguishes a family of worlds from a single world. -/
def Operator.comp (outer : Operator X Y) (inner : Operator Y Z) : Operator X Z where
  eval p := outer.eval (inner.eval p)
  strict x := by rw [funext inner.strict,outer.strict]
  mono h := outer.mono (inner.mono h)

def possible (reach : X → List Y) : Operator X Y where
  eval p x := (reach x).any p
  strict x := by simp
  mono h x ok := by
    obtain ⟨y,hy,yes⟩ := List.any_eq_true.mp ok
    exact List.any_eq_true.mpr ⟨y,hy,h y yes⟩

theorem possible_iff (reach : X → List Y) (p : Test Y) (x : X) :
    (possible reach).eval p x = true ↔ ∃ y ∈ reach x, p y = true :=
  List.any_eq_true

def necessary (reach : X → List Y) : Operator X Y where
  eval p x := !(reach x).isEmpty && (reach x).all p
  strict x := by cases reach x <;> simp
  mono h x ok := by
    obtain ⟨ne,all⟩ := Bool.and_eq_true_iff.mp ok
    exact Bool.and_eq_true_iff.mpr ⟨ne,List.all_eq_true.mpr fun y hy =>
      h y (List.all_eq_true.mp all y hy)⟩

theorem necessary_iff (reach : X → List Y) (p : Test Y) (x : X) :
    (necessary reach).eval p x = true ↔ reach x ≠ [] ∧ ∀ y ∈ reach x, p y = true := by
  simp [necessary,List.all_eq_true]

/-- A signal is a projection supplied by a particular observer. -/
def bySignal [DecidableEq Y] (worlds : List X) (see : X → Y) : Operator Y X :=
  necessary fun s => worlds.filter (fun w => see w == s)

theorem bySignal_iff [DecidableEq Y] (worlds : List X) (see : X → Y)
    (p : Test X) (s : Y) : (bySignal worlds see).eval p s = true ↔
    (∃ x ∈ worlds, see x = s) ∧ ∀ y ∈ worlds, see y = s → p y = true := by
  rw [bySignal,necessary_iff]
  refine and_congr ?_ (by simp)
  constructor
  · intro h
    obtain ⟨x,hx⟩ := List.exists_mem_of_ne_nil _ h
    exact ⟨x,by simpa using hx⟩
  · rintro ⟨x,hx,eq⟩
    exact List.ne_nil_of_mem (show x ∈ _ from by simp [hx,eq])

/-- Pointed knowledge, suitable for nesting with a different observer.
    Reject outside points, even if their observation happens to match. -/
def knows [DecidableEq X] [DecidableEq Y] (worlds : List X) (see : X → Y) : Operator X X :=
  necessary fun x => if x ∈ worlds then worlds.filter (fun y => see y == see x) else []

theorem knows_iff [DecidableEq X] [DecidableEq Y] (worlds : List X) (see : X → Y)
    (p : Test X) (x : X) : (knows worlds see).eval p x = true ↔
    x ∈ worlds ∧ ∀ y ∈ worlds, see y = see x → p y = true := by
  unfold knows
  rw [necessary_iff]
  by_cases hx : x ∈ worlds
  · have mem : x ∈ worlds.filter (fun y => see y == see x) := by simp [hx]
    simp [hx,List.ne_nil_of_mem mem]
  · simp [hx]

theorem knows_at [DecidableEq X] [DecidableEq Y] {worlds : List X} {x : X}
    (hx : x ∈ worlds) (see : X → Y) (p : Test X) :
    (knows worlds see).eval p x = (bySignal worlds see).eval p (see x) := by
  simp [knows,bySignal,necessary,hx]

theorem factive [DecidableEq X] [DecidableEq Y] {worlds : List X} {see : X → Y}
    {p : Test X} {x : X} (h : (knows worlds see).eval p x = true) : p x = true := by
  obtain ⟨hx,all⟩ := (knows_iff _ _ _ _).mp h
  exact all x hx rfl

end Law.Modal
