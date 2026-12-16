import Law.Certification

/-! Receipt times may be any nonempty list of naturals. Relative to a
    single notice, four timing questions have just six answer patterns. -/
namespace Law.Endpoints
open Law.Certification

structure Profile where
  allLater : Bool
  allAtLeast : Bool
  someLater : Bool
  someAtLeast : Bool
  deriving DecidableEq, Repr

def profile (n : Nat) (ts : List Nat) : Profile :=
  ⟨ts.all (fun t => decide (n < t)),ts.all (fun t => decide (n ≤ t)),
   ts.any (fun t => decide (n < t)),ts.any (fun t => decide (n ≤ t))⟩

def samples : List (List Nat) := [[2],[2,3],[2,4],[3],[3,4],[4]]
def profiles := samples.map (profile 3)

def insert (b c : Bool) (p : Profile) : Profile :=
  ⟨b && p.allLater,c && p.allAtLeast,b || p.someLater,c || p.someAtLeast⟩

private theorem append_one {p : Profile} (hp : p ∈ (profile 3 []) :: profiles)
    (n t : Nat) : insert (decide (n < t)) (decide (n ≤ t)) p ∈ profiles := by
  have finite : (profile 3 [] :: profiles).all (fun q =>
      [insert false false q, insert false true q, insert true true q].all
        profiles.contains) = true := by decide
  have h := List.all_eq_true.mp finite p hp
  simp only [List.all_cons,List.all_nil,Bool.and_true,Bool.and_eq_true,List.contains_iff_mem] at h
  rcases Nat.lt_trichotomy n t with e | e | e
  · simpa [e,Nat.le_of_lt e] using h.2.2
  · subst t; simpa using h.2.1
  · simpa [Nat.not_lt.mpr (Nat.le_of_lt e),Nat.not_le.mpr e] using h.1

theorem six (n : Nat) (ts : List Nat) (nonempty : ts ≠ []) : profile n ts ∈ profiles := by
  induction ts with
  | nil => contradiction
  | cons t ts ih =>
    have h : profile n ts ∈ (profile 3 []) :: profiles := by
      by_cases e : ts = []
      · subst ts; exact List.mem_cons.mpr (.inl rfl)
      · exact List.mem_cons.mpr (.inr (ih e))
    exact append_one h n t

theorem complete (f g : Profile → Bool)
    (agree : ∀ s ∈ samples, f (profile 3 s) = g (profile 3 s))
    (n : Nat) (ts : List Nat) (nonempty : ts ≠ []) :
    f (profile n ts) = g (profile n ts) := by
  obtain ⟨s,m,h⟩ := List.mem_map.mp (six n ts nonempty)
  rw [← h]
  exact agree s m

structure Point where
  tal : Bool
  noa : Bool
  timing : Profile
  deriving DecidableEq, Repr

def people := [(false,false),(true,false),(false,true),(true,true)]

def points := people.flatMap fun (t,n) => profiles.map (Point.mk t n)

def bits (p : Point) :=
  [p.tal,p.noa,p.timing.allLater,p.timing.allAtLeast,p.timing.someLater,p.timing.someAtLeast]

def le (a b : Point) := ((bits a).zip (bits b)).all (fun (x,y) => !x || y)

def checkMono (f : Point → Bool) :=
  points.all fun a => points.all fun b => !le a b || !f a || f b

theorem checked {f : Point → Bool} (h : checkMono f = true) :
    monotone points le f := by
  intro a ha b hb rel yes
  have g := List.all_eq_true.mp (List.all_eq_true.mp h a ha) b hb
  simpa [rel,yes] using g

/-- The assumption is that the intended rule depends only on these six
    bits and is monotone. The tested draft need not have the same syntax. -/
theorem certify (f g : Point → Bool)
    (target : monotone points le g)
    (cover : covers points le f (boundary points le f) = true)
    (agree : ∀ p ∈ boundary points le f, g p = f p)
    (t u : Bool) (n : Nat) (ts : List Nat) (nonempty : ts ≠ []) :
    g ⟨t,u,profile n ts⟩ = f ⟨t,u,profile n ts⟩ := by
  have mem : (t,u) ∈ people := by cases t <;> cases u <;> decide
  have sub : boundary points le f ⊆ points := fun _ h => (List.mem_filter.mp h).1
  apply sufficient sub cover g target agree
  exact List.mem_flatMap.mpr ⟨(t,u),mem,List.mem_map.mpr ⟨_,six n ts nonempty,rfl⟩⟩

end Law.Endpoints
