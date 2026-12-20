import Interaction

/-! Knowing a menu and choosing from it.

For the GDL-II reading (Thielscher, AAAI 2010, Proposition 2), use one
layer of developments, one player, and the game's legal move relation at
the last position. A legal move need not occur in a successor if play has
ended. Other readings can supply the acceptable responses to a notice. -/
namespace Interaction.Layer

variable {S R A P M : Type} [DecidableEq A] [DecidableEq P]
    (l : Layer S R A P) (r : R) (available : l.Point → M → Bool)

/-- Knowing each available move at every history recovers the entire
    relation from the view. Swapping histories handles unavailable moves. -/
theorem knows_moves_iff :
    (∀ h a, available h a = true → l.knows r (fun t => available t a) h = true) ↔
      ∃ read : List (A × P) → M → Bool, ∀ h : l.Point, read (h.view r) = available h := by
  have factor := Law.Projection.factors_iff (fun _ : l.Point => True)
    (fun h => h.view r) available
  simp only [true_implies] at factor
  rw [factor]
  simp only [knows_iff]
  constructor
  · intro known h t same
    funext a
    exact Bool.eq_iff_iff.mpr ⟨fun on => known h a on t same.symm, fun on => known t a on h same⟩
  · intro agrees h a on t same
    rw [agrees t h same]
    exact on

/-- Under full recovery, a policy choosing one available candidate exists
    exactly when each history has at least one. This is a single choice.
    To guarantee a further outcome, availability would also have to test it. -/
theorem policy_iff_nonempty_of_known [Inhabited M] (menu : List M)
    (known : ∃ read : List (A × P) → M → Bool, ∀ h : l.Point, read (h.view r) = available h) :
    (∃ act : List (A × P) → M, ∀ h : l.Point,
      act (h.view r) ∈ menu ∧ available h (act (h.view r)) = true) ↔
    ∀ h : l.Point, ∃ a ∈ menu, available h a = true := by
  constructor
  · rintro ⟨act,works⟩ h
    exact ⟨_,works h⟩
  · intro possible
    have choose := Law.Choice.uniform_iff l.histories menu (fun h a => available h a = true)
      (fun h => h.view r)
    simp only [histories,List.mem_attach,true_implies] at choose
    apply choose.mp
    intro h
    obtain ⟨a,listed,on⟩ := possible h
    have safe := (l.knows_moves_iff r available).mpr known h a on
    exact ⟨a,listed,(l.knows_iff r _ h).mp safe⟩

-- The same blank view covers two records. The first bit tests knowledge of
-- every available move. The second asks for one move known to be available.
private def office : Layer Bool Unit Bool Unit := start [false,true]

private def checkMenu (moves : office.Point → Bool → Bool) : Bool × Bool :=
  let candidates := [false,true]
  let safe := fun h a => office.knows () (fun t => moves t a) h
  (office.histories.all fun h => candidates.all fun a => !moves h a || safe h a,
   office.histories.all fun h => candidates.any (safe h))

#guard checkMenu (fun h file => !file || h.state) == (false,true)  -- Referral always works.
#guard checkMenu (fun _ _ => false) == (true,false)  -- An empty menu can be known.
#guard checkMenu (fun h a => a == h.state) == (false,false)
#guard checkMenu (fun _ _ => true) == (true,true)

end Interaction.Layer
