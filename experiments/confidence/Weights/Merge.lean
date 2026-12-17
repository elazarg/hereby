import Weights.Conditions

/-! Records that answer every listed event alike are merged before the
    search. A form over the merged records asks the same thing of each
    record placed there, so its value under any weighting of the records
    is its value under the summed weights. The merged question therefore
    has the answer of the question asked record by record, in both
    directions. The number of unknowns is the number of distinct patterns
    of answers, whatever the number of records. -/
namespace Weights

theorem dot_congr (f : Form) (v w : Weighting) (n : Nat) (h : ∀ i, i < n → v i = w i) :
    dot f v n = dot f w n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [dot]
    rw [ih (fun i lt => h i (Nat.lt_succ_of_lt lt)),h n (Nat.lt_succ_self n)]

/-- All the weight on one record. -/
theorem dot_point (f : Form) (j c n : Nat) (h : j < n) :
    dot f (fun i => if j = i then c else 0) n = f j * c := by
  induction n with
  | zero => omega
  | succ n ih =>
    simp only [dot]
    by_cases last : j = n
    · subst last
      have zero : dot f (fun i => if j = i then c else 0) j = 0 := by
        rw [dot_congr f _ (fun _ => 0) j (fun i lt => by
          have : j ≠ i := by omega
          simp [this]),dot_none]
      simp [zero]
    · rw [ih (by omega)]
      simp [last]

/-- The weight of the first `N` records that are placed at each pattern. -/
def push (place : Nat → Nat) (μ : Weighting) : Nat → Weighting
  | 0 => fun _ => 0
  | N + 1 => fun i => push place μ N i + (if place N = i then μ N else 0)

/-- A form that reads only a record's pattern has the same value on the
    records as on the patterns with their summed weights. -/
theorem dot_push (f : Form) (place : Nat → Nat) (μ : Weighting) (N n : Nat)
    (h : ∀ k, k < N → place k < n) :
    dot (fun k => f (place k)) μ N = dot f (push place μ N) n := by
  induction N with
  | zero =>
    show (0 : Int) = dot f (fun _ => 0) n
    rw [dot_none]
  | succ N ih =>
    have rest := ih fun k lt => h k (Nat.lt_succ_of_lt lt)
    have point := dot_point f (place N) (μ N) n (h N (Nat.lt_succ_self N))
    show dot (fun k => f (place k)) μ N + f (place N) * μ N =
      dot f (fun i => push place μ N i + (if place N = i then μ N else 0)) n
    rw [dot_plus,rest,point]

/-- The same question asked of each record in place of each pattern. -/
def Question.spread (q : Question) (place : Nat → Nat) (N : Nat) : Question :=
  ⟨N,q.statements.map fun f k => f (place k),fun k => q.support (place k),
    fun k => q.target (place k),q.strict⟩

theorem Question.admits_spread (q : Question) (place : Nat → Nat) (N : Nat)
    (h : ∀ k, k < N → place k < q.n) (μ : Weighting) :
    (q.spread place N).admits μ ↔ q.admits (push place μ N) := by
  simp only [Question.admits,Question.spread,List.forall_mem_map,dot_push _ place μ N q.n h]

theorem Question.passes_spread (q : Question) (place : Nat → Nat) (N : Nat)
    (h : ∀ k, k < N → place k < q.n) (μ : Weighting) :
    (q.spread place N).passes μ ↔ q.passes (push place μ N) := by
  simp only [Question.passes,Question.spread,dot_push _ place μ N q.n h]

theorem Question.admits_congr (q : Question) (v w : Weighting) (h : ∀ i, i < q.n → v i = w i) :
    q.admits v ↔ q.admits w := by
  simp only [Question.admits,dot_congr _ v w q.n h]

theorem Question.passes_congr (q : Question) (v w : Weighting) (h : ∀ i, i < q.n → v i = w i) :
    q.passes v ↔ q.passes w := by
  simp only [Question.passes,dot_congr _ v w q.n h]

