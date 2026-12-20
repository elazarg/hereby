import Law.Link

/-! A relational specification of a grounded component. The clauses
    are read against a candidate set of tuples. No ground registers,
    assignment order, or iteration bound occur in the model equations. -/
namespace Law.Stratum

abbrev Env := Wire → Bool
abbrev Extension := Atom → Bool
def cells (e : Env) (a : Atom) := e (.cell a)

def Fires (e : Env) (x : Extension) (d : Definition) (r : Rule) : Prop :=
  e (.param (.provision r.origin.label)) = true ∧ r.body.eval x = true ∧
    ∀ a ∈ d.coverage, cells e a = true

def Follows (e : Env) (x : Extension) (d : Definition) : Prop :=
  (∃ r ∈ d.rules, Fires e x d r) ∨
  ∃ a ∈ d.coverage, cells e a = false ∧ e (.param (.provider a d.head)) = true

def Extends (ds : List Definition) (e : Env) (x : Extension) : Prop :=
  ∀ a, a ∉ ds.map Definition.head → x a = cells e a

def Below (x y : Extension) := ∀ a, x a = true → y a = true

def Solution (ds : List Definition) (e : Env) (x : Extension) : Prop :=
  Extends ds e x ∧ ∀ d ∈ ds, x d.head = true ↔ Follows e x d

def Positive (ds : List Definition) (e : Env) : Prop :=
  ∀ x y, Extends ds e x → Extends ds e y → Below x y →
    ∀ d ∈ ds, Follows e x d → Follows e y d

private abbrev apps (ds : List Definition) := ds.flatMap Definition.applications
private abbrev posts (ds : List Definition) := ds.map Definition.publish
private abbrev clear (ds : List Definition) :=
  ds.map fun d => Assignment.mk (Wire.cell d.head) (.lit false)

structure Valid (ds : List Definition) : Prop where
  distinct : (ds.map Definition.head).Nodup
  unique : ((apps ds).map Assignment.target).Nodup
  external : ∀ d ∈ ds, ∀ a ∈ d.coverage, a ∉ ds.map Definition.head

variable {ds : List Definition} {e : Env}

/-- At the instant of a write all wires outside the write set still
    carry their initial value. Distinct targets preserve the result. -/
private theorem written (p : Circuit) (e : Env) (s : Assignment Wire)
    (unique : (p.map Assignment.target).Nodup) (mem : s ∈ p) :
    ∃ t : Env, (∀ k, k ∉ p.map Assignment.target → t k = e k) ∧
      Program.denote p e s.target = s.value.eval t := by
  induction p generalizing e with
  | nil => simp at mem
  | cons a p ih =>
    simp only [List.map_cons, List.nodup_cons] at unique
    rcases List.mem_cons.mp mem with eq | h
    · subst s
      refine ⟨e, fun _ _ => rfl, ?_⟩
      rw [Program.denote, Program.untouched _ _ _ unique.1, ite_eq_left rfl]
    · rw [Program.denote]
      obtain ⟨t,agree,val⟩ := ih _ unique.2 h
      refine ⟨t,?_,val⟩
      intro k hk
      simp only [List.map_cons, List.mem_cons, not_or] at hk
      rw [agree _ hk.2, ite_eq_right hk.1]

private theorem not_app (ds : List Definition) (k : Wire)
    (ne : ∀ g, Wire.ground g ≠ k) : k ∉ (apps ds).map Assignment.target := by
  intro mem
  obtain ⟨s,hs,eq⟩ := List.mem_map.mp mem
  obtain ⟨d,_,hs⟩ := List.mem_flatMap.mp hs
  obtain ⟨r,_,rfl⟩ := List.mem_map.mp hs
  exact ne _ eq

private theorem apps_cell (ds : List Definition) (e : Env) :
    cells (Program.denote (apps ds) e) = cells e := by
  funext a
  apply Program.untouched
  exact not_app ds _ (by simp)

private theorem apps_param (ds : List Definition) (e : Env) (p : Parameter) :
    Program.denote (apps ds) e (.param p) = e (.param p) := by
  apply Program.untouched
  exact not_app ds _ (by simp)

