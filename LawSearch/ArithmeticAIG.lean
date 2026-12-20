import LawSearch.Search
import LawSearch.Arithmetic

/-! The SAT proof boundary is the linked Model. Every successful build
    preserves the selected answers and assumptions. Compose with checked
    LRAT to exclude an answer, establish summary sufficiency, or reject
    an empty domain. See checked_goal, checked_pair and checked_domain. -/
open Law Std.Sat Std.Tactic.BVDecide
namespace Law.Search
namespace Proof

variable (graph : Graph) (w : Bit → Bool)

/-- Read a gate relative to the final graph. The fallback makes inversion
    total. All reads through successful references use the first branch. -/
def value (a : Edge) : Bool :=
  if h : a.gate < graph.decls.size then AIG.denote w ⟨graph,a.gate,a.invert,h⟩
  else a.invert

theorem value_prefix (g : Graph) (h : AIG.IsPrefix g.decls graph.decls)
    (a : Edge) (ha : a.gate < g.decls.size) :
    value graph w a = AIG.denote w ⟨g,a.gate,a.invert,ha⟩ := by
  rw [value,dite_eq_left (Nat.lt_of_lt_of_le ha h.size_le)]
  exact AIG.denote.eq_of_isPrefix ⟨g,a.gate,a.invert,ha⟩ graph h

theorem value_entry (e : AIG.Entrypoint Bit) (h : AIG.IsPrefix e.aig.decls graph.decls) :
    value graph w (.mk e.ref.gate e.ref.invert) = AIG.denote w e := by
  rw [value_prefix graph w e.aig h _ (by simpa using e.ref.hgate)]
  simp

theorem value_flip (a : Edge) (b : Bool) :
    value graph w (a.flip b) = (value graph w a ^^ b) := by
  simp only [value,AIG.Fanin.gate_flip,AIG.Fanin.invert_flip]
  split
  · simp [AIG.denote]
  · rfl

/-- Evaluate edges in a single final graph. A later computation only
    extends the earlier graph, so both outputs can be read there. -/
def post {α : Type} (x : Build α) (p : α → Prop) : Prop :=
  ∀ (g r : Graph) a, x.run g = .ok (a,r) →
    AIG.IsPrefix r.decls graph.decls → p a

theorem binary (op : (g : Graph) → AIG.BinaryInput g → AIG.Entrypoint Bit)
    [AIG.LawfulOperator Bit AIG.BinaryInput op]
    (f : Bool → Bool → Bool)
    (semantic : ∀ g input, AIG.denote w (op g input) =
      f (AIG.denote w ⟨g,input.lhs⟩) (AIG.denote w ⟨g,input.rhs⟩))
    (a b : Edge) : post graph (Search.binary op a b) fun z =>
      value graph w z = f (value graph w a) (value graph w b) := by
  intro g r z run hr
  by_cases ha : a.gate < g.decls.size
  · by_cases hb : b.gate < g.decls.size
    · let args : g.BinaryInput := ⟨⟨_,a.invert,ha⟩,⟨_,b.invert,hb⟩⟩
      simp [Search.binary,ref,ha,hb] at run
      cases run
      have hg := Build.extend (AIG.LawfulOperator.isPrefix_aig (f := op) g args) hr
      rw [value_entry graph w (op g args) hr,value_prefix graph w g hg a ha,
        value_prefix graph w g hg b hb]
      exact semantic g args
    · simp [Search.binary,ref,ha,hb] at run
  · simp [Search.binary,ref,ha] at run

