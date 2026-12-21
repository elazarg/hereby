
/-! What holds under every weighting that a list of statements allows.
    A statement is a linear form over the records that may not be negative.
    Shares, conditional shares and comparisons between accounts all have
    this shape, because weights are never normalized. Whoever proposes a
    certificate or a weighting is not trusted. This file checks them. -/
namespace Weights

abbrev Form := Nat → Int
abbrev Weighting := Nat → Nat

def form (xs : List Int) : Form := fun r => xs.getD r 0
def weighting (ws : List Nat) : Weighting := fun r => ws.getD r 0

def dot (f : Form) (w : Weighting) : Nat → Int
  | 0 => 0
  | n + 1 => dot f w n + f n * w n

theorem dot_add (f g : Form) (w : Weighting) (n : Nat) :
    dot (fun r => f r + g r) w n = dot f w n + dot g w n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [dot,ih,Int.add_mul]; omega

theorem dot_sub (f g : Form) (w : Weighting) (n : Nat) :
    dot (fun r => f r - g r) w n = dot f w n - dot g w n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [dot,ih,Int.sub_mul]; omega

theorem dot_scale (c : Int) (f : Form) (w : Weighting) (n : Nat) :
    dot (fun r => c * f r) w n = c * dot f w n := by
  induction n with
  | zero => simp [dot]
  | succ n ih => simp only [dot,ih,Int.mul_add,Int.mul_assoc]

theorem dot_nonneg (f : Form) (w : Weighting) (n : Nat) (h : ∀ r, r < n → 0 ≤ f r) :
    0 ≤ dot f w n := by
  induction n with
  | zero => simp [dot]
  | succ n ih =>
    have rest := ih fun r lt => h r (Nat.lt_succ_of_lt lt)
    have last := Int.mul_nonneg (h n (Nat.lt_succ_self n)) (Int.natCast_nonneg (w n))
    simp only [dot]; omega

/-- A sum of statements, each taken a whole number of times. -/
def combine : List Nat → List Form → Form
  | m :: ms, c :: cs => fun r => m * c r + combine ms cs r
  | _, _ => fun _ => 0

theorem combine_nonneg (ms : List Nat) (cs : List Form) (w : Weighting) (n : Nat)
    (ok : ∀ c ∈ cs, 0 ≤ dot c w n) : 0 ≤ dot (combine ms cs) w n := by
  induction ms generalizing cs with
  | nil => simp [combine,dot_nonneg]
  | cons m ms ih =>
    cases cs with
    | nil => simp [combine,dot_nonneg]
    | cons c cs =>
      have rest := ih cs fun c mem => ok c (List.mem_cons_of_mem _ mem)
      have here := Int.mul_nonneg (Int.natCast_nonneg m) (ok c List.mem_cons_self)
      have eq : dot (combine (m :: ms) (c :: cs)) w n =
          m * dot c w n + dot (combine ms cs) w n := by
        simp only [combine]
        rw [dot_add,dot_scale]
      omega

/-- `scale` times the target is at least `margin` times the support plus
    the listed multiples of the statements, record by record. -/
structure Certificate where
  scale : Nat
  margin : Nat
  multiples : List Nat
  deriving Repr, DecidableEq

def Certificate.residual (z : Certificate) (cs : List Form) (e t : Form) : Form :=
  fun r => z.scale * t r - z.margin * e r - combine z.multiples cs r

def Certificate.valid (z : Certificate) (n : Nat) (cs : List Form) (e t : Form) : Bool :=
  decide (1 ≤ z.scale) && (List.range n).all fun r => decide (0 ≤ z.residual cs e t r)

/-- The arithmetic of a valid certificate holds for every weighting, with
    no reference to how the certificate was found. -/
theorem Certificate.sound {z : Certificate} {n : Nat} {cs : List Form} {e t : Form}
    (valid : z.valid n cs e t = true) (w : Weighting) (ok : ∀ c ∈ cs, 0 ≤ dot c w n) :
    1 ≤ z.scale ∧ (z.margin : Int) * dot e w n ≤ z.scale * dot t w n := by
  simp only [Certificate.valid,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true,
    List.mem_range] at valid
  have left := dot_nonneg (z.residual cs e t) w n valid.2
  have sum := combine_nonneg z.multiples cs w n ok
  have eq : dot (z.residual cs e t) w n =
      z.scale * dot t w n - z.margin * dot e w n - dot (combine z.multiples cs) w n := by
    show dot (fun r => z.scale * t r - z.margin * e r - combine z.multiples cs r) w n = _
    rw [dot_sub,dot_sub,dot_scale,dot_scale]
  exact ⟨valid.1,by omega⟩

theorem nonneg_of_scale (k : Nat) (x : Int) (one : 1 ≤ k) (h : 0 ≤ (k : Int) * x) : 0 ≤ x := by
  by_cases neg : x < 0
  · have := Int.mul_le_mul_of_nonneg_left (show x ≤ -1 by omega) (Int.natCast_nonneg k)
    omega
  · omega

theorem pos_of_scale (k : Nat) (x : Int) (h : 1 ≤ (k : Int) * x) : 0 < x := by
  by_cases pos : 0 < x
  · exact pos
  · have := Int.mul_le_mul_of_nonneg_left (show x ≤ 0 by omega) (Int.natCast_nonneg k)
    omega

/-- Records, statements, the records that count as the whole, and the
    form whose sign is asked. A strict question excludes zero. -/
structure Question where
  n : Nat
  statements : List Form
  support : Form
  target : Form
  strict : Bool

/-- A weighting the statements allow, with some weight on the support. -/
def Question.admits (q : Question) (w : Weighting) : Prop :=
  (∀ c ∈ q.statements, 0 ≤ dot c w q.n) ∧ 1 ≤ dot q.support w q.n

