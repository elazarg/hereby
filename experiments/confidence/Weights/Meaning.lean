import Weights.Judgments
import Weights.Merge

/-! What the linear forms say. A share judgment compares two weights.
    With no judgment, a share of 1 means the event holds in every record
    of the observation, and a share above 0 means it holds in some. A
    procedure that meets a standard at each observation meets it overall. -/
namespace Weights

theorem dot_same (f g : Form) (w : Weighting) (n : Nat) (h : ∀ r, r < n → f r = g r) :
    dot f w n = dot g w n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [dot]
    rw [ih (fun r lt => h r (Nat.lt_succ_of_lt lt)),h n (Nat.lt_succ_self n)]

theorem dot_zero (w : Weighting) (n : Nat) : dot (fun _ => 0) w n = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => simp [dot,ih]

theorem form_range (f : Nat → Int) (n r : Nat) (h : r < n) :
    form ((List.range n).map f) r = f r := by
  simp [form,List.getD_eq_getElem?_getD,h]

/-- The weight of the records in which an event holds. -/
def weight (n : Nat) (w : Weighting) (e : Nat → Bool) : Int :=
  dot (fun r => if e r then 1 else 0) w n

theorem dot_mark (n : Nat) (e : Nat → Bool) (w : Weighting) :
    dot (form (mark n e)) w n = weight n w e :=
  dot_same _ _ w n fun r lt => form_range _ n r lt

/-- The form of a share is `den` times the weight of the event inside the
    observation, less `num` times the weight of the observation. -/
theorem dot_excess (n : Nat) (event within : Nat → Bool) (num den : Nat) (w : Weighting) :
    dot (form (excess n event within num den)) w n =
      den * weight n w (fun r => within r && event r) - num * weight n w within := by
  unfold weight
  rw [← dot_scale,← dot_scale,← dot_sub]
  apply dot_same
  intro r lt
  rw [excess,form_range _ n r lt]
  by_cases a : within r = true <;> by_cases b : event r = true <;> simp [a,b]

/-- “At least `num` in `den`” holds exactly when `den` times the weight
    with the event reaches `num` times the weight of the observation. -/
theorem share_iff (n : Nat) (event within : Nat → Bool) (num den : Nat) (w : Weighting) :
    0 ≤ dot (form (excess n event within num den)) w n ↔
      num * weight n w within ≤ den * weight n w (fun r => within r && event r) := by
  rw [dot_excess]
  omega

/-- Is the share of `event` within `within` at least 1, with no judgment? -/
def certain (n : Nat) (event within : Nat → Bool) : Question :=
  ⟨n,[],form (mark n within),form (excess n event within 1 1),false⟩

/-- Is it above 0? -/
def possible (n : Nat) (event within : Nat → Bool) : Question :=
  ⟨n,[],form (mark n within),form (excess n event within 0 1),true⟩

theorem certain_asked (t : Table) (event within : Event t) :
    ∃ p, (Threshold.mk .ge 1 1).problem t [] event within = .ok p ∧
      p.question = certain t.n (column event) (column within) := ⟨_,rfl,rfl⟩

theorem possible_asked (t : Table) (event within : Event t) :
    ∃ p, (Threshold.mk .gt 0 1).problem t [] event within = .ok p ∧
      p.question = possible t.n (column event) (column within) := ⟨_,rfl,rfl⟩

private def point (r : Nat) : Weighting := fun i => if r = i then 1 else 0

private theorem point_mark (n r : Nat) (e : Nat → Bool) (lt : r < n) :
    dot (form (mark n e)) (point r) n = if e r then 1 else 0 := by
  unfold point
  rw [dot_point _ r 1 n lt,mark,form_range _ n r lt]
  simp

private theorem point_excess (n r : Nat) (event within : Nat → Bool) (num den : Nat) (lt : r < n) :
    dot (form (excess n event within num den)) (point r) n =
      if within r then (if event r then (den : Int) else 0) - num else 0 := by
  unfold point
  rw [dot_point _ r 1 n lt,excess,form_range _ n r lt]
  simp

/-- With no judgment, a share of 1 under every weighting says that the
    event holds in every record of the observation. This is the kernel's
    question across every matching record. -/
theorem certain_iff (n : Nat) (event within : Nat → Bool) :
    (∀ w, (certain n event within).admits w → (certain n event within).passes w) ↔
      ∀ r, r < n → within r = true → event r = true := by
  constructor
  · intro all r lt inside
    have support := point_mark n r within lt
    have value := point_excess n r event within 1 1 lt
    have pass := all (point r) ⟨(fun _ mem => nomatch mem),by
      show 1 ≤ dot (form (mark n within)) (point r) n
      rw [support]; simp [inside]⟩
    have pass : 0 ≤ dot (form (excess n event within 1 1)) (point r) n := by
      simpa [Question.passes,certain] using pass
    rw [value] at pass
    cases h : event r
    · simp [inside,h] at pass
    · rfl
  · intro h w _
    show (if false = true then _ else 0 ≤ dot (form (excess n event within 1 1)) w n)
    have zero : dot (form (excess n event within 1 1)) w n = 0 := by
      rw [dot_same _ (fun _ => 0) w n,dot_zero]
      intro r lt
      rw [excess,form_range _ n r lt]
      cases inside : within r
      · simp
      · simp [h r lt inside]
    simp [zero]

