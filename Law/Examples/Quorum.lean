import Law.Book

/-!
A threshold in ordinary Lean, a condition built with Lean arithmetic,
and the signed comparison corresponding to the book notation.
-/
namespace Law.Examples.Quorum

/-- The rule at a settled world. Both quantities are ordinary numbers. -/
def enough (present seats : Nat) : Prop := 3 * present ≥ 2 * seats

/-- Publication keeps the two multipliers and what is counted on each
    side. Both the compact source and the sentences recover this tree. -/
def book : Book :=
  let seats := ["A","B","C","D","E"]
  let p := Formula.call ⟨"present",[.role "s"]⟩
  let attendance := Quantity.count "s" "Seat" p
  let total := Quantity.size "Seat"
  let ratio := Formula.compare .ge (.scale 3 attendance) (.scale 2 total)
  let allSeats := Formula.compare .eq (.add attendance (.count "s" "Seat" (.neg p))) total
  { domains := [("Seat",seats)]
    inputs := [Input.mk "present" ["Seat"] false]
    evidence := seats.reverse.map fun s => (⟨"present",[s]⟩,.var (.finding s.toLower))
    relations := [⟨"quorate",[],[⟨"Two thirds",[],ratio⟩],none⟩,
                  ⟨"accounted",[],[⟨"All seats",[],allSeats⟩],none⟩] }

variable {X : Type}

/-- The number of seats is fixed. Use Lean to calculate the least
    acceptable attendance, leaving each attendance condition open. -/
def byThreshold (roster : List (Expr X)) : Expr X :=
  .count .ge ((2 * roster.length + 2) / 3) roster

/-- The representation of 3 * count ... >= 2 * size ... -/
def byWeights (roster : List (Expr X)) : Expr X :=
  .linear .ge (2 * (roster.length : Int)) (roster.map fun p => (3,p))

private theorem weighted (roster : List (Expr X)) (w : X → Bool) (k : Int) :
    (roster.map (fun p => if p.eval w then k else 0)).sum =
      k * ((roster.filter (Expr.eval w)).length : Int) := by
  induction roster with
  | nil => simp
  | cons p ps ih =>
    cases h : p.eval w <;> simp [h, ih, Int.mul_add, Int.add_comm]

/-- Valid even when several entries share findings or negate one another. -/
theorem threshold_correct (roster : List (Expr X)) (w : X → Bool) :
    (byThreshold roster).eval w = true ↔
      enough (roster.filter (Expr.eval w)).length roster.length := by
  simp [byThreshold, Expr.count, Expr.eval_linear, Function.comp_def, weighted, Comparison.test, enough]
  omega

theorem weights_correct (roster : List (Expr X)) (w : X → Bool) :
    (byWeights roster).eval w = true ↔
      enough (roster.filter (Expr.eval w)).length roster.length := by
  simp [byWeights, Expr.eval_linear, Function.comp_def, weighted, Comparison.test, enough]
  omega

theorem interchangeable (roster : List (Expr X)) (w : X → Bool) :
    (byThreshold roster).eval w = (byWeights roster).eval w := by
  exact Bool.eq_iff_iff.mpr ((threshold_correct roster w).trans (weights_correct roster w).symm)

end Law.Examples.Quorum
