/-! When can a law be evaluated from the separate frequencies of its
    findings, with no independence assumption? These are propositions
    about arbitrary predicates. No enumeration or decision procedure is
    required. Repetition in a list represents a rational weighting. -/
namespace Weights.Marginals
noncomputable section
open Classical

variable {I : Type}
abbrev Record (I : Type) := I → Bool

def total {Ω : Type} (f : Ω → Int) : List Ω → Int
  | [] => 0
  | x :: xs => f x + total f xs

theorem total_append {Ω : Type} (f : Ω → Int) (xs ys : List Ω) :
    total f (xs ++ ys) = total f xs + total f ys := by
  induction xs with
  | nil => simp [total]
  | cons x xs ih => simp [total,ih,Int.add_assoc]

private theorem total_copies {Ω : Type} (f : Ω → Int) (x : Ω) (n : Nat) :
    total f (List.replicate n x) = n * f x := by
  induction n with
  | zero => simp [total]
  | succ n ih => simp [List.replicate_succ,total,ih,Int.add_mul,Int.add_comm]

/-- A finding, possibly negated. -/
def lit (i : I) (value : Bool) (x : Record I) : Int := if x i = value then 1 else 0

def Same (xs ys : List (Record I)) : Prop :=
  xs.length = ys.length ∧ ∀ i b, total (lit i b) xs = total (lit i b) ys

def Known (f : Record I → Int) : Prop :=
  ∀ xs ys, Same xs ys → total f xs = total f ys

/-- The law can use any finite set of findings in a possibly infinite vocabulary. -/
def Local (f : Record I → Int) : Prop :=
  ∃ inputs : List I, ∀ x y : Record I, (∀ i ∈ inputs, x i = y i) → f x = f y

variable {f g : Record I → Int}

theorem Known.sub (hf : Known f) (hg : Known g) : Known (fun x => f x - g x) := by
  have sub (xs) : total (fun x => f x - g x) xs = total f xs - total g xs := by
    induction xs with
    | nil => simp [total]
    | cons x xs ih => simp only [total,ih]; omega
  intro xs ys same
  rw [sub,sub,hf xs ys same,hg xs ys same]

theorem known_lit (i : I) (b : Bool) : Known (lit i b) := fun _ _ same => same.2 i b

private def flip (x : Record I) (i : I) : Record I :=
  fun j => if j = i then !x i else x j

/-- Exchanging one finding between two records preserves every marginal.
    Its effect on an identified score is independent of the other findings. -/
private theorem edge (known : Known f) (z x : Record I) (i : I) (same : x i = z i) :
    f (flip x i) + f z = f x + f (flip z i) := by
  have eq : Same [flip x i,z] [x,flip z i] := by
    refine ⟨rfl,?_⟩
    intro j b
    by_cases h : j = i
    · subst j
      simp [total,lit,flip,same,Int.add_comm]
    · simp [total,lit,flip,h]
  simpa [total] using known _ _ eq

private theorem flip_flip (x : Record I) (i : I) : flip (flip x i) i = x := by
  funext j
  by_cases h : j = i <;> simp [flip,h]

/-- At every vertex of a nonconstant identified score there is a
    neighboring vertex with a different score. -/
private theorem neighbor (known : Known f) (finite : Local f) (z w : Record I) (ne : f z ≠ f w) :
    ∃ i, f (flip z i) ≠ f z := by
  apply Classical.byContradiction
  intro h
  have flat (x : Record I) (i : I) : f (flip x i) = f x := by
    have base : f (flip z i) = f z := Classical.byContradiction fun bad => h ⟨i,bad⟩
    by_cases same : x i = z i
    · have := edge known z x i same
      omega
    · have opposite : flip x i i = z i := by
        simp only [flip,ite_true]
        revert same
        cases x i <;> cases z i <;> decide
      have eq := edge known z (flip x i) i opposite
      rw [flip_flip] at eq
      omega
  have reach (s : List I) : ∃ v, f v = f z ∧ ∀ i ∈ s, v i = w i := by
    induction s with
    | nil => exact ⟨z,rfl,by simp⟩
    | cons i rest ih =>
      obtain ⟨v,eq,done⟩ := ih
      by_cases same : v i = w i
      · exact ⟨v,eq,by simpa using And.intro same done⟩
      · refine ⟨flip v i,(flat v i).trans eq,?_⟩
        intro j mem
        by_cases hji : j = i
        · subst j
          simp only [flip,ite_true]
          revert same
          cases v i <;> cases w i <;> decide
        · simpa [flip,hji] using done j ((List.mem_cons.mp mem).resolve_left hji)
  obtain ⟨inputs,depends⟩ := finite
  obtain ⟨v,eq,agrees⟩ := reach inputs
  exact ne (eq.symm.trans (depends v w agrees))