def laws : ops.Laws (value graph w) where
  post := post graph
  pure := by
    intro α x p h g r a run hr
    change Except.ok _ = _ at run
    cases run
    exact h
  bind := by
    intro α β x f p q hx hf g r b run hr
    rw [Build.run_bind] at run
    cases he : x.run g with
    | error => rw [he] at run; contradiction
    | ok z =>
      rw [he] at run
      obtain ⟨a,i⟩ := z
      change (f a).run i = .ok (b,r) at run
      exact hf a (hx g i a he (Build.extend ((f a).extendsGraph i b r run) hr)) i r b run hr
  lit := by
    intro b
    simp [ops,lit,value,graph.hzero,AIG.denote_idx_false graph.hconst]
  inv := by
    intro a
    simp [ops,inv,value_flip]
  conj := binary graph w AIG.mkAndCached (· && ·) (fun _ _ => AIG.denote_mkAndCached)
  disj := binary graph w AIG.mkOrCached (· || ·) (fun _ _ => AIG.denote_mkOrCached)
  diff := binary graph w AIG.mkXorCached (· ^^ ·) (fun _ _ => AIG.denote_mkXorCached)

theorem atom (b : Bit) :
    (laws graph w).post (Search.atom b) fun x => value graph w x = w b := by
  intro g r x run hr
  cases run
  exact (value_entry graph w (g.mkAtomCached b) hr).trans AIG.denote_mkAtomCached

attribute [local irreducible] post

theorem table (side : Bool) (ps : List Parameter) (o : Law.Options)
    (initial : Std.HashMap Parameter Edge) :
    (laws graph w).post
      (ps.foldlM (fun table p => do return table.insert p (← Search.atom (side,p))) initial)
      fun table => ∀ p, value graph w (table.getD p (lit (o.base p))) =
        if p ∈ ps then w (side,p) else value graph w (initial.getD p (lit (o.base p))) := by
  induction ps generalizing initial with
  | nil =>
    rw [List.foldlM_nil]
    apply (laws graph w).pure
    simp
  | cons p ps ih =>
    rw [List.foldlM_cons,bind_assoc]
    apply (laws graph w).bind (atom graph w (side,p))
    intro a ha
    rw [pure_bind]
    apply (laws graph w).weaken (ih _)
    intro t ht q
    rw [ht,Std.HashMap.getD_insert]
    by_cases h : q = p
    · subst q
      simp [ha]
    · simp [h,Ne.symm h]

def setting (side : Bool) (ps : List Parameter) (o : Law.Options) : Parameter → Bool :=
  Decision.overlay ps (fun p => w (side,p)) o.base

theorem inputs (side : Bool) (ps : List Parameter) (o : Law.Options) :
    (laws graph w).post (Search.inputs side ps o) fun f =>
      value graph w ∘ f = setting w side ps o := by
  unfold Search.inputs
  apply (laws graph w).bind (table graph w side ps o ∅)
  intro t ht
  apply (laws graph w).pure
  funext p
  have hlit : value graph w (lit (o.base p)) = o.base p := (laws graph w).lit _
  simp [ht,setting,Decision.overlay,hlit]

theorem run (m : Model) (ports : List Wire) (side : Bool) (o : Law.Options) :
    let q := Search.prepare m ports o
    let u := setting w side q.parameters o
    (laws graph w).post (Search.run m q side o) fun result =>
      value graph w result.1 = m.admissible.eval u ∧
      ∀ k ∈ ports, value graph w (result.2 k) = m.run u k := by
  intro q u
  unfold Search.run
  apply (laws graph w).bind (inputs graph w side q.parameters o)
  intro input hi
  apply (laws graph w).bind ((laws graph w).lower input m.admissible)
  intro domain hd
  let base : Wire → Edge := fun k => match k with
    | Wire.param p => input p
    | _ => lit false
  have agree (k : Wire) : value graph w ((∅ : Std.HashMap Wire Edge).getD k (base k)) =
      (Model.input k).eval u := by
    rw [Std.HashMap.getD_empty]
    cases k with
    | param p => exact congrFun hi p
    | _ => exact (laws graph w).lit false
  apply (laws graph w).bind ((laws graph w).execute base q.steps ∅ _ agree)
  intro state hs
  apply (laws graph w).pure
  refine ⟨hd.trans (congrArg (fun f => m.admissible.eval f) hi),?_⟩
  intro k hk
  apply (hs k).trans
  rw [← Program.run_correct]
  rw [← m.focus_correct ports o u k hk]
  apply Model.Query.specialize_correct _ ports o u _ k hk
  intro p hp
  exact ite_eq_right hp

