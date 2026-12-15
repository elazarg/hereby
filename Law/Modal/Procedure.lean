import Law.Modal
import Law.Procedure

/-! Procedure already stores the reviewer's entire information state.
    The reviewer controls which step to ask. Every reachable reply matters. -/
namespace Law.Procedure
open Law.Modal

def advance : Operator State State :=
  (possible fun s : State => s.menu.map fun m => (s,m)).comp
    (necessary fun (s,m) => (m.replies s).map (s.next m))

/-- Validated protocols start with records and give every step a reply
    alphabet. Both properties survive each reachable reply. -/
def Live (s : State) : Prop :=
  s.records ≠ [] ∧ ∀ m ∈ s.remaining, m.alphabet ≠ []

theorem Live.next {s : State} (hs : Live s) {m : Step} {a : String}
    (ha : a ∈ m.replies s) : Live (s.next m a) := by
  constructor
  · simpa [Step.replies,State.next] using (List.mem_filter.mp ha).2
  · intro step h
    exact hs.2 step (List.mem_of_mem_erase h)

theorem Live.replies {s : State} (hs : Live s) {m : Step} (hm : m ∈ s.menu) :
    m.replies s ≠ [] := by
  have alphabet := hs.2 m (List.mem_filter.mp hm).1
  obtain ⟨c,cs⟩ := List.exists_mem_of_ne_nil _ hs.1
  cases eq : m.test with
  | none =>
    obtain ⟨a,ha⟩ := List.exists_mem_of_ne_nil _ alphabet
    exact List.ne_nil_of_mem (show a ∈ m.replies s from
      List.mem_filter.mpr ⟨ha,by simp [Step.retain,eq,hs.1]⟩)
  | some test =>
    by_cases h : test.holds c = true
    · have mem : c ∈ m.retain s.records "yes" := by simp [Step.retain,eq,h,cs]
      exact List.ne_nil_of_mem (show "yes" ∈ m.replies s from
        List.mem_filter.mpr ⟨by simp [Step.alphabet,eq],by simp [List.ne_nil_of_mem mem]⟩)
    · have mem : c ∈ m.retain s.records "no" := by simp [Step.retain,eq,h,cs]
      exact List.ne_nil_of_mem (show "no" ∈ m.replies s from
        List.mem_filter.mpr ⟨by simp [Step.alphabet,eq],by simp [List.ne_nil_of_mem mem]⟩)

def reach (p : PolicyDoc) (g : Goal) : Nat → State → Bool
  | 0 => done p g
  | n+1 => fun s => done p g s || advance.eval (reach p g n) s

theorem reach_iff (p : PolicyDoc) (g : Goal) (n : Nat) (s : State) (live : Live s) :
    reach p g n s = true ↔ Solvable p g n s := by
  induction n generalizing s with
  | zero => exact exact p g 0 s
  | succ n ih =>
    simp only [reach,advance,Operator.comp,possible,Bool.or_eq_true,List.any_map,
      List.any_eq_true,Function.comp_apply,necessary_iff,List.forall_mem_map]
    constructor
    · rintro (stop | ⟨m,hm,_,replies⟩)
      · exact .stop stop
      · exact .ask m hm fun a ha => (ih _ (live.next ha)).mp (replies a ha)
    · intro sol
      cases sol with
      | stop h => exact .inl h
      | ask m hm all =>
        exact .inr ⟨m,hm,by simpa using live.replies hm,fun a ha => (ih _ (live.next ha)).mpr (all a ha)⟩

end Law.Procedure