private def Agrees (ds : List Definition) (e t : Env) :=
  Extends ds e (cells t) ∧ ∀ p, t (.param p) = e (.param p)

private theorem fires (h : Valid ds) {t : Env} (ht : Agrees ds e t)
    {d : Definition} (hd : d ∈ ds) {r : Rule} (hr : r ∈ d.rules) :
    Program.denote (apps ds) t (.ground r.origin) = true ↔ Fires e (cells t) d r := by
  obtain ⟨u,agree,val⟩ := written _ t (d.application r) h.unique
    (List.mem_flatMap.mpr ⟨d,hd,List.mem_map_of_mem hr⟩)
  have eq : cells u = cells t := by
    funext a
    apply agree
    exact not_app ds _ (by simp)
  have par (p : Parameter) : u (.param p) = e (.param p) := by
    rw [agree, ht.2]
    exact not_app ds _ (by simp)
  change Program.denote (apps ds) t (.ground r.origin) = _ at val
  rw [val]
  have guard (a) (ha : a ∈ d.coverage) : u (.cell a) = cells e a := by
    change cells u a = _
    rw [eq, ht.1 a (h.external d hd a ha)]
  have body : r.body.eval (fun k => u (.cell k)) = r.body.eval (cells t) :=
    congrArg (fun x => r.body.eval x) eq
  simp [Definition.application, Expr.eval_subst, Expr.eval, par, Fires, body]
  simp_all [cells]

private theorem post_targets (ds : List Definition) :
    (posts ds).map Assignment.target = (ds.map Definition.head).map Wire.cell := by
  simp [posts, Definition.publish, Function.comp_def]

private theorem distinct_cells (h : Valid ds) :
    ((ds.map Definition.head).map Wire.cell).Nodup :=
  h.distinct.map Wire.cell (fun _ _ ne eq => ne (Wire.cell.inj eq))

private def advance (ds : List Definition) (t : Env) :=
  Program.denote (posts ds) (Program.denote (apps ds) t)

private theorem advance_agrees {t : Env} (ht : Agrees ds e t) : Agrees ds e (advance ds t) := by
  constructor
  · intro a ha
    unfold advance cells
    rw [Program.untouched, show Program.denote (apps ds) t (.cell a) = cells t a from
      congrFun (apps_cell ds t) a, ht.1 a ha]
    rfl
    rw [post_targets]
    simpa using ha
  · intro p
    unfold advance
    rw [Program.untouched, apps_param, ht.2]
    rw [post_targets]
    simp

