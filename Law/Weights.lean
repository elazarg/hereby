import Law.Book.Decisions

/-! Readings with weights. A weight is a repeat count, so a weighted family
    has the ordinary tally of its expansion. Weights are relative. Learning
    something removes readings. Nothing is normalized or divided. -/
namespace Law.Weights
open Law.Rel Law.Book

abbrev Family (α : Type) := List (Nat × α)

variable {α β γ : Type}

def total (rows : Family α) : Nat := (rows.map Prod.fst).sum

def mass (rows : Family α) (p : α → Bool) : Nat := total (rows.filter fun r => p r.2)

/-- Keep the readings in which the observation holds. -/
def given (rows : Family α) (e : α → Bool) : Family α := rows.filter fun r => e r.2

theorem total_append (xs ys : Family α) : total (xs ++ ys) = total xs + total ys := by
  simp [total]

theorem mass_append (xs ys : Family α) (p : α → Bool) :
    mass (xs ++ ys) p = mass xs p + mass ys p := by
  simp [mass,total_append]

theorem mass_cons (w : Nat) (x : α) (rows : Family α) (p : α → Bool) :
    mass ((w,x) :: rows) p = (if p x then w else 0) + mass rows p := by
  cases h : p x <;> simp [mass,total,h]

theorem mass_le (rows : Family α) (p : α → Bool) : mass rows p ≤ total rows := by
  induction rows with
  | nil => simp [mass,total]
  | cons r rows ih =>
    obtain ⟨w,x⟩ := r
    rw [mass_cons]
    have : total ((w,x) :: rows) = w + total rows := by simp [total]
    split <;> omega

/-- The share of a hypothesis after an observation is the weight of the
    readings with both over the weight of the readings with the observation. -/
theorem mass_given (rows : Family α) (e p : α → Bool) :
    mass (given rows e) p = mass rows fun x => e x && p x := by
  simp [mass,given,List.filter_filter,Bool.and_comm]

/-- Observations can arrive in either order. -/
theorem given_comm (rows : Family α) (e f : α → Bool) :
    given (given rows e) f = given (given rows f) e := by
  simp [given,List.filter_filter,Bool.and_comm]

/-- Two identical readings count as one reading with their combined weight.
    The unit of counting is whatever the weights say. -/
theorem split (a b : Nat) (x : α) (rows : Family α) (p : α → Bool) :
    mass ((a + b,x) :: rows) p = mass ((a,x) :: (b,x) :: rows) p := by
  simp only [mass_cons]
  split <;> omega

def expand (rows : Family α) : List α := rows.flatMap fun r => List.replicate r.1 r.2

/-- Supporting weight below, weight not settled against above. -/
def tally (votes : Family Verdict) : Tally :=
  ⟨total votes,mass votes (· == .yes),total votes - mass votes (· == .no)⟩

theorem expand_length (rows : Family α) : (expand rows).length = total rows := by
  induction rows with
  | nil => rfl
  | cons r rows ih =>
    have : expand (r :: rows) = List.replicate r.1 r.2 ++ expand rows := by simp [expand]
    simp [this,ih,total]

theorem expand_count [BEq α] [LawfulBEq α] (rows : Family α) (v : α) :
    (expand rows).count v = mass rows (· == v) := by
  induction rows with
  | nil => rfl
  | cons r rows ih =>
    obtain ⟨w,x⟩ := r
    have : expand ((w,x) :: rows) = List.replicate w x ++ expand rows := by simp [expand]
    rw [this,List.count_append,ih,mass_cons,List.count_replicate]

/-- The existing count over readings is the case of unit weights. -/
theorem tally_expand (votes : Family Verdict) : tally votes = Tally.ofVotes (expand votes) := by
  simp [tally,Tally.ofVotes,expand_length,expand_count]

/-- A share of the total weight, compared without division. -/
structure Threshold where
  op : Bound
  num : Nat
  den : Nat
  deriving DecidableEq, Repr

def Threshold.decide (h : Threshold) (t : Tally) : Verdict :=
  (Tally.mk t.total (h.den * t.lower) (h.den * t.upper)).decide (.count h.op (h.num * t.total))

