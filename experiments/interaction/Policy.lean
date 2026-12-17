import Interaction

/-! One step of backward reasoning. A role commits only to its own
    action. Other roles and events can resolve the remaining choices. -/
namespace Interaction.Layer

variable {S R A P : Type} [DecidableEq A]
    (l : Layer S R A P) (r : R) (next : l.Point → List (Move S R A P))

/-- Keep the whole layer as the domain of the question at the next
    instant, even when testing just the replies to one particular act. -/
def replies (h : l.Point) (a : A) : List (l.step next).Point :=
  (l.successors next h).filterMap fun (m,k) => if m.own r = a then some k else none

variable [DecidableEq P] (goal : (l.step next).Point → Bool)

/-- A missing option at any indistinguishable history defeats a guarantee.
    The goal may itself ask what another step can secure. -/
def secures (a : A) : l.Point → Bool :=
  l.knows r fun h =>
    let outcomes := l.replies r next h a
    !outcomes.isEmpty && outcomes.all goal

/-- The local test suffices for one policy that receives only the role's
    remembered actions and observations. At each reachable history, its
    choice has at least one outcome, and every outcome meets the goal. -/
theorem policy_iff [Inhabited A] (menu : List A) :
    (∀ h : l.Point, ∃ a ∈ menu, l.secures r next goal a h = true) ↔
    ∃ f : List (A × P) → A, ∀ h : l.Point,
      let a := f (h.view r)
      a ∈ menu ∧ l.replies r next h a ≠ [] ∧ ∀ k ∈ l.replies r next h a, goal k = true := by
  let good := fun h a =>
    l.replies r next h a ≠ [] ∧ ∀ k ∈ l.replies r next h a, goal k = true
  simpa [secures,knows_iff,histories,good,List.all_eq_true] using
    Law.Choice.uniform_iff l.histories menu good (fun h => h.view r)

end Interaction.Layer