private theorem step (h : Valid ds) {t : Env} (ht : Agrees ds e t)
    {d : Definition} (hd : d ∈ ds) :
    cells (advance ds t) d.head = true ↔ Follows e (cells t) d := by
  obtain ⟨u,agree,val⟩ := written (posts ds) (Program.denote (apps ds) t) d.publish
    (post_targets ds ▸ distinct_cells h) (List.mem_map_of_mem hd)
  have hits (r : Rule) (hr : r ∈ d.rules) :
      u (.ground r.origin) = true ↔ Fires e (cells t) d r := by
    rw [agree, fires h ht hd hr]
    rw [post_targets]
    simp
  have guard (a) (ha : a ∈ d.coverage) : u (.cell a) = cells e a := by
    have ha' := h.external d hd a ha
    rw [agree, show Program.denote (apps ds) t (.cell a) = cells t a from
      congrFun (apps_cell ds t) a, ht.1 a ha']
    rw [post_targets]
    simpa using ha'
  have par (p : Parameter) : u (.param p) = e (.param p) := by
    rw [agree, apps_param, ht.2]
    rw [post_targets]
    simp
  change cells (advance ds t) d.head = _ at val
  rw [val]
  simp [Definition.publish, Expr.any, Expr.eval_fold, Test.accepts, Expr.eval, par, Follows,
    List.any_eq_true, Function.comp_def]

  simp only [Option.mem_def] at guard
  grind

private def round (ds : List Definition) (e : Env) : Nat → Env
  | 0 => Program.denote (clear ds) e
  | n+1 => advance ds (round ds e n)

private abbrev atRound (ds : List Definition) (e : Env) (n : Nat) := cells (round ds e n)

private theorem unroll (ds : List Definition) (e : Env) (n : Nat) :
    Program.denote (clear ds ++ (List.replicate n (apps ds ++ posts ds)).flatten) e =
      round ds e n := by
  induction n with
  | zero => simp [round]
  | succ n ih =>
    rw [List.replicate_succ', List.flatten_append, ← List.append_assoc, Program.denote_append, ih]
    simp [Program.denote_append, advance, round]

private theorem clear_targets (ds : List Definition) :
    (clear ds).map Assignment.target = (ds.map Definition.head).map Wire.cell := by
  simp [clear, Function.comp_def]

private theorem agrees (ds : List Definition) (e : Env) (n : Nat) :
    Agrees ds e (round ds e n) := by
  induction n with
  | zero =>
    constructor
    · intro a ha
      apply Program.untouched
      rw [clear_targets]
      simpa using ha
    · intro p
      apply Program.untouched
      rw [clear_targets]
      simp
  | succ n ih => exact advance_agrees ih

private theorem bottom (h : Valid ds) {x : Extension} (hx : Extends ds e x) :
    Below (atRound ds e 0) x := by
  intro a ha
  by_cases mem : a ∈ ds.map Definition.head
  · obtain ⟨d,hd,rfl⟩ := List.mem_map.mp mem
    obtain ⟨_,_,val⟩ := written (clear ds) e ⟨.cell d.head, .lit false⟩
      (clear_targets ds ▸ distinct_cells h) (List.mem_map_of_mem hd)
    exact Bool.noConfusion (ha.symm.trans val)
  · exact (hx a mem).trans (((agrees ds e 0).1 a mem).symm.trans ha)

private theorem next (h : Valid ds) (n : Nat) (d : Definition) (hd : d ∈ ds) :
    atRound ds e (n+1) d.head = true ↔ Follows e (atRound ds e n) d :=
  step h (agrees ds e n) hd

private theorem ascending (h : Valid ds) (pos : Positive ds e) (n : Nat) :
    Below (atRound ds e n) (atRound ds e (n+1)) := by
  induction n with
  | zero => exact bottom h (agrees ds e 1).1
  | succ n ih =>
    intro a ha
    by_cases mem : a ∈ ds.map Definition.head
    · obtain ⟨d,hd,rfl⟩ := List.mem_map.mp mem
      exact (next h _ d hd).mpr
        (pos _ _ (agrees ds e n).1 (agrees ds e (n+1)).1 ih d hd ((next h n d hd).mp ha))
    · exact ((agrees ds e _).1 a mem).trans (((agrees ds e _).1 a mem).symm.trans ha)

private theorem least (h : Valid ds) (pos : Positive ds e) (n : Nat)
    {x : Extension} (sol : Solution ds e x) : Below (atRound ds e n) x := by
  induction n with
  | zero => exact bottom h sol.1
  | succ n ih =>
    intro a ha
    by_cases mem : a ∈ ds.map Definition.head
    · obtain ⟨d,hd,rfl⟩ := List.mem_map.mp mem
      exact (sol.2 d hd).mpr
        (pos _ _ (agrees ds e n).1 sol.1 ih d hd ((next h n d hd).mp ha))
    · exact (sol.1 a mem).trans (((agrees ds e _).1 a mem).symm.trans ha)

private theorem smaller {x y : Extension} (lt : Below x y) (as : List Atom) :
    List.Sublist (as.filter x) (as.filter y) := by
  induction as with
  | nil => simp
  | cons a as ih =>
    cases h : x a
    · cases h2 : y a <;> simp [h, h2, ih, List.Sublist.cons]
    · simp [h, lt a h, ih]

private theorem grows (h : Valid ds) (pos : Positive ds e) (n : Nat)
    (diff : atRound ds e n ≠ atRound ds e (n+1)) :
    ((ds.map Definition.head).filter (atRound ds e n)).length <
      ((ds.map Definition.head).filter (atRound ds e (n+1))).length := by
  apply Nat.lt_of_not_ge
  intro le
  have eq := (smaller (ascending h pos n) (ds.map Definition.head)).eq_of_length_le le
  apply diff
  funext a
  by_cases mem : a ∈ ds.map Definition.head
  · have iff := congrArg (fun l : List Atom => a ∈ l) eq
    simp only [List.mem_filter, mem, true_and] at iff
    exact Bool.eq_iff_iff.mpr (Iff.of_eq iff)
  · exact ((agrees ds e n).1 a mem).trans (((agrees ds e (n+1)).1 a mem).symm)

/-- A nonstationary round adds a true atom. Once stationary the
    extension solves the equations, hence bounds every later iterate. -/
private theorem settled (h : Valid ds) (pos : Positive ds e) :
    Solution ds e (atRound ds e ds.length) := by
  let size := fun n => ((ds.map Definition.head).filter (atRound ds e n)).length
  have progress (n : Nat) : Solution ds e (atRound ds e n) ∨ n < size (n+1) := by
    induction n with
    | zero =>
      by_cases eq : atRound ds e 0 = atRound ds e 1
      · exact .inl ⟨(agrees ds e 0).1, fun d hd => by
          rw [← next h 0 d hd, eq]⟩
      · exact .inr (Nat.lt_of_le_of_lt (Nat.zero_le _) (grows h pos 0 eq))
    | succ n ih =>
      rcases ih with sol | added
      · have eq : atRound ds e (n+1) = atRound ds e n := by
          funext a
          exact Bool.eq_iff_iff.mpr ⟨least h pos (n+1) sol a, ascending h pos n a⟩
        exact .inl (eq.symm ▸ sol)
      · by_cases eq : atRound ds e (n+1) = atRound ds e (n+2)
        · exact .inl ⟨(agrees ds e _).1, fun d hd => by
            rw [← next h (n+1) d hd, eq]⟩
        · exact .inr (Nat.lt_of_le_of_lt added (grows h pos _ eq))
  refine (progress ds.length).resolve_right (Nat.not_lt.mpr ?_)
  simpa using (List.filter_sublist (p := atRound ds e (ds.length+1))
    (l := ds.map Definition.head)).length_le

/-- The actual recursive program computes the least solution and leaves
    precisely the applications supported at that solution. Initial values
    on local cells and old ground registers are immaterial. -/
theorem stratum_correct (h : Valid ds) (pos : Positive ds e) :
    let out := Program.run (stratum ds true) e
    Solution ds e (cells out) ∧
    (∀ x, Solution ds e x → Below (cells out) x) ∧
    ∀ d ∈ ds, ∀ r ∈ d.rules,
      out (.ground r.origin) = true ↔ Fires e (cells out) d r := by
  let out := Program.run (stratum ds true) e
  have eval : out.read = Program.denote (apps ds) (round ds e ds.length) := by
    funext k
    show Program.run (stratum ds true) e k = _
    rw [Program.run_correct]
    change Program.denote
      ((clear ds ++ (List.replicate ds.length (apps ds ++ posts ds)).flatten) ++ apps ds) e k = _
    rw [Program.denote_append, unroll]
  have eq : cells out = atRound ds e ds.length := by
    change cells out.read = _
    rw [eval, apps_cell]
  change Solution ds e (cells out) ∧ (∀ x, Solution ds e x → Below (cells out) x) ∧
    ∀ d ∈ ds, ∀ r ∈ d.rules, out (.ground r.origin) = true ↔ Fires e (cells out) d r
  rw [eq]
  refine ⟨settled h pos, fun _ hx => least h pos _ hx, ?_⟩
  intro d hd r hr
  rw [eval]
  exact fires h (agrees ds e _) hd hr

/-- The linker's edge classification is sufficient. Internal references
    can use only monotone operations, and only in a recursive component. -/
def Stratified (ds : List Definition) (recursive : Bool) :=
  ∀ d ∈ ds, ∀ r ∈ d.deps, r.cell ∈ ds.map Definition.head →
    recursive = true ∧ r.strict = false

private def Refines (strict x y : Bool) :=
  if strict then x = y else x = true → y = true

private theorem refines (x y : Extension) (q : Expr Atom) (strict : Bool)
    (h : ∀ r ∈ reads strict q, Refines r.strict (x r.cell) (y r.cell)) :
    Refines strict (q.eval x) (q.eval y) := by
  induction q generalizing strict with
  | lit b => simp [Expr.eval, Refines]
  | var a => exact h ⟨a,strict⟩ (by simp [reads])
  | neg q ih =>
    have eq : q.eval x = q.eval y := ih true (by simpa [reads] using h)
    simp [Expr.eval, eq, Refines]
  | group op n q ih =>
    let later := op.strictBelow strict
    have branch (i : Fin n) : Refines later ((q i).eval x) ((q i).eval y) := by
      apply ih i later
      intro r hr
      apply h r
      rw [reads]
      exact List.mem_flatten.mpr ⟨_,List.mem_ofFn.mpr ⟨i,rfl⟩,hr⟩
    by_cases eq : later = true
    · have same (i : Fin n) : (q i).eval x = (q i).eval y := by
        simpa [Refines, eq] using branch i
      simp [Expr.eval, same, Refines]
    · have sub (i : Fin n) : (q i).eval x = true → (q i).eval y = true := by
        simpa [Refines, eq] using branch i
      cases op <;> cases strict <;> simp [later, Test.strictBelow] at eq
      · simp [Expr.eval, Test.accepts, Refines, List.all_eq_true]
        exact fun ok i => sub i (ok i)
      · simp [Expr.eval, Test.accepts, Refines, List.any_eq_true]
        intro i ok
        exact ⟨i,sub i ok⟩

private theorem body_mono {recursive : Bool} (h : Stratified ds recursive)
    {x y : Extension} (hx : Extends ds e x) (hy : Extends ds e y)
    (le : recursive = true → Below x y) {d : Definition} (hd : d ∈ ds)
    {r : Rule} (hr : r ∈ d.rules) : r.body.eval x = true → r.body.eval y = true := by
  apply refines x y r.body false
  intro edge he
  by_cases mem : edge.cell ∈ ds.map Definition.head
  · obtain ⟨loop,weak⟩ := h d hd edge
      (List.mem_append_right _ (List.mem_flatMap.mpr ⟨r,hr,he⟩)) mem
    rw [weak]
    exact le loop _
  · rw [hx _ mem,hy _ mem]
    simp [Refines]

private theorem entails {recursive : Bool} (h : Stratified ds recursive)
    {x y : Extension} (hx : Extends ds e x) (hy : Extends ds e y)
    (le : recursive = true → Below x y) (d : Definition) (hd : d ∈ ds) :
    Follows e x d → Follows e y d := by
  rintro (⟨r,hr,on,body,guard⟩ | missing)
  · refine .inl ⟨r,hr,on,?_,guard⟩
    exact body_mono h hx hy le hd hr body
  · exact .inr missing

theorem positive (h : Stratified ds true) (e : Env) : Positive ds e :=
  fun _ _ hx hy le => entails h hx hy (fun _ => le)

/-- This version applies to both forms of stratum. Its hypotheses are
    structural checks on the component, independent of the input world. -/
theorem correct {recursive : Bool}
    (heads : (ds.map Definition.head).Nodup)
    (grounds : ((ds.flatMap Definition.applications).map Assignment.target).Nodup)
    (stratified : Stratified ds recursive) (e : Env) :
    let out := Program.run (stratum ds recursive) e
    Solution ds e (cells out) ∧
    (∀ x, Solution ds e x → Below (cells out) x) ∧
    ∀ d ∈ ds, ∀ r ∈ d.rules,
      out (.ground r.origin) = true ↔ Fires e (cells out) d r := by
  have h : Valid ds := by
    refine ⟨heads,grounds,?_⟩
    intro d hd a ha mem
    have bad := stratified d hd ⟨a,true⟩
      (List.mem_append_left _ (List.mem_map.mpr ⟨a,by simpa using ha,rfl⟩)) mem
    exact Bool.noConfusion bad.2
  cases recursive with
  | true => exact stratum_correct h (positive stratified e)
  | false =>
    have eval : (Program.run (stratum ds false) e).read = advance ds e := by
      funext k
      rw [Program.run_correct]
      change Program.denote (apps ds ++ posts ds) e k = _
      rw [Program.denote_append]
      rfl
    simp only [eval]
    have start : Agrees ds e e := ⟨fun _ _ => rfl, fun _ => rfl⟩
    have ext := (advance_agrees start).1
    have same {x : Extension} (hx : Extends ds e x) (d : Definition) (hd : d ∈ ds) :
        Follows e (cells e) d ↔ Follows e x d :=
      ⟨entails stratified start.1 hx (by simp) d hd,
       entails stratified hx start.1 (by simp) d hd⟩
    refine ⟨⟨ext,fun d hd => (step h start hd).trans (same ext d hd)⟩,?_,?_⟩
    · intro x sol a ha
      by_cases mem : a ∈ ds.map Definition.head
      · obtain ⟨d,hd,rfl⟩ := List.mem_map.mp mem
        exact (sol.2 d hd).mpr ((same sol.1 d hd).mp ((step h start hd).mp ha))
      · exact (sol.1 a mem).trans ((ext a mem).symm.trans ha)
    · intro d hd r hr
      unfold advance
      rw [Program.untouched, fires h start hd hr]
      · have eq : r.body.eval (cells e) = r.body.eval (cells (advance ds e)) := by
          apply Bool.eq_iff_iff.mpr
          exact ⟨body_mono stratified start.1 ext (by simp) hd hr,
                 body_mono stratified ext start.1 (by simp) hd hr⟩
        simp only [Fires, eq, advance]
      · rw [post_targets]
        simp

theorem fresh_sound [BEq α] [Hashable α] [LawfulBEq α]
    (xs : List α) (seen : Std.HashSet α) (h : freshTargets xs seen = true) :
    xs.Nodup ∧ ∀ x ∈ xs, x ∉ seen := by
  induction xs generalizing seen with
  | nil => simp
  | cons a xs ih =>
    simp only [freshTargets, Bool.and_eq_true, Bool.not_eq_true'] at h
    obtain ⟨nodup,disjoint⟩ := ih _ h.2
    refine ⟨List.nodup_cons.mpr ⟨fun ha => disjoint a ha (by simp),nodup⟩,?_⟩
    intro x hx hx'
    rcases List.mem_cons.mp hx with rfl | mem
    · exact Bool.noConfusion (h.1.symm.trans (Std.HashSet.contains_iff_mem.mpr hx'))
    · exact disjoint x mem (Std.HashSet.mem_insert.mpr (.inr hx'))

/-- Structural information retained when a checked component is
    composed with later stages. -/
theorem checked_structure {recursive : Bool} {code : Circuit}
    (ok : checkedStratum ds recursive = .ok code) :
    code = stratum ds recursive ∧ (ds.map Definition.head).Nodup ∧
    ((ds.flatMap Definition.applications).map Assignment.target).Nodup ∧
    Stratified ds recursive := by
  dsimp only [checkedStratum] at ok
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  rename_i heads apps edges
  cases ok
  refine ⟨rfl,(fresh_sound _ _ heads).1,?_,?_⟩
  · have unique : ((ds.flatMap fun d => d.rules.map Rule.origin).map Wire.ground).Nodup :=
      (fresh_sound _ _ apps).1.map Wire.ground (fun _ _ ne eq => ne (Wire.ground.inj eq))
    simp only [List.map_flatMap, Definition.applications, List.map_map] at unique ⊢
    exact unique
  · intro d hd r hr inside
    have edge := List.all_eq_true.mp (List.all_eq_true.mp edges d hd) r hr
    have mem : (Std.HashSet.ofList (ds.map Definition.head)).contains r.cell = true := by
      simp [inside]
    simpa [mem] using edge

/-- Every circuit accepted at the scheduler's emission point satisfies
    the model and ground equations, for every initial environment. -/
theorem checked_correct {recursive : Bool} {code : Circuit}
    (ok : checkedStratum ds recursive = .ok code) (e : Env) :
    let out := Program.run code e
    Solution ds e (cells out) ∧
    (∀ x, Solution ds e x → Below (cells out) x) ∧
    ∀ d ∈ ds, ∀ r ∈ d.rules,
      out (.ground r.origin) = true ↔ Fires e (cells out) d r := by
  obtain ⟨rfl,heads,grounds,edges⟩ := checked_structure ok
  exact correct heads grounds edges e

end Law.Stratum