/-- However the unsettled weight is later resolved, a decisive answer stands. -/
theorem Threshold.sound (h : Threshold) (t : Tally) (k : Nat)
    (low : t.lower ≤ k) (high : k ≤ t.upper) :
    (h.decide t = .yes → h.op.test (h.den * k) (h.num * t.total) = true) ∧
    (h.decide t = .no → h.op.test (h.den * k) (h.num * t.total) = false) := by
  have s := Tally.sound ⟨t.total,h.den * t.lower,h.den * t.upper⟩
    (.count h.op (h.num * t.total)) (h.den * k)
    (Nat.mul_le_mul_left _ low) (Nat.mul_le_mul_left _ high)
  simpa [Threshold.decide,Quantifier.bound] using s

/-- More than half of the weight is the listed majority. -/
theorem Threshold.majority (t : Tally) :
    (Threshold.mk .above 1 2).decide t = t.decide .majority := by
  have lower : (2 * t.lower > 1 * t.total) ↔ (t.lower > t.total / 2) := by omega
  have upper : (2 * t.upper > 1 * t.total) ↔ (t.upper > t.total / 2) := by omega
  have other : (Bound.above == Bound.equal) = false := by decide
  simp only [Threshold.decide,Tally.decide,Quantifier.bound,Bound.test,lower,upper,other,
    Bool.false_and,Bool.or_false]
  rfl

theorem test_scale (op : Bound) (c a b : Nat) (pos : 0 < c) :
    op.test (c * a) (c * b) = op.test a b := by
  cases op with
  | equal =>
    simp only [Bound.test]
    rw [Bool.eq_iff_iff,beq_iff_eq,beq_iff_eq]
    exact Nat.mul_left_cancel_iff pos
  | _ => simp [Bound.test,Nat.mul_lt_mul_left pos,Nat.mul_le_mul_left_iff pos]

/-- Seven to three and seventy to thirty are the same statement. -/
theorem Threshold.scale (h : Threshold) (t : Tally) (c : Nat) (pos : 0 < c) :
    h.decide ⟨c * t.total,c * t.lower,c * t.upper⟩ = h.decide t := by
  have move (a b : Nat) : a * (c * b) = c * (a * b) := Nat.mul_left_comm a c b
  simp only [Threshold.decide,Tally.decide,Quantifier.bound,move,test_scale _ _ _ _ pos,
    Nat.mul_lt_mul_left pos]
  rfl

/-- Draw one more value. Its odds may depend on the reading so far. -/
def extend (rows : Family α) (odds : α → Family β) (join : α → β → γ) : Family γ :=
  rows.flatMap fun r => (odds r.2).map fun o => (r.1 * o.1,join r.2 o.2)

theorem total_draw (w : Nat) (os : Family β) (f : β → γ) :
    total (os.map fun o => (w * o.1,f o.2)) = w * total os := by
  induction os with
  | nil => simp [total]
  | cons o os ih =>
    simp only [total,List.map_cons,List.sum_cons] at ih ⊢
    rw [ih,Nat.mul_add]

theorem mass_draw (w : Nat) (os : Family β) (f : β → γ) (q : γ → Bool) (b : Bool)
    (const : ∀ y, q (f y) = b) :
    mass (os.map fun o => (w * o.1,f o.2)) q = if b then w * total os else 0 := by
  induction os with
  | nil => cases b <;> simp [mass,total]
  | cons o os ih =>
    rw [List.map_cons,mass_cons,const,ih]
    cases b <;> simp [total,Nat.mul_add]

/-- When every row of the table has the same total, a new variable leaves
    each earlier share as it was. An unequal table would shift them. -/