theorem goal (m : Model) (k : Wire) (b : Bool) (o : Law.Options) :
    let q := Search.prepare m [k] o
    let u := setting w false q.parameters o
    (laws graph w).post (Search.goal m q k b o) fun e =>
      value graph w e = (m.admissible.eval u && (m.run u k == b)) := by
  intro q u
  unfold Search.goal
  apply (laws graph w).bind (run graph w m [k] false o)
  rintro ⟨allowed,read⟩ h
  apply (laws graph w).weaken ((laws graph w).conj allowed ((read k).flip (!b)))
  intro z hz
  obtain ⟨hd,he⟩ := h
  specialize he k (by simp)
  rw [hz,hd,value_flip,he]
  cases b <;> simp [u,q]

attribute [local semireducible] post

theorem build {task : Build Edge} {e : AIG.Entrypoint Bit} {b : Bool}
    (h : Search.build task = .ok e)
    (ok : (laws e.aig w).post task fun x => value e.aig w x = b) :
    AIG.denote w e = b := by
  unfold Search.build at h
  cases hx : task.run .empty with
  | error => rw [hx] at h; contradiction
  | ok pair =>
    obtain ⟨a,g⟩ := pair
    rw [hx] at h
    by_cases ha : a.gate < g.decls.size
    · simp [ref,ha,Except.bind,Bind.bind] at h
      cases h
      exact (value_prefix g w g .rfl a ha).symm.trans (ok .empty g a hx .rfl)
    · simp [ref,ha,Except.bind,Bind.bind] at h

end Proof

/-- For either polarity, every assignment of the generated graph agrees
    with the domain and the requested port in the original linked model. -/
theorem goal_correct (m : Model) (k : Wire) (b : Bool) (o : Law.Options)
    (e : AIG.Entrypoint Bit) (h : build (goal m (prepare m [k] o) k b o) = .ok e)
    (w : Bit → Bool) :
    let u := Decision.overlay (m.parameters [k] o) (fun p => w (false,p)) o.base
    AIG.denote w e = (m.admissible.eval u && (m.run u k == b)) :=
  Proof.build w h (Proof.goal e.aig w m k b o)

/-- Satisfiability of either polarity is exactly existence of an admitted
    record with that answer. Pins apply outside the selected roster. -/
theorem goal_iff (m : Model) (k : Wire) (b : Bool) (o : Law.Options)
    (e : AIG.Entrypoint Bit) (h : build (goal m (prepare m [k] o) k b o) = .ok e) :
    (∃ w, AIG.denote w e = true) ↔
    ∃ u, (∀ p ∉ m.parameters [k] o, u p = o.base p) ∧ m.admissible.eval u ∧ m.run u k = b := by
  constructor
  · rintro ⟨w,hw⟩
    rw [goal_correct m k b o e h w,Bool.and_eq_true,beq_iff_eq] at hw
    exact ⟨_,fun _ hp => ite_eq_right hp,hw⟩
  · rintro ⟨u,fixed,admitted,answer⟩
    have eq : Decision.overlay (m.parameters [k] o) u o.base = u := by
      funext p
      by_cases hp : p ∈ m.parameters [k] o
      · simp [Decision.overlay,hp]
      · simp [Decision.overlay,hp,fixed p hp]
    refine ⟨fun x => u x.2,?_⟩
    rw [goal_correct m k b o e h]
    simp [eq,admitted,answer]

