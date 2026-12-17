import Law

/-! Bounded interaction with perfect recall. A layer collects every history
    at one instant. Knowledge ranges only over that layer. The protocol
    can consult it when enumerating the next possible joint moves. -/
namespace Interaction

structure Move (S R A P : Type) where
  state : S
  own : R → A
  sees : R → P

inductive History (S R A P : Type) where
  | start (state : S)
  | after (prior : History S R A P) (move : Move S R A P)

structure Layer (S R A P : Type) where
  entries : List (History S R A P)

variable {S R A P : Type}

def History.state : History S R A P → S
  | .start s => s
  | .after _ m => m.state

/-- The role remembers its own move and the percept it received at each
    step, newest first. The state and other roles' moves stay private. -/
def History.view (h : History S R A P) (r : R) : List (A × P) :=
  match h with
  | .start _ => []
  | .after prior m => (m.own r,m.sees r) :: prior.view r

namespace Layer

def start (states : List S) : Layer S R A P := ⟨states.map History.start⟩

variable (l : Layer S R A P)

/-- The index prevents querying a past history against a future layer. -/
abbrev Point := {h // h ∈ l.entries}

def Point.state {l : Layer S R A P} (h : l.Point) := h.val.state
def Point.view {l : Layer S R A P} (h : l.Point) (r : R) := h.val.view r

def histories : List l.Point := l.entries.attach

/-- Empty menus terminate a branch. An unlawful move that can actually
    occur must still appear among the possibilities. -/
def step (next : l.Point → List (Move S R A P)) : Layer S R A P :=
  ⟨l.histories.flatMap fun h => (next h).map (History.after h.val)⟩

def destination (next : l.Point → List (Move S R A P)) (h : l.Point)
    (m : Move S R A P) (hm : m ∈ next h) : (l.step next).Point :=
  ⟨.after h.val m,List.mem_flatMap.mpr ⟨h,List.mem_attach ..,List.mem_map_of_mem hm⟩⟩

def successors (next : l.Point → List (Move S R A P)) (h : l.Point) :
    List (Move S R A P × (l.step next).Point) :=
  (next h).attach.map fun m => (m.val,l.destination next h m.val m.property)

variable [DecidableEq A] [DecidableEq P]

def knows (r : R) (q : l.Point → Bool) (h : l.Point) : Bool :=
  l.histories.all fun t => t.view r != h.view r || q t

theorem knows_iff (r : R) (q : l.Point → Bool) (h : l.Point) :
    l.knows r q h = true ↔ ∀ t : l.Point, t.view r = h.view r → q t = true := by
  simp [knows,histories,List.all_eq_true]
  grind

/-- Update the information set by extending *every* previously
    indistinguishable history in *every* way compatible with the
    role's own action and reply. Other roles' moves need not agree. -/
theorem knows_after_iff (r : R) (next : l.Point → List (Move S R A P))
    (q : (l.step next).Point → Bool) (h : l.Point) (m : Move S R A P) (hm : m ∈ next h) :
    (l.step next).knows r q (l.destination next h m hm) = true ↔
      ∀ t : l.Point, t.view r = h.view r → ∀ n, ∀ hn : n ∈ next t,
        n.own r = m.own r → n.sees r = m.sees r →
        q (l.destination next t n hn) = true := by
  rw [knows_iff]
  constructor
  · intro k t view n hn own sees
    apply k
    simp only [Point.view,destination,History.view,List.cons.injEq,Prod.mk.injEq]
    exact ⟨⟨own,sees⟩,view⟩
  · rintro k ⟨x,hx⟩ same
    obtain ⟨t,_,ht⟩ := List.mem_flatMap.mp hx
    obtain ⟨n,hn,rfl⟩ := List.mem_map.mp ht
    simp only [Point.view,destination,History.view,List.cons.injEq,Prod.mk.injEq] at same
    exact k t same.2 n hn same.1.1 same.1.2

/-- Consecutive points may agree for different members of the group. -/
inductive Chain (group : List R) (start : l.Point) : l.Point → Prop where
  | here : Chain group start start
  | link {h t : l.Point} {r : R} : Chain group start h →
      r ∈ group → h.view r = t.view r → Chain group start t

private def linked (group : List R) (wave : List l.Point) (t : l.Point) :=
  wave.any fun h => group.any fun r => h.view r == t.view r

/-- Breadth first. Only the newly reached points need to be compared
    with the remaining ones. No arbitrary depth limit for mutual knowledge. -/
private def spread (group : List R) (wave rest : List l.Point) : List l.Point :=
  let p := rest.partition (l.linked group wave)
  if p.2.length < rest.length then wave ++ spread group p.1 p.2 else wave
termination_by rest.length
decreasing_by assumption

def common (group : List R) (q : l.Point → Bool) (h : l.Point) : Bool :=
  (l.spread group [h] l.histories).all q

private theorem spread_iff (group : List R) (start : l.Point)
    (wave rest earlier : List l.Point)
    (covers : ∀ t : l.Point, t ∈ earlier ++ wave ∨ t ∈ rest)
    (closed : ∀ t ∈ rest, l.linked group earlier t = false)
    (seed : start ∈ earlier ++ wave)
    (sound : ∀ t ∈ earlier ++ wave, l.Chain group start t) :
    ∀ t, t ∈ earlier ++ l.spread group wave rest ↔ l.Chain group start t := by
  fun_induction spread generalizing earlier with
  | case1 wave rest p smaller ih =>
    rw [← List.append_assoc]
    apply ih
    · intro t
      rcases covers t with h|h
      · exact .inl (List.mem_append_left _ h)
      cases e : l.linked group wave t <;> simp [p,List.partition_eq_filter_filter,h,e]
    · intro t ht
      simp [p,List.partition_eq_filter_filter] at ht
      simp [linked] at closed ht ⊢
      grind
    · exact List.mem_append_left _ seed
    · intro t ht
      rcases List.mem_append.mp ht with old|new
      · exact sound t old
      simp only [p,List.partition_eq_filter_filter,List.mem_filter,linked,List.any_eq_true,beq_iff_eq] at new
      obtain ⟨_,h,hh,r,hr,e⟩ := new
      exact .link (sound h (List.mem_append_right _ hh)) hr e
  | case2 wave rest p fixed =>
    intro t
    refine ⟨sound t,fun path => ?_⟩
    have eq := List.filter_eq_self.mp (List.filter_sublist.eq_of_length_le
      (show rest.length ≤ (rest.filter (Bool.not ∘ l.linked group wave)).length by
        simpa only [p,List.partition_eq_filter_filter,Nat.not_lt] using fixed))
    induction path with
    | here => exact seed
    | @link h t r _ hr e ih =>
      apply (covers t).resolve_right
      intro ht
      have off := eq t ht
      specialize closed t ht
      simp [linked] at closed off
      grind

theorem common_iff (group : List R) (q : l.Point → Bool) (h : l.Point) :
    l.common group q h = true ↔ ∀ t : l.Point, l.Chain group h t → q t = true := by
  have eq := l.spread_iff group h [h] l.histories [] (by simp [histories])
    (by simp [linked]) (by simp) (by simp [Chain.here])
  simp only [List.nil_append] at eq
  simp only [common,List.all_eq_true,eq]

end Layer
end Interaction