theorem extend_mass (rows : Family α) (odds : α → Family β) (join : α → β → γ)
    (p : α → Bool) (q : γ → Bool) (n : Nat)
    (even : ∀ r ∈ rows, total (odds r.2) = n)
    (same : ∀ x y, q (join x y) = p x) :
    mass (extend rows odds join) q = n * mass rows p := by
  induction rows with
  | nil => simp [extend,mass,total]
  | cons r rows ih =>
    obtain ⟨w,x⟩ := r
    have head : extend ((w,x) :: rows) odds join =
        ((odds x).map fun o => (w * o.1,join x o.2)) ++ extend rows odds join := by
      simp [extend]
    have rest := ih fun r m => even r (List.mem_cons_of_mem _ m)
    rw [head,mass_append,rest,mass_draw w (odds x) (join x) q (p x) (same x),
      even (w,x) List.mem_cons_self,mass_cons,Nat.mul_add]
    cases p x <;> simp [Nat.mul_comm]

abbrev World := List (String × String)

/-- A named quantity with the weight of each value. The weights may depend
    on variables declared earlier. Every number has a stated origin. -/
structure Variable where
  name : String
  source : String
  parents : List String := []
  /-- Earlier variables this one is judged unrelated to once its parents
      are known, each with the source of that judgment. The table
      multiplies, and a multiplication nobody vouched for is refused. -/
  apart : List (String × String) := []
  /-- The parents' values in order, then the weight of each value. -/
  table : List (List String × List (String × Nat))
  deriving Repr, DecidableEq

def Variable.values (v : Variable) : List String :=
  (v.table.flatMap fun row => row.2.map Prod.fst).eraseDups

def Variable.odds (v : Variable) (w : World) : Family String :=
  ((v.table.lookup (v.parents.filterMap fun k => w.lookup k)).getD []).map fun (x,n) => (n,x)

private def distinct [BEq α] (xs : List α) : Bool := xs.eraseDups.length == xs.length

private def products : List (List String) → List (List String)
  | [] => [[]]
  | xs :: rest => xs.flatMap fun x => (products rest).map (x :: ·)

/-- Reject a table that would quietly change an earlier share. -/
def check (model : List Variable) : Except String Unit := do
  let mut seen : List Variable := []
  for v in model do
    if v.source.isEmpty then throw s!"{v.name} — a weight needs a source"
    if seen.any (·.name == v.name) then throw s!"{v.name} — declared twice"
    unless distinct v.parents do throw s!"{v.name} — repeated parent"
    let mut domains := []
    for parent in v.parents do
      let some earlier := seen.find? (·.name == parent)
        | throw s!"{v.name} — depends on {parent}, which is not declared earlier"
      domains := domains ++ [earlier.values]
    for (other,_) in v.apart do
      if v.parents.contains other then throw s!"{v.name} — {other} is both a parent and unrelated"
      unless seen.any (·.name == other) do
        throw s!"{v.name} — unrelated to {other}, which is not declared earlier"
    for earlier in seen do
      unless v.parents.contains earlier.name do
        match v.apart.lookup earlier.name with
        | some source =>
          if source.isEmpty then throw s!"{v.name} — being unrelated to {earlier.name} needs a source"
        | none => throw s!"{v.name} — say whether it depends on {earlier.name}"
    let keys := v.table.map Prod.fst
    unless distinct keys && keys.all (products domains).contains &&
        keys.length == (products domains).length do
      throw s!"{v.name} — need one row for each combination of parent values"
    let sums := v.table.map fun row => (row.2.map Prod.snd).sum
    unless sums.all (· == sums.headD 0) && sums.headD 0 > 0 do
      throw s!"{v.name} — rows need one positive total"
    unless v.table.all (fun row => distinct (row.2.map Prod.fst)) do
      throw s!"{v.name} — repeated value in a row"
    seen := seen ++ [v]

/-- Every combination of values with positive weight, in declaration order. -/
def worlds (model : List Variable) : Except String (Family World) := do
  check model
  return model.foldl (fun rows v =>
    (extend rows v.odds fun w x => w ++ [(v.name,x)]).filter (·.1 != 0)) [(1,[])]

/-- A pending reading blocks the family, as it does for a count. Evidence
    that no reading satisfies gives no share to compare. -/
def Threshold.evaluate (h : Threshold) (votes : Family Verdict) : Except String Verdict := do
  if h.den == 0 then throw "a share needs a positive denominator"
  if total votes == 0 then throw "no reading with positive weight"
  if votes.any (·.2 == .pending) then return .pending
  return h.decide (tally votes)

end Law.Weights