theorem checked_goal (m : Model) (k : Wire) (b : Bool) (o : Law.Options)
    (e : AIG.Entrypoint Bit) (h : build (goal m (prepare m [k] o) k b o) = .ok e)
    (proof : Array LRAT.IntAction) (ok : LRAT.check proof (AIG.toCNF e))
    (u : Parameter → Bool) (fixed : ∀ p ∉ m.parameters [k] o, u p = o.base p)
    (admitted : m.admissible.eval u) :
    m.run u k ≠ b := by
  intro answer
  obtain ⟨w,hw⟩ := (goal_iff m k b o e h).mpr ⟨u,fixed,admitted,answer⟩
  exact Bool.noConfusion (hw.symm.trans (checked e proof ok w))

namespace Proof
attribute [local irreducible] post
variable (graph : Graph) (w : Bit → Bool)

theorem mismatches (x y : Wire → Edge) (ks : List Wire) (acc : Edge) :
    (laws graph w).post
      (ks.foldlM (fun a k => do disj a (← diff (x k) (y k))) acc)
      fun z => value graph w z =
        (value graph w acc || ks.any fun k => value graph w (x k) ^^ value graph w (y k)) := by
  induction ks generalizing acc with
  | nil =>
    rw [List.foldlM_nil]
    apply (laws graph w).pure
    simp
  | cons k ks ih =>
    rw [List.foldlM_cons,bind_assoc]
    apply (laws graph w).bind ((laws graph w).diff (x k) (y k))
    intro d hd
    apply (laws graph w).bind ((laws graph w).disj acc d)
    intro next hn
    apply (laws graph w).weaken (ih next)
    intro z hz
    rw [hz,hn,hd,List.any_cons,Bool.or_assoc]

theorem different (ks : List Wire) (x y : Wire → Edge) (a b : Wire → Bool)
    (hx : ∀ k ∈ ks, value graph w (x k) = a k)
    (hy : ∀ k ∈ ks, value graph w (y k) = b k) :
    (laws graph w).post
      (ks.foldlM (fun acc k => do disj acc (← diff (x k) (y k))) (lit false))
      fun z => value graph w z = (ks.filter a != ks.filter b) := by
  apply (laws graph w).weaken (mismatches graph w x y ks _)
  intro z hz
  have hlit : value graph w (lit false) = false := (laws graph w).lit _
  rw [hz,hlit,Bool.false_or,Bool.eq_iff_iff,List.any_eq_true,bne_iff_ne]
  have xor (l r : Bool) : (l ^^ r) = true ↔ l ≠ r := by decide +revert
  constructor
  · rintro ⟨k,hk,ne⟩ eq
    rw [hx k hk,hy k hk,xor] at ne
    have mem : k ∈ ks.filter a ↔ k ∈ ks.filter b := by rw [eq]
    apply ne
    rw [Bool.eq_iff_iff]
    simpa [hk] using mem
  · intro ne
    apply Classical.byContradiction; intro no
    apply ne
    apply List.filter_congr
    intro k hk
    apply Classical.byContradiction; intro h
    exact no ⟨k,hk,by rw [hx k hk,hy k hk,xor]; exact h⟩

def contrast (t : Observations.Task) (a b : Parameter → Bool) :=
  let x := t.model.run a
  let y := t.model.run b
  (t.model.admissible.eval a && t.model.admissible.eval b) &&
    ((t.summary.filter x.read == t.summary.filter y.read) &&
      (t.questions.filter x.read != t.questions.filter y.read))

