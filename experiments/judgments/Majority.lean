import Std

/-!
The median property for a nonempty family of possible Boolean answers.
Only the questions on the agenda need to be finite. They may include
different cases, provided one and the same account answers all of them.
-/
namespace Judgments

variable {Q : Type} (possible : (Q → Bool) → Prop)

def Extends (qs : List Q) (a : Q → Bool) : Prop :=
  ∃ r, possible r ∧ ∀ i ∈ qs, r i = a i

def PairwiseComplete : Prop :=
  ∀ (qs : List Q) (a : Q → Bool),
    (∀ i ∈ qs, ∀ j ∈ qs, ∃ r, possible r ∧ r i = a i ∧ r j = a j) →
      Extends possible qs a

def vote (a b c : Bool) := (a && b) || (a && c) || (b && c)

def Three : Prop :=
  ∀ (qs : List Q) x y z, possible x → possible y → possible z →
    Extends possible qs (fun i => vote (x i) (y i) (z i))

/-- A fixed panel with one vote per member on the questions retained.
An even panel may leave tied questions off the agenda. -/
def Panels : Prop :=
  ∀ (qs : List Q) (rs : List (Q → Bool)) (a : Q → Bool),
    (∀ r ∈ rs, possible r) →
    (∀ i ∈ qs, rs.length < 2 * rs.countP (fun r => r i == a i)) →
      Extends possible qs a

private theorem agrees (x y z b : Bool)
    (h : (x = b ∧ y = b) ∨ (x = b ∧ z = b) ∨ (y = b ∧ z = b)) :
    vote x y z = b := by
  cases x <;> cases y <;> cases z <;> cases b <;> simp_all [vote]

/-- Omit each of three questions in turn. Every question is retained
in at least two of the shorter agendas. -/
theorem three_to_pairs (someRow : ∃ r, possible r) (h : Three possible) :
    PairwiseComplete possible := by
  intro qs a
  induction qs using (measure (@List.length Q)).wf.induction with
  | _ qs ih =>
    intro pair
    match qs with
    | [] =>
      obtain ⟨r, hr⟩ := someRow
      exact ⟨r, hr, by simp⟩
    | [i] =>
      obtain ⟨r, hr, hi, _⟩ := pair i (by simp) i (by simp)
      exact ⟨r, hr, by simpa using hi⟩
    | [i,j] =>
      obtain ⟨r, hr, hi, hj⟩ := pair i (by simp) j (by simp)
      exact ⟨r, hr, by simp [hi,hj]⟩
    | i :: j :: k :: rest =>
      have smaller (us : List Q) (sub : ∀ q ∈ us, q ∈ i :: j :: k :: rest)
          (lt : us.length < (i :: j :: k :: rest).length) : Extends possible us a :=
        ih us lt (fun u hu v hv => pair u (sub u hu) v (sub v hv))
      obtain ⟨x, hx, ex⟩ := smaller (j :: k :: rest) (by simp; grind) (by simp)
      obtain ⟨y, hy, ey⟩ := smaller (i :: k :: rest) (by simp; grind) (by simp)
      obtain ⟨z, hz, ez⟩ := smaller (i :: j :: rest) (by simp; grind) (by simp)
      obtain ⟨r, hr, er⟩ := h (i :: j :: k :: rest) x y z hx hy hz
      refine ⟨r, hr, fun u hu => ?_⟩
      rw [er u hu]
      apply agrees
      simp only [List.mem_cons] at hu ex ey ez
      grind

private theorem count_disjoint {A : Type} (p q : A → Bool) (xs : List A)
    (disjoint : ∀ x ∈ xs, p x = true → q x = true → False) :
    xs.countP p + xs.countP q ≤ xs.length := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    have left := ih (fun y hy => disjoint y (List.mem_cons_of_mem x hy))
    have head := disjoint x (by simp)
    simp only [List.countP_cons, List.length_cons]
    split <;> split <;> grind

theorem pairs_to_panels (pairs : PairwiseComplete possible) : Panels possible := by
  intro qs rs a admitted major
  apply pairs
  intro i hi j hj
  apply Classical.byContradiction
  intro none
  have h := count_disjoint (fun r => r i == a i) (fun r => r j == a j) rs
    (fun r hr pi pj => none ⟨r, admitted r hr, by simpa using pi, by simpa using pj⟩)
  have l := major i hi
  have r := major j hj
  omega

theorem panels_to_three (panels : Panels possible) : Three possible := by
  intro qs x y z hx hy hz
  apply panels qs [x,y,z] _ (by simp [hx,hy,hz])
  intro i _
  cases h₁ : x i <;> cases h₂ : y i <;> cases h₃ : z i <;>
    simp [h₁, h₂, h₃, vote]

theorem median (h : ∃ r, possible r) : Three possible ↔ PairwiseComplete possible :=
  ⟨three_to_pairs possible h, fun p => panels_to_three possible (pairs_to_panels possible p)⟩

theorem panels_iff_three (h : ∃ r, possible r) : Panels possible ↔ Three possible :=
  ⟨panels_to_three possible, fun t => pairs_to_panels possible (three_to_pairs possible h t)⟩

end Judgments
