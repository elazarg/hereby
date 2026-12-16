import Law.Weights.Certificate

/-! A judgment about a share within some readings holds for free where
    those readings carry no weight. Two such judgments can contradict each
    other and both be allowed, by putting nothing on their condition. The
    remedy is to require weight on every condition. This file shows what
    that requirement costs. Conditions that can each carry weight can all
    carry it at once, and a question that allows equality keeps its answer. -/
namespace Law.Weights

theorem dot_none (f : Form) (n : Nat) : dot f (fun _ => 0) n = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => simp [dot,ih]

theorem dot_plus (f : Form) (v w : Weighting) (n : Nat) :
    dot f (fun r => v r + w r) n = dot f v n + dot f w n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [dot,ih,Int.natCast_add,Int.mul_add]; omega

theorem dot_times (k : Nat) (f : Form) (w : Weighting) (n : Nat) :
    dot f (fun r => k * w r) n = k * dot f w n := by
  induction n with
  | zero => simp [dot]
  | succ n ih => simp only [dot,ih,Int.natCast_mul,Int.mul_add,Int.mul_left_comm]

/-- Every statement holds under `w`. -/
def allows (n : Nat) (cs : List Form) (w : Weighting) : Prop := ∀ c ∈ cs, 0 ≤ dot c w n

/-- Every condition carries weight under `w`. -/
def live (n : Nat) (conditions : List Form) (w : Weighting) : Prop :=
  ∀ b ∈ conditions, 1 ≤ dot b w n

theorem allows_plus {n : Nat} {cs : List Form} {v w : Weighting}
    (a : allows n cs v) (b : allows n cs w) : allows n cs (fun r => v r + w r) := by
  intro c mem
  have := a c mem
  have := b c mem
  rw [dot_plus]; omega

theorem allows_times {n : Nat} {cs : List Form} {w : Weighting} (k : Nat)
    (a : allows n cs w) : allows n cs (fun r => k * w r) := by
  intro c mem
  rw [dot_times]
  exact Int.mul_nonneg (Int.natCast_nonneg k) (a c mem)

/-- Conditions that can each carry weight can all carry weight at once.
    One search for each condition therefore decides them together. -/
theorem live_together (n : Nat) (cs conditions : List Form)
    (sign : ∀ b ∈ conditions, ∀ r, r < n → 0 ≤ b r)
    (each : ∀ b ∈ conditions, ∃ w, allows n cs w ∧ 1 ≤ dot b w n) :
    ∃ w, allows n cs w ∧ live n conditions w := by
  induction conditions with
  | nil => exact ⟨fun _ => 0,fun c _ => by rw [dot_none]; omega,fun _ mem => nomatch mem⟩
  | cons b bs ih =>
    obtain ⟨v,av,lv⟩ := each b List.mem_cons_self
    obtain ⟨w,aw,lw⟩ := ih (fun b mem => sign b (List.mem_cons_of_mem _ mem))
      (fun b mem => each b (List.mem_cons_of_mem _ mem))
    refine ⟨fun r => v r + w r,allows_plus av aw,?_⟩
    intro c mem
    rw [dot_plus]
    cases List.mem_cons.mp mem with
    | inl eq =>
      subst eq
      have := dot_nonneg c w n (sign c List.mem_cons_self)
      omega
    | inr rest =>
      have := lw c rest
      have := dot_nonneg c v n (sign c mem)
      omega

/-- An inequality that allows equality and holds wherever every condition
    carries weight holds wherever the statements do. A weighting with a
    dead condition is a limit of weightings without one. -/
theorem live_enough (n : Nat) (cs conditions : List Form) (support t : Form)
    (sign : ∀ b ∈ conditions, ∀ r, r < n → 0 ≤ b r)
    (whole : ∀ r, r < n → 0 ≤ support r)
    (v : Weighting) (allowed : allows n cs v) (alive : live n conditions v)
    (h : ∀ w, allows n cs w → 1 ≤ dot support w n → live n conditions w → 0 ≤ dot t w n) :
    ∀ w, allows n cs w → 1 ≤ dot support w n → 0 ≤ dot t w n := by
  intro w ok weight
  by_cases pass : 0 ≤ dot t w n
  · exact pass
  · exfalso
    obtain ⟨k,above,one⟩ : ∃ k : Nat, dot t v n < k ∧ 1 ≤ k :=
      ⟨(dot t v n).toNat + 1,by omega,by omega⟩
    have base := dot_nonneg support v n whole
    have scaled : (k : Int) * 1 ≤ k * dot support w n :=
      Int.mul_le_mul_of_nonneg_left weight (Int.natCast_nonneg k)
    have weighty : 1 ≤ dot support (fun r => k * w r + v r) n := by
      rw [dot_plus,dot_times]; omega
    have lively : live n conditions (fun r => k * w r + v r) := by
      intro b mem
      rw [dot_plus,dot_times]
      have := alive b mem
      have := Int.mul_nonneg (Int.natCast_nonneg k) (dot_nonneg b w n (sign b mem))
      omega
    have passed := h _ (allows_plus (allows_times k ok) allowed) weighty lively
    rw [dot_plus,dot_times] at passed
    have : (k : Int) * dot t w n ≤ k * (-1) :=
      Int.mul_le_mul_of_nonneg_left (by omega) (Int.natCast_nonneg k)
    omega

/-- A settled question that allows equality stays settled when the dead
    conditions are let back in. -/
theorem Question.settled_live {q : Question} (conditions : List Form) (closed : q.strict = false)
    (sign : ∀ b ∈ conditions, ∀ r, r < q.n → 0 ≤ b r)
    (whole : ∀ r, r < q.n → 0 ≤ q.support r)
    (v : Weighting) (allowed : allows q.n q.statements v) (alive : live q.n conditions v)
    (h : ∀ w, q.admits w → live q.n conditions w → q.passes w) :
    ∀ w, q.admits w → q.passes w := by
  have open_ : ∀ w, q.passes w ↔ 0 ≤ dot q.target w q.n := by
    intro w; simp [Question.passes,closed]
  intro w ok
  exact (open_ w).mpr (live_enough q.n q.statements conditions q.support q.target sign whole v
    allowed alive (fun w a s l => (open_ w).mp (h w ⟨a,s⟩ l)) w ok.1 ok.2)

/-- A refuted question that excludes equality stays refuted likewise. -/
theorem Question.refuted_live {q : Question} (conditions : List Form) (strict : q.strict = true)
    (sign : ∀ b ∈ conditions, ∀ r, r < q.n → 0 ≤ b r)
    (whole : ∀ r, r < q.n → 0 ≤ q.support r)
    (v : Weighting) (allowed : allows q.n q.statements v) (alive : live q.n conditions v)
    (h : ∀ w, q.admits w → live q.n conditions w → ¬ q.passes w) :
    ∀ w, q.admits w → ¬ q.passes w := by
  have fails : ∀ w, ¬ q.passes w ↔ 0 ≤ dot q.opposite w q.n := by
    intro w
    have neg : dot q.opposite w q.n = - dot q.target w q.n := dot_neg q.target w q.n
    simp only [Question.passes,strict,ite_true]
    omega
  intro w ok
  exact (fails w).mpr (live_enough q.n q.statements conditions q.support q.opposite sign whole v
    allowed alive (fun w a s l => (fails w).mp (h w ⟨a,s⟩ l)) w ok.1 ok.2)

end Law.Weights
