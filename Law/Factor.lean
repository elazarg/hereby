import Law.Instantiate

/-! Bind a witness around only those conditions that mention it. A clause
    with witnesses `a` and `b` and the conditions `p(a)` and `q(b)` has
    |A| × |B| applications. The same clause without witnesses can ask for
    some `a` with `p(a)` and some `b` with `q(b)`, which grounds |A| + |B|
    conditions. The head has the same answer. The separate applications,
    which are its grounds, are gone. So this is only for a definition whose
    grounds nobody asked for. -/
namespace Law

/-- Every role named in the formula, including those bound inside it.
    A checked clause never binds the name of one of its witnesses again. -/
def Formula.roles (q : Formula) : List String :=
  let collect : Term → StateM (Array String) (Unit) := fun
    | .role x => modify (·.push x)
    | .value _ => pure ()
  ((q.mapCallsM pure collect).run #[]).2.toList.eraseDups

namespace Factor

def conjuncts : Formula → List Formula
  | .and p q => conjuncts p ++ conjuncts q
  | q => [q]

def conjoin (p : Formula) (ps : List Formula) : Formula := ps.foldl .and p

/-- A witness that no condition mentions can be dropped, since every
    domain has a value. -/
def bind (mentions : Formula → List String) (w : String × String) (parts : List Formula) :
    List Formula :=
  match parts.filter (w.1 ∈ mentions ·) with
  | [] => parts
  | p :: ps => .quantify false w.1 w.2 (conjoin p ps) :: parts.filter (w.1 ∉ mentions ·)

def bindAll (mentions : Formula → List String) (order : Binding) (parts : List Formula) :=
  order.foldl (fun parts w => bind mentions w parts) parts

/-- An interpretation gives a formula a truth value for each choice of the
    roles. The grounder is meant to be one, for each record. -/
structure Reading (V : Type) where
  domain : String → List V
  mentions : Formula → List String
  holds : Formula → (String → V) → Prop
  nonempty : ∀ t, domain t ≠ []
  conj : ∀ p q e, holds (.and p q) e ↔ holds p e ∧ holds q e
  exist : ∀ x t q e, holds (.quantify false x t q) e ↔
    ∃ v ∈ domain t, holds q (fun y => if y = x then v else e y)
  /-- Only the roles that a formula mentions can matter. -/
  relevant : ∀ q e f, (∀ x ∈ mentions q, e x = f x) → (holds q e ↔ holds q f)

variable {V : Type} (r : Reading V)

/-- `f` chooses the witnesses from their domains and leaves the rest. -/
def Chooses (ws : Binding) (e f : String → V) : Prop :=
  (∀ w ∈ ws, f w.1 ∈ r.domain w.2) ∧ ∀ x, x ∉ ws.map Prod.fst → f x = e x

theorem holds_conjuncts (q : Formula) (e : String → V) :
    r.holds q e ↔ ∀ p ∈ conjuncts q, r.holds p e := by
  induction q using conjuncts.induct with
  | case1 p q hp hq => simp only [conjuncts,List.mem_append,r.conj,hp,hq]; grind
  | case2 q h => rw [conjuncts]; · simp
                 · exact h

theorem holds_conjoin (p : Formula) (ps : List Formula) (e : String → V) :
    r.holds (conjoin p ps) e ↔ ∀ q ∈ p :: ps, r.holds q e := by
  induction ps generalizing p with
  | nil => simp [conjoin]
  | cons q ps ih =>
    rw [show conjoin p (q :: ps) = conjoin (.and p q) ps from rfl,ih]
    simp [r.conj,and_assoc]

private theorem holds_bind (w : String × String) (parts : List Formula) (e : String → V) :
    (∀ p ∈ bind r.mentions w parts, r.holds p e) ↔
      ∃ v ∈ r.domain w.2, ∀ p ∈ parts, r.holds p (fun y => if y = w.1 then v else e y) := by
  have free (v : V) (p : Formula) (h : w.1 ∉ r.mentions p) :
      r.holds p (fun y => if y = w.1 then v else e y) ↔ r.holds p e :=
    r.relevant p _ _ fun x hx => by simp [show x ≠ w.1 from fun eq => h (eq ▸ hx)]
  unfold bind
  split
  · rename_i none
    have none : ∀ p ∈ parts, w.1 ∉ r.mentions p := by simpa using none
    obtain ⟨v,hv⟩ := List.exists_mem_of_ne_nil _ (r.nonempty w.2)
    constructor
    · exact fun h => ⟨v,hv,fun p hp => (free v p (none p hp)).mpr (h p hp)⟩
    · exact fun ⟨v,_,h⟩ p hp => (free v p (none p hp)).mp (h p hp)
  · rename_i q qs used
    have used : ∀ p, p ∈ q :: qs ↔ p ∈ parts ∧ w.1 ∈ r.mentions p := by
      intro p; rw [← used]; simp
    simp only [List.mem_cons,forall_eq_or_imp,r.exist,holds_conjoin]
    constructor
    · rintro ⟨⟨v,hv,first,rest⟩,others⟩
      refine ⟨v,hv,fun p hp => ?_⟩
      by_cases h : w.1 ∈ r.mentions p
      · rcases List.mem_cons.mp ((used p).mpr ⟨hp,h⟩) with rfl | mem
        · exact first
        · exact rest p mem
      · exact (free v p h).mpr (others p (by simp [hp,h]))
    · rintro ⟨v,hv,h⟩
      refine ⟨⟨v,hv,h q ((used q).mp (by simp)).1,fun p hp => h p ((used p).mp (by simp [hp])).1⟩,?_⟩
      intro p hp
      have hp := List.mem_filter.mp hp
      exact (free v p (by simpa using hp.2)).mp (h p hp.1)

/-- Some choice of all the witnesses satisfies the conditions together
    exactly when the rebound conditions hold. The order of binding affects
    only the size. -/
theorem bindAll_correct (order : Binding) (parts : List Formula) (e : String → V)
    (distinct : (order.map Prod.fst).Nodup) :
    (∀ p ∈ bindAll r.mentions order parts, r.holds p e) ↔
      ∃ f, Chooses r order e f ∧ ∀ p ∈ parts, r.holds p f := by
  induction order generalizing parts with
  | nil =>
    constructor
    · exact fun h => ⟨e,⟨by simp,fun _ _ => rfl⟩,h⟩
    · rintro ⟨f,⟨_,same⟩,h⟩
      obtain rfl : f = e := funext fun x => same x (by simp)
      exact h
  | cons w ws ih =>
    simp only [List.map_cons,List.nodup_cons] at distinct
    rw [show bindAll r.mentions (w :: ws) parts = bindAll r.mentions ws (bind r.mentions w parts) from rfl,
      ih _ distinct.2]
    simp only [holds_bind]
    constructor
    · rintro ⟨f,⟨inside,same⟩,v,hv,h⟩
      refine ⟨_,⟨?_,?_⟩,h⟩
      · intro u hu
        rcases List.mem_cons.mp hu with rfl | hu
        · simpa using hv
        · have : u.1 ≠ w.1 := fun eq => distinct.1 (eq ▸ List.mem_map_of_mem hu)
          simpa [this] using inside u hu
      · intro x hx
        simp only [List.map_cons,List.mem_cons,not_or] at hx
        simpa [hx.1] using same x hx.2
    · rintro ⟨f,⟨inside,same⟩,h⟩
      refine ⟨fun y => if y = w.1 then e y else f y,⟨?_,?_⟩,f w.1,inside w (by simp),?_⟩
      · intro u hu
        have : u.1 ≠ w.1 := fun eq => distinct.1 (eq ▸ List.mem_map_of_mem hu)
        simpa [this] using inside u (by simp [hu])
      · intro x hx
        by_cases eq : x = w.1
        · simp [eq]
        · simpa [eq] using same x (by simp [eq,hx])
      · have : (fun y => if y = w.1 then f w.1 else if y = w.1 then e y else f y) = f := by
          funext y; by_cases eq : y = w.1 <;> simp [eq]
        simpa [this] using h

/-- Bind next the witness whose conditions range over the fewest rows. -/
def order (size : String → Nat) (ws : Binding) (supports : List (List String)) : Binding :=
  go ws.length ws supports
where
  go : Nat → Binding → List (List String) → Binding
  | 0, _, _ => []
  | n+1, ws, supports =>
    let types := Std.HashMap.ofList ws
    let joined := fun (x : String) => (supports.filter (·.contains x)).flatten.eraseDups
    let rows := fun (w : String × String) =>
      ((joined w.1).map fun x => (types[x]?.map size).getD 1).foldl (· * ·) 1
    match ws.map (fun w => (rows w,w)) |>.foldl (fun best next => match best with
        | none => some next
        | some b => some (if next.1 < b.1 then next else b)) none with
    | none => []
    | some (_,w) =>
      let used := (joined w.1).filter (· != w.1)
      w :: go n (ws.filter (·.1 != w.1)) (used :: supports.filter (!·.contains w.1))

def clause (size : String → Nat) (c : Clause) : Clause :=
  let parts := conjuncts c.body
  let best := order size c.witnesses (parts.map Formula.roles)
  -- The search proposes only an order. Fall back if it lost a witness.
  let ws := if best.isPerm c.witnesses then best else c.witnesses
  match bindAll Formula.roles ws parts with
  | [] => c
  | p :: ps => {c with witnesses := [], body := conjoin p ps}

/-- The rewritten clause has one application. It holds exactly when some
    application of the original holds. -/
theorem clause_correct (size : String → Nat) (c : Clause) (e : String → V)
    (roles : r.mentions = Formula.roles) (distinct : (c.witnesses.map Prod.fst).Nodup) :
    (∃ f, Chooses r (clause size c).witnesses e f ∧ r.holds (clause size c).body f) ↔
      ∃ f, Chooses r c.witnesses e f ∧ r.holds c.body f := by
  unfold clause
  extract_lets parts best ws
  have perm : ws.Perm c.witnesses := by
    simp only [ws]
    split
    · next h => exact List.isPerm_iff.mp h
    · exact .refl _
  have chooses (f) : Chooses r ws e f ↔ Chooses r c.witnesses e f := by
    simp only [Chooses,perm.mem_iff,(perm.map Prod.fst).mem_iff]
  have main := bindAll_correct r ws parts e ((perm.map Prod.fst).nodup_iff.mpr distinct)
  simp only [chooses,parts,← holds_conjuncts] at main
  rw [roles] at main
  split
  · rfl
  · rename_i p ps eq
    rw [eq] at main
    rw [← main,← holds_conjoin]
    constructor
    · rintro ⟨f,⟨_,same⟩,h⟩
      obtain rfl : f = e := funext fun x => same x (by simp)
      exact h
    · exact fun h => ⟨e,⟨by simp,fun _ _ => rfl⟩,h⟩

end Factor
end Law