private theorem unit_edge (known : Known f) (z : Record I) (i : I)
    (unit : f (flip z i) = f z + 1 ∨ f (flip z i) = f z - 1) :
    ∃ b, ∀ x, f (flip x i) = if x i = b then f x - 1 else f x + 1 := by
  have step (x : Record I) :
      f (flip x i) - f x = if x i = z i then f (flip z i) - f z else f z - f (flip z i) := by
    split
    next same => have := edge known z x i same; omega
    next diff =>
      have opposite : flip x i i = z i := by
        simp only [flip,ite_true]
        revert diff
        cases x i <;> cases z i <;> decide
      have eq := edge known z (flip x i) i opposite
      rw [flip_flip] at eq
      omega
  rcases unit with up | down
  · refine ⟨!z i,fun x => ?_⟩
    have eq := step x
    cases hx : x i <;> cases hz : z i <;> simp [hx,hz] at eq ⊢ <;> omega
  · refine ⟨z i,fun x => ?_⟩
    have eq := step x
    split at eq <;> split <;> first | contradiction | omega

/-- On a full cube a nonconstant yes/no conclusion has a probability
    fixed by the finding marginals exactly when it is a literal. -/
theorem binary_iff (finite : Local f) (range : ∀ x, 0 ≤ f x ∧ f x ≤ 1)
    (z w : Record I) (zero : f z = 0) (one : f w = 1) :
    Known f ↔ ∃ i b, f = lit i b := by
  constructor
  · intro known
    obtain ⟨i,ne⟩ := neighbor known finite z w (by omega)
    obtain ⟨b,step⟩ := unit_edge known z i (by have := range (flip z i); omega)
    refine ⟨i,b,?_⟩
    funext x
    have := range x
    have other := range (flip x i)
    rw [step] at other
    unfold lit
    split <;> split at other <;> first | contradiction | omega
  · rintro ⟨i,b,rfl⟩
    exact known_lit i b

/-- Three values -1, 0, 1 force a difference of two literals. Removing
    one unit of influence leaves a binary score. -/
theorem difference_iff (finite : Local f) (range : ∀ x, -1 ≤ f x ∧ f x ≤ 1)
    (z w v : Record I) (zero : f z = 0) (win : f w = 1) (loss : f v = -1) :
    Known f ↔ ∃ i b j c, ∀ x, f x = lit i b x - lit j c x := by
  constructor
  · intro known
    obtain ⟨i,ne⟩ := neighbor known finite z w (by omega)
    obtain ⟨b,step⟩ := unit_edge known z i (by have := range (flip z i); omega)
    let g := fun x => lit i b x - f x
    have small (x) : 0 ≤ g x ∧ g x ≤ 1 := by
      have := range x
      have other := range (flip x i)
      rw [step] at other
      unfold g lit
      split <;> split at other <;> first | contradiction | omega
    have localG : Local g := by
      obtain ⟨inputs,dep⟩ := finite
      refine ⟨i :: inputs,fun x y h => ?_⟩
      simp only [g,lit,h i List.mem_cons_self,dep x y fun j mem => h j (List.mem_cons_of_mem i mem)]
    have gw : g w = 0 := by
      have h := small w
      unfold g lit at h ⊢
      split at h <;> split <;> first | contradiction | omega
    have gv : g v = 1 := by
      have h := small v
      unfold g lit at h ⊢
      split at h <;> split <;> first | contradiction | omega
    obtain ⟨j,c,eq⟩ := (binary_iff localG small w v gw gv).mp ((known_lit i b).sub known)
    refine ⟨i,b,j,c,fun x => ?_⟩
    rw [← eq]
    unfold g
    omega
  · rintro ⟨i,b,j,c,eq⟩
    rw [funext eq]
    exact (known_lit i b).sub (known_lit j c)

variable {e c : Record I → Prop} {a b : Nat}

/-- A vote for the claim contributes b, one against costs a. The total
    compares P(c | e) with a/(a+b). Records outside e abstain. -/
def score (e c : Record I → Prop) (a b : Nat) (x : Record I) : Int :=
  if e x then (if c x then (b : Int) else -(a : Int)) else 0

def Meets (strict : Bool) (t : Int) : Prop := if strict then 0 < t else 0 ≤ t

/-- Does agreement on the separate marginals always settle this single
    threshold? Only populations in which the observation occurs count. -/
def Decides (e c : Record I → Prop) (a b : Nat) (strict : Bool) : Prop :=
  ∀ xs ys, Same xs ys → (∃ x ∈ xs, e x) → (∃ y ∈ ys, e y) →
    (Meets strict (total (score e c a b) xs) ↔ Meets strict (total (score e c a b) ys))