theorem pair (t : Observations.Task) :
    (laws graph w).post (Search.pair t) fun z =>
      value graph w z = contrast t
        (setting w false t.parameters {}) (setting w true t.parameters {}) := by
  unfold Search.pair
  apply (laws graph w).bind (run graph w t.model t.ports false {})
  rintro ⟨a,x⟩ ⟨ha,hx⟩
  apply (laws graph w).bind (run graph w t.model t.ports true {})
  rintro ⟨b,y⟩ ⟨hb,hy⟩
  have summary (k : Wire) (h : k ∈ t.summary) : k ∈ t.ports := by
    simp [Observations.Task.ports,h]
  have question (k : Wire) (h : k ∈ t.questions) : k ∈ t.ports := by
    simp [Observations.Task.ports,h]
  apply (laws graph w).bind (different graph w t.summary x y _
    _ (fun k h => hx k (summary k h)) (fun k h => hy k (summary k h)))
  intro mismatch hm
  apply (laws graph w).bind ((laws graph w).conj a b)
  intro valid hv
  apply (laws graph w).bind (different graph w t.questions x y _
    _ (fun k h => hx k (question k h)) (fun k h => hy k (question k h)))
  intro change hc
  apply (laws graph w).bind ((laws graph w).conj (inv mismatch) change)
  intro test ht
  apply (laws graph w).weaken ((laws graph w).conj valid test)
  intro z hz
  have neg : value graph w (inv mismatch) = !value graph w mismatch := (laws graph w).inv _
  rw [hz,hv,ha,hb,ht,neg,hm,hc]
  simp [contrast,bne]
  rfl

end Proof

/-- The two record tags are independent. The shared summary is equality
    of complete positive tables, including the case that both are empty. -/
theorem pair_correct (t : Observations.Task) (e : AIG.Entrypoint Bit)
    (h : build (pair t) = .ok e) (w : Bit → Bool) :
    AIG.denote w e = Proof.contrast t
      (Proof.setting w false t.parameters {}) (Proof.setting w true t.parameters {}) :=
  Proof.build w h (Proof.pair e.aig w t)

/-- A checked refutation of the pair formula establishes exactly the
    sufficiency claim whose negation follows from Task.replay_sound. -/
theorem checked_pair (t : Observations.Task) (e : AIG.Entrypoint Bit)
    (h : build (pair t) = .ok e)
    (proof : Array LRAT.IntAction) (ok : LRAT.check proof (AIG.toCNF e)) :
    ∃ f : List Wire → List Wire, ∀ on, (t.record on).admitted →
      f (t.record on).signal = (t.record on).answers := by
  apply (Projection.factors_iff (fun on => (t.record on).admitted)
    (fun on => (t.record on).signal) (fun on => (t.record on).answers)).mpr
  intro x y hx hy same
  let w : Bit → Bool := fun (tag,p) => if tag then y.contains p else x.contains p
  have refuted := checked e proof ok w
  change AIG.denote w e = false at refuted
  rw [pair_correct t e h w] at refuted
  simp only [Observations.Task.record,Bool.and_eq_true] at hx hy same ⊢
  simp only [Proof.contrast,Proof.setting,w,Bool.false_eq_true,↓reduceIte] at refuted
  rw [hx.2,hy.2,same] at refuted
  simpa only [beq_self_eq_true, Bool.true_and, bne_eq_false_iff_eq] using refuted

attribute [local irreducible] Proof.post

/-- Admission uses every variable of the original domain before slicing. -/
theorem domain_correct (d : Expr Parameter) (e : AIG.Entrypoint Bit)
    (h : build (domainGoal d) = .ok e) (w : Bit → Bool) :
    AIG.denote w e = d.eval (fun p => w (false,p)) := by
  apply Proof.build w h
  unfold domainGoal
  apply (Proof.laws e.aig w).bind (Proof.inputs e.aig w false d.vars.eraseDups {})
  intro f hf
  apply (Proof.laws e.aig w).weaken ((Proof.laws e.aig w).lower f d)
  intro z hz
  rw [hz,hf]
  apply Expr.eval_congr
  intro p hp
  simp [Proof.setting,Decision.overlay,hp]

theorem checked_domain (d : Expr Parameter) (e : AIG.Entrypoint Bit)
    (h : build (domainGoal d) = .ok e)
    (proof : Array LRAT.IntAction) (ok : LRAT.check proof (AIG.toCNF e)) :
    ∀ u, d.eval u = false := by
  intro u
  exact (domain_correct d e h (fun p => u p.2)).symm.trans (checked e proof ok (fun p => u p.2))

end Law.Search