def Question.passes (q : Question) (w : Weighting) : Prop :=
  if q.strict then 0 < dot q.target w q.n else 0 ≤ dot q.target w q.n

instance (q : Question) (w : Weighting) : Decidable (q.admits w) := by
  unfold Question.admits; exact inferInstance

instance (q : Question) (w : Weighting) : Decidable (q.passes w) := by
  unfold Question.passes; exact inferInstance

theorem dot_neg (f : Form) (w : Weighting) (n : Nat) :
    dot (fun r => 0 - f r) w n = - dot f w n := by
  have h := dot_sub (fun _ => 0) f w n
  have zero : dot (fun _ => (0 : Int)) w n = 0 := by
    have := dot_scale 0 f w n
    simpa using this
  omega

def Question.opposite (q : Question) : Form := fun r => 0 - q.target r

/-- An answer together with the reason it holds. `open` shows one allowed
    weighting on each side. A decisive answer needs an admitted weighting
    as well as a universal proof, since both signs hold vacuously on an
    empty feasible set. -/
inductive Finding (q : Question) where
  | always (z : Certificate) (witness : List Nat) (admitted : q.admits (weighting witness))
      (proof : ∀ w, q.admits w → q.passes w)
  | never (z : Certificate) (witness : List Nat) (admitted : q.admits (weighting witness))
      (proof : ∀ w, q.admits w → ¬ q.passes w)
  | «open» (yes no : List Nat)
      (met : q.admits (weighting yes) ∧ q.passes (weighting yes))
      (missed : q.admits (weighting no) ∧ ¬ q.passes (weighting no))
  | incoherent (z : Certificate) (proof : ∀ w, ¬ q.admits w)

/-- Adding forms to a fixed question can only remove weightings. -/
def Question.adding (q : Question) (more : List Form) : Question :=
  { q with statements := q.statements ++ more }

theorem Question.admits_adding {q : Question} {more : List Form} {w : Weighting}
    (h : (q.adding more).admits w) : q.admits w :=
  ⟨fun c mem => h.1 c (List.mem_append_left more mem),h.2⟩

/-- This holds with the same observation and all earlier forms retained.
    Replacing a layer for a supposition is a different operation. -/
theorem Question.settled_stays {q : Question} (more : List Form)
    (h : ∀ w, q.admits w → q.passes w) : ∀ w, (q.adding more).admits w → (q.adding more).passes w :=
  fun w ok => h w (admits_adding ok)

theorem Question.refuted_stays {q : Question} (more : List Form)
    (h : ∀ w, q.admits w → ¬ q.passes w) :
    ∀ w, (q.adding more).admits w → ¬ (q.adding more).passes w :=
  fun w ok => h w (admits_adding ok)

def Question.always? (q : Question) (z : Certificate) (witness : List Nat) : Option (Finding q) := do
  if h : z.valid q.n q.statements q.support q.target = true ∧ (q.strict = true → 1 ≤ z.margin) then
    if hw : q.admits (weighting witness) then
      return .always z witness hw fun w ok => by
        have s := Certificate.sound h.1 w ok.1
        have support := ok.2
        have floor := Int.mul_nonneg (Int.natCast_nonneg z.margin) (show 0 ≤ dot q.support w q.n by omega)
        unfold Question.passes
        split
        next strict =>
          have one : (1 : Int) ≤ z.margin := by have := h.2 strict; omega
          have := Int.mul_le_mul one support (by omega) (by omega)
          exact pos_of_scale z.scale _ (by omega)
        next => exact nonneg_of_scale z.scale _ s.1 (by omega)
  none

def Question.never? (q : Question) (z : Certificate) (witness : List Nat) : Option (Finding q) := do
  if h : z.valid q.n q.statements q.support q.opposite = true ∧ (q.strict = false → 1 ≤ z.margin) then
    if hw : q.admits (weighting witness) then
      return .never z witness hw fun w ok => by
        have s := Certificate.sound h.1 w ok.1
        have support := ok.2
        have flip : dot q.opposite w q.n = - dot q.target w q.n := dot_neg q.target w q.n
        have floor := Int.mul_nonneg (Int.natCast_nonneg z.margin) (show 0 ≤ dot q.support w q.n by omega)
        unfold Question.passes
        cases strict : q.strict
        · have one : (1 : Int) ≤ z.margin := by have := h.2 strict; omega
          have := Int.mul_le_mul one support (by omega) (by omega)
          have := pos_of_scale z.scale _ (show 1 ≤ (z.scale : Int) * dot q.opposite w q.n by omega)
          simp; omega
        · have := nonneg_of_scale z.scale _ s.1 (show 0 ≤ (z.scale : Int) * dot q.opposite w q.n by omega)
          simp; omega
  none

def Question.incoherent? (q : Question) (z : Certificate) : Option (Finding q) :=
  if h : z.valid q.n q.statements q.support (fun r => 0 - q.support r) = true then
    some (.incoherent z fun w ok => by
      have s := Certificate.sound h w ok.1
      have flip := dot_neg q.support w q.n
      have support := ok.2
      have floor := Int.mul_nonneg (Int.natCast_nonneg z.margin) (show 0 ≤ dot q.support w q.n by omega)
      have := nonneg_of_scale z.scale (dot (fun r => 0 - q.support r) w q.n) s.1 (by omega)
      omega)
  else none

def Question.open? (q : Question) (yes no : List Nat) : Option (Finding q) :=
  if met : q.admits (weighting yes) ∧ q.passes (weighting yes) then
    if missed : q.admits (weighting no) ∧ ¬ q.passes (weighting no) then
      some (.open yes no met missed)
    else none
  else none

end Weights