/-- Add the same records to two populations to put one exactly on the
    line. A block of a wins and b losses has score zero. To offset any
    one record, add the rest of its block. -/
private theorem balance (ha : 0 < a) (hb : 0 < b) (w v : Record I)
    (win : e w ∧ c w) (loss : e v ∧ ¬c v) (xs : List (Record I)) :
    ∃ zs, (∃ x ∈ zs, e x) ∧ total (score e c a b) xs + total (score e c a b) zs = 0 := by
  let f := score e c a b
  have fw : f w = b := by simp [f,score,win]
  have fv : f v = -(a : Int) := by simp [f,score,loss]
  let block := fun (i j : Nat) => List.replicate i w ++ List.replicate j v
  have sum (i j) : total f (block i j) = i * (b : Int) - j * (a : Int) := by
    simp [block,total_append,total_copies,fw,fv,Int.mul_neg,Int.sub_eq_add_neg]
  have cancel (x) : ∃ ys, f x + total f ys = 0 := by
    by_cases live : e x
    · by_cases yes : c x
      · refine ⟨block (a-1) b,?_⟩
        rw [sum,Int.ofNat_sub ha,Int.sub_mul,Int.mul_comm (b : Int)]
        simp [f,score,live,yes] <;> omega
      · refine ⟨block a (b-1),?_⟩
        rw [sum,Int.ofNat_sub hb,Int.sub_mul,Int.mul_comm (b : Int)]
        simp [f,score,live,yes] <;> omega
    · exact ⟨[],by simp [f,score,live,total]⟩
  change ∃ zs, (∃ x ∈ zs, e x) ∧ total f xs + total f zs = 0
  induction xs with
  | nil =>
    refine ⟨block a b,⟨w,List.mem_append_left _ (List.mem_replicate.mpr ⟨by omega,rfl⟩),win.1⟩,?_⟩
    simp [sum,total,Int.mul_comm]
  | cons x xs ih =>
    obtain ⟨zs,⟨y,mem,obs⟩,eq⟩ := ih
    obtain ⟨ys,zero⟩ := cancel x
    refine ⟨ys ++ zs,⟨y,List.mem_append_right _ mem,obs⟩,?_⟩
    rw [total_append,total]
    omega

/-- If the decision is determined for all populations, so is the whole
    signed score. Use either population as the one placed on the line. -/
theorem decides_iff_known (ha : 0 < a) (hb : 0 < b) (w v : Record I)
    (win : e w ∧ c w) (loss : e v ∧ ¬c v) (strict : Bool) :
    Decides e c a b strict ↔ Known (score e c a b) := by
  refine ⟨fun dec xs ys same => ?_,fun known xs ys same _ _ => by rw [known xs ys same]⟩
  have shifted (zs) (live : ∃ x ∈ zs, e x) :
      Meets strict (total (score e c a b) xs + total (score e c a b) zs) ↔
      Meets strict (total (score e c a b) ys + total (score e c a b) zs) := by
    obtain ⟨x,mem,obs⟩ := live
    rw [← total_append,← total_append]
    apply dec _ _ _ ⟨x,List.mem_append_right _ mem,obs⟩ ⟨x,List.mem_append_right _ mem,obs⟩
    exact ⟨by simp [same.1],fun i b => by rw [total_append,total_append,same.2 i b]⟩
  obtain ⟨us,hu,zeroX⟩ := balance ha hb w v win loss xs
  obtain ⟨vs,hv,zeroY⟩ := balance ha hb w v win loss ys
  have first := shifted us hu
  have second := shifted vs hv
  cases strict <;> simp [Meets] at first second <;> omega

/-- Every pair of complementary assignments reports exactly one yes
    and one no for each finding. All such pairs have the same score. -/
private theorem symmetry (known : Known f) (x y : Record I) :
    f x + f (fun i => !x i) = f y + f (fun i => !y i) := by
  have same : Same [x,fun i => !x i] [y,fun i => !y i] := by
    refine ⟨rfl,fun i b => ?_⟩
    cases b <;> cases hx : x i <;> cases hy : y i <;> simp [total,lit,hx,hy]
  simpa [total] using known _ _ same

private theorem values (e c : Record I → Prop) (a b : Nat) (x : Record I) :
    score e c a b x = b ∨ score e c a b x = -(a : Int) ∨ score e c a b x = 0 := by
  unfold score
  split <;> try split
  all_goals simp

/-- The extremes b and -a must be reflections of one another. The
    reflection of an abstention must then have value b-a. -/