/-- Give each pattern's weight to the one record `pick` names for it. -/
def lift (place pick : Nat → Nat) (w : Weighting) : Weighting :=
  fun k => if pick (place k) = k then w (place k) else 0

theorem push_lift (place pick : Nat → Nat) (w : Weighting) (N i : Nat)
    (back : place (pick i) = i) :
    push place (lift place pick w) N i = if pick i < N then w i else 0 := by
  induction N with
  | zero => simp [push]
  | succ N ih =>
    simp only [push,ih,lift]
    by_cases here : pick i = N
    · have spot : place N = i := by rw [← here,back]
      simp [spot,here]
    · have none : (if place N = i then (if pick (place N) = N then w (place N) else 0) else 0) = 0 := by
        by_cases spot : place N = i
        · have : pick (place N) ≠ N := by rw [spot]; exact here
          simp [this]
        · simp [spot]
      rw [none]
      have same : (pick i < N + 1) ↔ (pick i < N) := by omega
      simp [same]

/-- Every pattern has a record, so every weighting of the patterns is
    the summed weight of some weighting of the records. -/
theorem push_section (place pick : Nat → Nat) (w : Weighting) (N n : Nat)
    (back : ∀ i, i < n → pick i < N ∧ place (pick i) = i) :
    ∀ i, i < n → push place (lift place pick w) N i = w i := by
  intro i lt
  rw [push_lift place pick w N i (back i lt).2]
  simp [(back i lt).1]

/-- Merging neither settles nor unsettles anything. A question is always
    met on the patterns exactly when it is always met on the records, and
    never met on the one exactly when never met on the other. -/
theorem Question.merged (q : Question) (place pick : Nat → Nat) (N : Nat)
    (h : ∀ k, k < N → place k < q.n)
    (back : ∀ i, i < q.n → pick i < N ∧ place (pick i) = i) :
    ((∀ w, q.admits w → q.passes w) ↔
      ∀ μ, (q.spread place N).admits μ → (q.spread place N).passes μ) ∧
    ((∀ w, q.admits w → ¬ q.passes w) ↔
      ∀ μ, (q.spread place N).admits μ → ¬ (q.spread place N).passes μ) := by
  have down (w : Weighting) := push_section place pick w N q.n back
  refine ⟨⟨fun all μ ok => ?_,fun all w ok => ?_⟩,⟨fun all μ ok => ?_,fun all w ok => ?_⟩⟩
  · exact (q.passes_spread place N h μ).mpr (all _ ((q.admits_spread place N h μ).mp ok))
  · have ok' := (q.admits_spread place N h _).mpr ((q.admits_congr _ w (down w)).mpr ok)
    exact (q.passes_congr _ w (down w)).mp ((q.passes_spread place N h _).mp (all _ ok'))
  · exact fun pass => all _ ((q.admits_spread place N h μ).mp ok)
      ((q.passes_spread place N h μ).mp pass)
  · intro pass
    have ok' := (q.admits_spread place N h _).mpr ((q.admits_congr _ w (down w)).mpr ok)
    exact all _ ok' ((q.passes_spread place N h _).mpr ((q.passes_congr _ w (down w)).mpr pass))

/-- A weighting of the patterns shown for an open answer or an attained
    bound is the summed weight of a weighting of the records that is
    allowed, and passes, exactly as it does. -/
theorem Question.realized (q : Question) (place pick : Nat → Nat) (N : Nat)
    (h : ∀ k, k < N → place k < q.n)
    (back : ∀ i, i < q.n → pick i < N ∧ place (pick i) = i) (w : Weighting) :
    ((q.spread place N).admits (lift place pick w) ↔ q.admits w) ∧
    ((q.spread place N).passes (lift place pick w) ↔ q.passes w) :=
  ⟨(q.admits_spread place N h _).trans (q.admits_congr _ w (push_section place pick w N q.n back)),
   (q.passes_spread place N h _).trans (q.passes_congr _ w (push_section place pick w N q.n back))⟩

end Weights
