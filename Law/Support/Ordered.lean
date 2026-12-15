import Law.Support

/-! A book finishes a predicate before asking about it. On the positive
    fragment this lets one pass recover every applicable ground, even when
    other grounds already proved the same head. -/
namespace Law.Support

variable {A S : Type} [DecidableEq A] [DecidableEq S]
local notation "G" => Ground A S

/-- No premise can be produced by the current or a later ground. Missing
    premises with no producer at all are allowed. -/
def ordered : List G → Bool
  | [] => true
  | r :: rs => r.needs.all (fun x => !((r :: rs).map Ground.head).contains x) && ordered rs

def forward (done : List G) : List G → List G
  | [] => done
  | r :: rs => forward (if ready done r then done ++ [r] else done) rs

omit [DecidableEq S] in
private theorem bounds (done todo : List G) :
    done ⊆ forward done todo ∧ forward done todo ⊆ done ++ todo := by
  induction todo generalizing done with
  | nil => simp [forward]
  | cons r rs ih =>
    rw [forward]
    split
    · obtain ⟨lo,hi⟩ := ih (done ++ [r])
      exact ⟨fun _ h => lo (List.mem_append_left _ h), by simpa using hi⟩
    · obtain ⟨lo,hi⟩ := ih done
      refine ⟨lo,fun g h => ?_⟩
      rcases List.mem_append.mp (hi h) with m|m <;> simp [m]

private theorem sound (rules done todo : List G) (past : done ⊆ derive rules)
    (future : todo ⊆ rules) : forward done todo ⊆ derive rules := by
  induction todo generalizing done with
  | nil => exact past
  | cons r rs ih =>
    rw [forward]
    apply ih _ _ (fun _ h => future (List.mem_cons_of_mem _ h))
    split
    next ok =>
      intro g hg
      rcases List.mem_append.mp hg with m | m
      · exact past m
      obtain rfl := List.mem_singleton.mp m
      refine (exact_ground rules g).mpr ⟨future (by simp),fun x hx => ?_⟩
      apply (exact_support rules x).mp
      have mem : Holds done x := of_decide_eq_true (List.all_eq_true.mp ok x hx)
      obtain ⟨a,ha,e⟩ := List.mem_map.mp mem
      exact List.mem_map.mpr ⟨a,past ha,e⟩
    next => exact past

omit [DecidableEq S] in
private theorem closed (done todo : List G) (ok : ordered todo = true)
    (r : G) (hr : r ∈ todo) (all : ∀ x ∈ r.needs, Holds (forward done todo) x) :
    r ∈ forward done todo := by
  induction todo generalizing done with
  | nil => contradiction
  | cons g gs ih =>
    obtain ⟨early,rest⟩ := Bool.and_eq_true_iff.mp ok
    rcases List.mem_cons.mp hr with rfl | later
    · have yes : ready done r = true := by
        apply List.all_eq_true.mpr
        intro x hx
        apply decide_eq_true
        obtain ⟨a,ha,e⟩ := List.mem_map.mp (all x hx)
        rcases List.mem_append.mp ((bounds done (r :: gs)).2 ha) with m|m
        · exact List.mem_map.mpr ⟨a,m,e⟩
        · have absent := List.all_eq_true.mp early x hx
          have present : x ∈ (r :: gs).map Ground.head := List.mem_map.mpr ⟨a,m,e⟩
          rw [List.contains_iff_mem.mpr present] at absent
          contradiction
      rw [forward, ite_eq_left yes]
      exact (bounds _ _).1 (by simp)
    · rw [forward] at all ⊢
      exact ih _ rest later all

theorem forward_iff (rules : List G) (ok : ordered rules = true) (r : G) :
    r ∈ forward [] rules ↔ r ∈ derive rules := by
  have complete : ∀ x, Supported rules x → Holds (forward [] rules) x := by
    intro x h
    induction h with
    | apply g hg _ ih => exact List.mem_map.mpr ⟨g,closed [] rules ok g hg ih,rfl⟩
  refine ⟨fun h => sound rules [] rules (by simp) (by simp) h,fun h => ?_⟩
  obtain ⟨hr,needs⟩ := (exact_ground rules r).mp h
  exact closed [] rules ok r hr fun x hx => complete x (needs x hx)

end Law.Support