/-- With no judgment, a share above 0 under some weighting says that the
    event holds in some record of the observation. -/
theorem possible_iff (n : Nat) (event within : Nat → Bool) :
    (∃ w, (possible n event within).admits w ∧ (possible n event within).passes w) ↔
      ∃ r, r < n ∧ within r = true ∧ event r = true := by
  constructor
  · rintro ⟨w,_,pass⟩
    have pass : 0 < dot (form (excess n event within 0 1)) w n := by
      simpa [Question.passes,possible] using pass
    apply Classical.byContradiction
    intro none
    have zero : dot (form (excess n event within 0 1)) w n = 0 := by
      rw [dot_same _ (fun _ => 0) w n,dot_zero]
      intro r lt
      rw [excess,form_range _ n r lt]
      cases inside : within r
      · simp
      · cases holds : event r
        · simp
        · exact absurd ⟨r,lt,inside,holds⟩ none
    omega
  · rintro ⟨r,lt,inside,holds⟩
    refine ⟨point r,⟨(fun _ mem => nomatch mem),?_⟩,?_⟩
    · show 1 ≤ dot (form (mark n within)) (point r) n
      rw [point_mark n r within lt]; simp [inside]
    · show (if true = true then 0 < dot (form (excess n event within 0 1)) (point r) n else _)
      rw [point_excess n r event within 0 1 lt]
      simp [inside,holds]

/-- The sum of `f` over the numbers below `k`. -/
def total (f : Nat → Int) : Nat → Int
  | 0 => 0
  | k + 1 => total f k + f k

theorem total_nonneg (f : Nat → Int) (k : Nat) (h : ∀ i, i < k → 0 ≤ f i) : 0 ≤ total f k := by
  induction k with
  | zero => exact Int.le_refl 0
  | succ k ih =>
    have a := ih fun i lt => h i (by omega)
    have b := h k (by omega)
    simp only [total]
    omega

theorem total_positive (f : Nat → Int) (k : Nat) (h : 0 < total f k) : ∃ i, i < k ∧ 0 < f i := by
  induction k with
  | zero => simp [total] at h
  | succ k ih =>
    simp only [total] at h
    by_cases here : 0 < f k
    · exact ⟨k,by omega,here⟩
    · have ⟨i,lt,pos⟩ := ih (by omega)
      exact ⟨i,by omega,pos⟩

/-- Each record in the observation reaches one of `k` leaves, and `right i`
    marks the records in which the act chosen at leaf `i` is right. The
    form of the whole procedure is the sum of the forms at its leaves. -/
theorem dot_leaves (n k : Nat) (within : Nat → Bool) (leaf : Nat → Nat) (right : Nat → Nat → Bool)
    (num den : Nat) (w : Weighting) (inside : ∀ r, r < n → within r = true → leaf r < k) :
    dot (form (excess n (fun r => right (leaf r) r) within num den)) w n =
      total (fun i =>
        dot (form (excess n (right i) (fun r => within r && leaf r == i) num den)) w n) k := by
  let upto (j : Nat) : Form := fun r =>
    if within r && decide (leaf r < j) then (if right (leaf r) r then (den : Int) else 0) - num else 0
  let at_ (j : Nat) : Form := fun r =>
    if within r && leaf r == j then (if right j r then (den : Int) else 0) - num else 0
  have step : ∀ j, dot (upto j) w n = total (fun i => dot (at_ i) w n) j := by
    intro j
    induction j with
    | zero =>
      rw [dot_same (upto 0) (fun _ => 0) w n (by intro r _; simp [upto]),dot_zero]
      rfl
    | succ j ih =>
      simp only [total]
      rw [← ih,← dot_add]
      apply dot_same
      intro r _
      simp only [upto,at_]
      by_cases a : within r = true
      · by_cases b : leaf r < j
        · have c : leaf r ≠ j := by omega
          have d : leaf r < j + 1 := by omega
          simp [a,b,c,d]
        · by_cases c : leaf r = j
          · subst c
            simp [a]
          · have d : ¬ leaf r < j + 1 := by omega
            simp [a,b,c,d]
      · simp [a]
  have whole : dot (form (excess n (fun r => right (leaf r) r) within num den)) w n = dot (upto k) w n :=
    dot_same _ _ w n fun r lt => by
      rw [excess,form_range _ n r lt]
      simp only [upto]
      by_cases a : within r = true
      · simp [a,inside r lt a]
      · simp [a]
  have each : ∀ i, dot (form (excess n (right i) (fun r => within r && leaf r == i) num den)) w n =
      dot (at_ i) w n := fun i =>
    dot_same _ _ w n fun r lt => by rw [excess,form_range _ n r lt]
  rw [whole,step k]
  congr 1
  funext i
  exact (each i).symm

/-- If the act at every leaf has at least `num` in `den` of the weight
    reaching that leaf, the procedure is right in at least `num` in `den`
    of the whole observation. The converse fails. -/
