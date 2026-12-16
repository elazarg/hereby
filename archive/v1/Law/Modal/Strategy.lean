import Law.Modal.Intervention
import Law.Strategy

/-! The one-step table has a faster implementation than general policy
    search. This reduction checks the two questions agree. -/
namespace Law.Strategy
open Law.Modal

variable {S M : Type} [DecidableEq S] [DecidableEq M]

/-- Output the selected move when it is successful in this world.
    A locally unsuccessful move disables the plan. -/
def asRound (rows : Table S M) : Round (Row S M) M S M where
  see := Row.signal
  menu := (rows.flatMap Row.good).eraseDups
  next r m := if m ∈ r.good then [m] else []

theorem force_iff_wins (rows : Table S M) :
    (asRound rows).force.eval (fun _ => true) rows = true ↔ wins rows = true := by
  rw [Round.force_iff, wins_iff]
  simp only [Round.enabled_iff,asRound,and_true,List.mem_eraseDups,List.mem_flatMap]
  constructor
  · rintro ⟨f,ne,h⟩
    refine ⟨ne,f,fun r hr => ?_⟩
    obtain ⟨m,_,eq,ok⟩ := h r hr
    exact ⟨m,by grind,eq⟩
  · rintro ⟨ne,f,h⟩
    refine ⟨f,ne,fun r hr => ?_⟩
    obtain ⟨m,hm,eq⟩ := h r hr
    exact ⟨m,⟨r,hr,hm⟩,eq,by simp [hm]⟩

end Law.Strategy
