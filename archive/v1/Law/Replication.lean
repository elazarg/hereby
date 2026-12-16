import Law.Across

/-! An expressiveness boundary on the actual interface. Fix the local outputs.
    Even carrying additional every/some relations cannot recover multiplicity. -/
namespace Law.Across
open Law.Rel Law.Register Law.Framework

def CoveredBy (rs ts : List Report) : Prop :=
  ∀ r ∈ rs, ∃ t ∈ ts, ∀ a, supported a r = supported a t

def Ready (rs : List Report) : Prop :=
  (Law.Register.blocked rs) = false

private theorem any_mono (a : Atom) {rs ts : List Report} (h : CoveredBy rs ts)
    (v : rs.any (supported a) = true) : ts.any (supported a) = true := by
  obtain ⟨r,m,y⟩ := List.any_eq_true.mp v
  obtain ⟨t,n,e⟩ := h r m
  exact List.any_eq_true.mpr ⟨t,n,(e a).symm.trans y⟩

private theorem all_mono (a : Atom) {rs ts : List Report} (h : CoveredBy rs ts)
    (v : ts.all (supported a) = true) : rs.all (supported a) = true := by
  apply List.all_eq_true.mpr
  intro r m
  obtain ⟨t,n,e⟩ := h r m
  exact (e a).trans (List.all_eq_true.mp v t n)

private theorem candidates (a : Atom) (rs : List Report) :
    a ∈ Law.Layers.tuples (rs.flatMap (·.results.getD [])) ↔
    rs.any (supported a) = true := by
  simp only [Law.Layers.tuples,List.mem_eraseDups,List.mem_map,List.mem_flatMap,
    List.any_eq_true,supported,beq_iff_eq]
  constructor
  · rintro ⟨h,⟨r,m,n⟩,e⟩
    exact ⟨r,m,h,n,e⟩
  · rintro ⟨r,m,h,n,e⟩
    exact ⟨h,⟨r,m,n⟩,e⟩

private theorem export_iff {links : List Link} {rs : List Report} {xs : List Atom}
    (ok : Ready rs) (out : carry links rs = .ok xs) (a : Atom) :
    a ∈ xs ↔ ∃ l ∈ links, ∃ b, rs.any (supported b) = true ∧
      (if b.name == l.relation && accepts l.scope b rs then
        some {b with name := l.name} else none) = some a := by
  unfold Ready at ok
  simp only [carry,ok,Bool.false_eq_true,↓reduceIte] at out
  cases out
  simp only [List.mem_flatMap,List.mem_filterMap,candidates]

theorem replication {links : List Link} {rs ts : List Report} {xs ys : List Atom}
    (qualitative : ∀ l ∈ links, l.scope ≠ .majority)
    (r : Ready rs) (t : Ready ts) (forward : CoveredBy rs ts) (back : CoveredBy ts rs)
    (left : carry links rs = .ok xs) (right : carry links ts = .ok ys) :
    ∀ a, a ∈ xs ↔ a ∈ ys := by
  have any (b : Atom) : rs.any (supported b) = ts.any (supported b) :=
    Bool.eq_iff_iff.mpr ⟨any_mono b forward,any_mono b back⟩
  have all (b : Atom) : rs.all (supported b) = ts.all (supported b) :=
    Bool.eq_iff_iff.mpr ⟨all_mono b back,all_mono b forward⟩
  have same (b : Atom) : classify b rs = classify b ts := by
    unfold Ready at r t
    simp only [classify,r,t,all,any]
  have eq (l : Link) (m : l ∈ links) (b : Atom) : accepts l.scope b rs = accepts l.scope b ts := by
    simp [accepts,qualitative l m,same]
  intro a
  rw [export_iff r left,export_iff t right]
  constructor
  · rintro ⟨l,m,b,h,e⟩
    rw [eq l m] at e
    exact ⟨l,m,b,(any b).symm.trans h,e⟩
  · rintro ⟨l,m,b,h,e⟩
    rw [← eq l m] at e
    exact ⟨l,m,b,(any b).trans h,e⟩

theorem same_decisions {links : List Link} {rs ts : List Report} {xs ys : List Atom}
    (qualitative : ∀ l ∈ links, l.scope ≠ .majority)
    (r : Ready rs) (t : Ready ts) (forward : CoveredBy rs ts) (back : CoveredBy ts rs)
    (left : carry links rs = .ok xs) (right : carry links ts = .ok ys)
    (plan : Law.Layers.Plan) (frame : Frame) (fund : Option Law.Balance.Schedule) :
    decideFrom plan frame fund xs = decideFrom plan frame fund ys :=
  summary_suffices plan frame fund xs ys (replication qualitative r t forward back left right)

end Law.Across
