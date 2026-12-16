import Std

/-! Finite ground rules. An explicit negative claim is data, as independent
    of its positive counterpart as any other premise. No absence tests.
    A ground includes its source and the whole list of premises. -/
namespace Law.Support

structure Ground (Atom Source : Type) where
  source : Source
  needs : List Atom
  head : Atom
  deriving DecidableEq, Repr

variable {A S : Type}

inductive Supported (rules : List (Ground A S)) : A → Prop where
  | apply (r) : r ∈ rules → (∀ x ∈ r.needs, Supported rules x) → Supported rules r.head

theorem monotone {p q : List (Ground A S)} (ext : ∀ r ∈ p, r ∈ q)
    {x} (h : Supported p x) : Supported q x := by
  induction h with
  | apply r hr _ ih => exact .apply r (ext r hr) ih

/-- A dependency boundary can include both signs. Anything added outside
    that boundary, even a contradiction, leaves its answers unchanged. -/
theorem localize {p q : List (Ground A S)} (inside : A → Prop)
    (keep : ∀ r ∈ q, inside r.head → r ∈ p ∧ ∀ x ∈ r.needs, inside x)
    {x} (h : Supported q x) (hx : inside x) : Supported p x := by
  induction h with
  | apply r hr _ ih =>
    obtain ⟨old, deps⟩ := keep r hr hx
    exact .apply r old (fun y hy => ih y hy (deps y hy))

/-- With at most one premise per rule, pooling two sets of facts adds
    no new conclusions. All non-factual rules must be shared. -/
theorem pooled {p q u : List (Ground A S)}
    (left : ∀ r ∈ p, r ∈ u) (right : ∀ r ∈ q, r ∈ u)
    (shape : ∀ r ∈ u, (r.needs = [] ∧ (r ∈ p ∨ r ∈ q)) ∨
      (∃ a, r.needs = [a] ∧ r ∈ p ∧ r ∈ q)) (x : A) :
    Supported u x ↔ Supported p x ∨ Supported q x := by
  constructor
  · intro h
    induction h with
    | apply r hr _ ih =>
      rcases shape r hr with ⟨empty,hp | hq⟩ | ⟨a,one,hp,hq⟩
      · exact .inl (.apply r hp (by simp [empty]))
      · exact .inr (.apply r hq (by simp [empty]))
      · rcases ih a (by simp [one]) with h | h
        · exact .inl (.apply r hp (by simpa [one] using h))
        · exact .inr (.apply r hq (by simpa [one] using h))
  · exact fun h => h.elim (monotone left) (monotone right)

variable [DecidableEq A] [DecidableEq S]
abbrev Holds (done : List (Ground A S)) (x : A) := x ∈ done.map Ground.head

def ready (done : List (Ground A S)) (r : Ground A S) : Bool :=
  r.needs.all fun x => decide (Holds done x)

private def scan : Nat → List (Ground A S) → List (Ground A S) → List (Ground A S)
  | 0, _, done => done
  | n+1, todo, done =>
    match todo.find? (ready done) with
    | none => done
    | some r => scan n (todo.erase r) (r :: done)

/-- Newest ground first. Even a second source for an established head fires.
    Each successful step moves one ground from todo to done. -/
def derive (rules : List (Ground A S)) := scan rules.length rules []

private theorem scan_correct (rules : List (Ground A S)) (n : Nat)
    (todo done : List (Ground A S)) (size : todo.length ≤ n)
    (partition : ∀ r, r ∈ rules ↔ r ∈ todo ∨ r ∈ done)
    (sound : ∀ r ∈ done, ∀ x ∈ r.needs, Supported rules x) :
    let result := scan n todo done
    (∀ r ∈ result, r ∈ rules ∧ ∀ x ∈ r.needs, Supported rules x) ∧
    (∀ r ∈ rules, (∀ x ∈ r.needs, Holds result x) → r ∈ result) := by
  induction n generalizing todo done with
  | zero =>
    have empty : todo = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst todo
    simp only [scan]
    exact ⟨fun r hr => ⟨(partition r).mpr (.inr hr),sound r hr⟩,
      fun r hr _ => ((partition r).mp hr).resolve_left (by simp)⟩
  | succ n ih =>
    simp only [scan]
    split
    next h =>
      refine ⟨fun r hr => ⟨(partition r).mpr (.inr hr),sound r hr⟩, ?_⟩
      intro r hr premises
      apply ((partition r).mp hr).resolve_left
      intro ht
      exact List.find?_eq_none.mp h r ht (List.all_eq_true.mpr fun x hx =>
        decide_eq_true (premises x hx))
    next r h =>
      have hr := List.mem_of_find?_eq_some h
      apply ih
      · rw [List.length_erase_of_mem hr]; omega
      · intro t
        rw [partition, List.mem_cons]
        by_cases e : t = r
        · subst t; simp [hr]
        · simp [List.mem_erase_of_ne e, e]
      · intro t ht
        rcases List.mem_cons.mp ht with e | old
        · subst t
          intro x hx
          have ok := List.find?_some h
          unfold ready at ok
          have mem : Holds done x := of_decide_eq_true
            (List.all_eq_true.mp ok x hx)
          obtain ⟨g,hg,rfl⟩ := List.mem_map.mp mem
          exact .apply g ((partition g).mpr (.inr hg)) (sound g hg)
        · exact sound t old

theorem exact_support (rules : List (Ground A S)) (x : A) :
    Holds (derive rules) x ↔ Supported rules x := by
  obtain ⟨sound,closed⟩ := scan_correct rules rules.length rules [] (by omega)
    (by simp) (by simp)
  constructor
  · intro hx
    obtain ⟨r,hr,rfl⟩ := List.mem_map.mp hx
    exact .apply r (sound r hr).1 (sound r hr).2
  · intro hx
    induction hx with
    | apply r hr _ ih => exact List.mem_map.mpr ⟨r,closed r hr ih,rfl⟩

theorem exact_ground (rules : List (Ground A S)) (r : Ground A S) :
    r ∈ derive rules ↔ r ∈ rules ∧ ∀ x ∈ r.needs, Supported rules x := by
  obtain ⟨sound,closed⟩ := scan_correct rules rules.length rules [] (by omega)
    (by simp) (by simp)
  exact ⟨sound r, fun h => closed r h.1 fun x hx => (exact_support rules x).mpr (h.2 x hx)⟩

/-- The first program supplies the enumeration. Passing it separately
    forces the caller to have at least one account. Intersect whole rules,
    including leaf identities, before recomputing support. -/
def shared (first : List (Ground A S)) (others : List (List (Ground A S))) :=
  first.filter fun r => others.all fun rules => rules.contains r

theorem shared_iff (first : List (Ground A S)) (others : List (List (Ground A S))) (r) :
    r ∈ shared first others ↔ ∀ p ∈ first :: others, r ∈ p := by
  simp [shared, List.all_eq_true]

theorem shared_support (first : List (Ground A S)) (others : List (List (Ground A S))) (x)
    (h : Holds (derive (shared first others)) x) :
    ∀ p ∈ first :: others, Holds (derive p) x := by
  intro p hp
  exact (exact_support p x).mpr (monotone
    (fun r hr => (shared_iff first others r).mp hr p hp) ((exact_support _ _).mp h))

end Law.Support