theorem policy_total (n k : Nat) (within : Nat → Bool) (leaf : Nat → Nat) (right : Nat → Nat → Bool)
    (num den : Nat) (w : Weighting)
    (inside : ∀ r, r < n → within r = true → leaf r < k)
    (each : ∀ i, i < k →
      0 ≤ dot (form (excess n (right i) (fun r => within r && leaf r == i) num den)) w n) :
    0 ≤ dot (form (excess n (fun r => right (leaf r) r) within num den)) w n := by
  rw [dot_leaves n k within leaf right num den w inside]
  exact total_nonneg _ k each

/-- Under one weighting, a procedure that is right in more than `num` in
    `den` of the whole observation is so at one of its leaves. A set of
    weightings may put that leaf in a different place for each of them. -/
theorem policy_some (n k : Nat) (within : Nat → Bool) (leaf : Nat → Nat) (right : Nat → Nat → Bool)
    (num den : Nat) (w : Weighting)
    (inside : ∀ r, r < n → within r = true → leaf r < k)
    (whole : 0 < dot (form (excess n (fun r => right (leaf r) r) within num den)) w n) :
    ∃ i, i < k ∧
      0 < dot (form (excess n (right i) (fun r => within r && leaf r == i) num den)) w n := by
  rw [dot_leaves n k within leaf right num den w inside] at whole
  exact total_positive _ k whole

theorem total_mono (f g : Nat → Int) (k : Nat) (h : ∀ i, i < k → f i ≤ g i) :
    total f k ≤ total g k := by
  induction k with
  | zero => exact Int.le_refl 0
  | succ k ih =>
    have a := ih fun i lt => h i (by omega)
    have b := h k (by omega)
    simp only [total]
    omega

/-- Under one weighting, an act chosen after the reply is right at least
    as often as an act fixed in advance, when it is at least as good after
    each reply. With right and wrong as the only stakes this is the old
    result that free evidence cannot hurt. -/
theorem reply_helps (n k : Nat) (within : Nat → Bool) (leaf : Nat → Nat) (right : Nat → Nat → Bool)
    (fixed : Nat → Bool) (w : Weighting)
    (inside : ∀ r, r < n → within r = true → leaf r < k)
    (each : ∀ i, i < k →
      weight n w (fun r => (within r && leaf r == i) && fixed r) ≤
        weight n w (fun r => (within r && leaf r == i) && right i r)) :
    weight n w (fun r => within r && fixed r) ≤
      weight n w (fun r => within r && right (leaf r) r) := by
  have count : ∀ (e c : Nat → Bool),
      dot (form (excess n e c 0 1)) w n = weight n w (fun r => c r && e r) := by
    intro e c
    rw [dot_excess]
    simp
  have before : weight n w (fun r => within r && fixed r) =
      total (fun i => weight n w (fun r => (within r && leaf r == i) && fixed r)) k := by
    rw [← count fixed within,dot_leaves n k within leaf (fun _ => fixed) 0 1 w inside]
    congr 1
    funext i
    exact count fixed _
  have chosen : dot (form (excess n (fun r => right (leaf r) r) within 0 1)) w n =
      weight n w (fun r => within r && right (leaf r) r) := count _ _
  have after : weight n w (fun r => within r && right (leaf r) r) =
      total (fun i => weight n w (fun r => (within r && leaf r == i) && right i r)) k := by
    rw [← chosen,dot_leaves n k within leaf right 0 1 w inside]
    congr 1
    funext i
    exact count (right i) _
  rw [before,after]
  exact total_mono _ _ k each

/-- The linear statements of a share judgment say what its words say. -/
theorem Judgment.share_says (label source : String) (t : Table) (event within : Event t)
    (op : Law.Comparison) (num den : Nat) (j : Judgment t)
    (made : Judgment.share label source t event within op num den = .ok j) (w : Weighting) :
    (∀ f, f ∈ j.forms → 0 ≤ dot (form f) w t.n) ↔
      match op with
      | .ge => num * weight t.n w (column within) ≤ den * weight t.n w (fun r => column within r && column event r)
      | .le => den * weight t.n w (fun r => column within r && column event r) ≤ num * weight t.n w (column within)
      | _ => den * weight t.n w (fun r => column within r && column event r) = num * weight t.n w (column within) := by
  have low := dot_excess t.n (column event) (column within) num den w
  have high : dot (form ((excess t.n (column event) (column within) num den).map (0 - ·))) w t.n =
      - dot (form (excess t.n (column event) (column within) num den)) w t.n := by
    rw [← dot_neg]
    apply dot_same
    intro r _
    simp [form,List.getD_eq_getElem?_getD]
    cases (excess t.n (column event) (column within) num den)[r]? <;> simp
  unfold Judgment.share at made
  simp only [bind,Except.bind,pure,Except.pure,throw,throwThe,MonadExceptOf.throw] at made
  split at made
  · contradiction
  · cases op <;> simp only [] at made <;> first
      | contradiction
      | (injection made with made
         subst made
         simp only [List.mem_cons,List.not_mem_nil,or_false,forall_eq_or_imp,forall_eq]
         omega)

end Weights