private theorem half (ha : 0 < a) (hb : 0 < b) (z w v : Record I)
    (outside : ¬e z) (win : e w ∧ c w) (loss : e v ∧ ¬c v)
    (known : Known (score e c a b)) : a = b := by
  have left := symmetry known z w
  have right := symmetry known z v
  have sz : score e c a b z = 0 := by simp [score,outside]
  have sw : score e c a b w = b := by simp [score,win]
  have sv : score e c a b v = -(a : Int) := by simp [score,loss]
  have cz := values e c a b (fun i => !z i)
  have cw := values e c a b (fun i => !w i)
  have cv := values e c a b (fun i => !v i)
  omega

private theorem rescale (e c : Record I → Prop) (ha : 0 < a) :
    Known (score e c a a) ↔ Known (score e c 1 1) := by
  have scale (xs) : total (score e c a a) xs = a * total (score e c 1 1) xs := by
    induction xs with
    | nil => simp [total]
    | cons x xs ih =>
      rw [total,ih,total,Int.mul_add]
      by_cases live : e x <;> by_cases yes : c x <;> simp [score,live,yes]
  unfold Known
  simp only [scale]
  constructor
  · exact fun h xs ys same => Int.eq_of_mul_eq_mul_left (by omega) (h xs ys same)
  · exact fun h xs ys same => by rw [h xs ys same]

/-- With a contingent observation and both verdicts possible inside
    it, separate marginals can decide an interior conditional threshold
    for all dependence structures exactly in the following case.
    The threshold is half. Two literals disagree precisely on the
    observation, and the first literal gives the verdict there. -/
theorem conditional_iff (ha : 0 < a) (hb : 0 < b) (z w v : Record I)
    (outside : ¬e z) (win : e w ∧ c w) (loss : e v ∧ ¬c v)
    (finite : Local (score e c 1 1)) (strict : Bool) :
    Decides e c a b strict ↔
      a = b ∧ ∃ i p j q, ∀ x, score e c 1 1 x = lit i p x - lit j q x := by
  have range (x) : -1 ≤ score e c 1 1 x ∧ score e c 1 1 x ≤ 1 := by
    have := values e c 1 1 x
    omega
  rw [decides_iff_known ha hb w v win loss strict,
    ← difference_iff finite range z w v (by simp [score,outside]) (by simp [score,win])
      (by simp [score,loss])]
  constructor
  · intro known
    have eq := half ha hb z w v outside win loss known
    subst b
    exact ⟨rfl,(rescale e c ha).mp known⟩
  · rintro ⟨rfl,known⟩
    exact (rescale e c ha).mpr known

/-- Even without finite dependence, a single non-half threshold
    defeats identification of the full nontrivial posterior. -/
theorem other_threshold (ha : 0 < a) (hb : 0 < b) (different : a ≠ b) (z w v : Record I)
    (outside : ¬e z) (win : e w ∧ c w) (loss : e v ∧ ¬c v) (strict : Bool) :
    ¬ Decides e c a b strict :=
  fun dec => different (half ha hb z w v outside win loss
    ((decides_iff_known ha hb w v win loss strict).mp dec))

def indicator (c : Record I → Prop) (x : Record I) : Int := if c x then 1 else 0

/-- With no observation, deciding even one fixed interior threshold
    uniformly is just as demanding as recovering the full probability. -/
theorem unconditional_iff (ha : 0 < a) (hb : 0 < b) (w v : Record I)
    (win : c w) (loss : ¬c v) (finite : Local (indicator c)) (strict : Bool) :
    Decides (fun _ => True) c a b strict ↔ ∃ i p, indicator c = lit i p := by
  have small (x) : 0 ≤ indicator c x ∧ indicator c x ≤ 1 := by
    unfold indicator
    split <;> omega
  rw [decides_iff_known ha hb w v ⟨trivial,win⟩ ⟨trivial,loss⟩ strict,
    ← binary_iff finite small v w (by simp [indicator,loss]) (by simp [indicator,win])]
  have sum (xs) : total (score (fun _ => True) c a b) xs =
      (a + (b : Int)) * total (indicator c) xs - (a : Int) * xs.length := by
    induction xs with
    | nil => simp [total]
    | cons x xs ih =>
      rw [total,total,ih,Int.mul_add,List.length_cons,Int.natCast_add,Int.mul_add]
      by_cases yes : c x <;> simp [indicator,score,yes] <;> omega
  constructor
  · intro known xs ys same
    have eq := known xs ys same
    rw [sum,sum,same.1] at eq
    exact Int.eq_of_mul_eq_mul_left (a := (a : Int) + b) (by omega) (by omega)
  · intro known xs ys same
    rw [sum,sum,same.1,known xs ys same]

end
end Weights.Marginals
