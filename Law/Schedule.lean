import Law.Stratum

/-!
Ordinary schedules. The checker takes the grounded definition index and
the roots as inputs. The graph algorithm supplies only component names
and recursion bits. The execution theorem applies to every proposal the
checker accepts, independently of that algorithm.
-/
namespace Law.Schedule

open Stratum

abbrev Layers := List (List Definition)
abbrev Index := Std.HashMap Atom Definition

variable {source : Index} {roots : List Atom} {seen : Std.HashSet Atom}
  {ds : List Definition} {stages : List Stage} {layers : Layers} {code : Circuit}

def FromIndex (source : Index) (ds : List Definition) : Prop :=
  ∀ d ∈ ds, source[d.head]? = some d ∧ ∀ r ∈ d.rules, r.origin.head = d.head

private theorem resolve {names : List Atom} (ok : names.mapM (member source) = some ds) :
    ds.map Definition.head = names ∧ FromIndex source ds := by
  induction names generalizing ds with
  | nil => simp at ok; simp [ok, FromIndex]
  | cons a names ih =>
    rw [List.mapM_cons] at ok
    cases hd : member source a <;> rw [hd] at ok <;> try contradiction
    cases hr : names.mapM (member source) <;> rw [hr] at ok <;> try contradiction
    rename_i d rest
    change some (d :: rest) = some ds at ok
    cases ok
    simp only [member, Option.filter_eq_some_iff, Bool.and_eq_true, beq_iff_eq,
      List.all_eq_true] at hd
    obtain ⟨rfl, indexed⟩ := ih hr
    obtain ⟨lookup,rfl,owner⟩ := hd
    simpa [FromIndex,lookup] using And.intro owner indexed

/-- The structural certificate keeps the dependency order visible.
    Each member comes from the index, and every edge outside the
    component points to a previously supplied cell. -/
inductive Chain (source : Index) (roots : List Atom) :
    Std.HashSet Atom → List Stage → Layers → Circuit → Prop where
  | done {seen : Std.HashSet Atom} (covered : ∀ a ∈ roots, a ∈ seen) : Chain source roots seen [] [] []
  | more {seen : Std.HashSet Atom} {ds : List Definition}
      {stages : List Stage} {layers : Layers} {code : Circuit} {loop : Bool} {part : Circuit}
      (fresh : ∀ a ∈ ds.map Definition.head, a ∉ seen)
      (indexed : FromIndex source ds)
      (ready : ∀ d ∈ ds, ∀ r ∈ d.deps, r.cell ∈ seen ∨ r.cell ∈ ds.map Definition.head)
      (ok : checkedStratum ds loop = .ok part)
      (rest : Chain source roots (seen.insertMany (ds.map Definition.head)) stages layers code) :
      Chain source roots seen (.writes part :: stages) (ds :: layers) (part ++ code)

private theorem no_gate (names : List Atom) : gate ∅ names = none := by
  match names with
  | [] | _ :: _ :: _ => rfl
  | [a] => simp [gate]

private theorem emitted {plan : Plan} {acc : List Stage}
    (ok : emit source ∅ roots seen plan acc = .ok stages) :
    ∃ tail layers code, stages = acc.reverse ++ tail ∧ Chain source roots seen tail layers code := by
  induction plan generalizing seen acc with
  | nil =>
    simp only [emit] at ok
    split at ok <;> try contradiction
    rename_i covered
    cases ok
    exact ⟨[],[],[],by simp,.done (by simpa [List.all_eq_true] using covered)⟩
  | cons pair plan ih =>
    obtain ⟨names,loop⟩ := pair
    simp only [emit] at ok
    split at ok <;> try contradiction
    rename_i fresh
    simp only [stage,no_gate] at ok
    split at ok <;> try contradiction
    rename_i step emitted
    split at emitted <;> try contradiction
    rename_i ds members
    split at emitted <;> try contradiction
    rename_i ready
    split at emitted <;> try contradiction
    rename_i part checked
    cases emitted
    obtain ⟨tail,layers,rest,eq,h⟩ := ih ok
    obtain ⟨rfl,indexed⟩ := resolve members
    refine ⟨.writes part :: tail,ds :: layers,part ++ rest,by simpa using eq,
      .more ?_ indexed ?_ checked h⟩
    · simp [List.any_eq_true] at fresh
      simpa using fresh.2
    · simpa [List.all_eq_true,Std.HashSet.mem_insertMany_list] using ready

theorem Chain.covers (h : Chain source roots seen stages layers code) :
    ∀ a ∈ roots, a ∈ seen ∨ ∃ d ∈ layers.flatten, d.head = a ∧ source[a]? = some d := by
  induction h with
  | done covered => exact fun a ha => .inl (covered a ha)
  | more fresh indexed ready ok rest ih =>
    intro a ha
    rcases ih a ha with prior | ⟨d,hd,eq,h⟩
    · rcases Std.HashSet.mem_insertMany_list.mp prior with old | new
      · exact .inl old
      obtain ⟨d,hd,rfl⟩ := List.mem_map.mp (List.contains_iff_mem.mp new)
      exact .inr ⟨d,List.mem_append_left _ hd,rfl,(indexed d hd).1⟩
    · exact .inr ⟨d,List.mem_append_right _ hd,eq,h⟩

theorem Chain.unique (h : Chain source roots seen stages layers code) :
    (layers.flatten.map Definition.head).Nodup ∧
    ∀ a ∈ layers.flatten.map Definition.head, a ∉ seen := by
  induction h with
  | done => simp
  | more fresh indexed ready ok rest ih =>
    simp only [List.flatten_cons, List.map_append, List.nodup_append]
    refine ⟨⟨(checked_structure ok).2.1,ih.1,?_⟩,?_⟩
    · rintro a ha b hb rfl
      exact ih.2 a hb (Std.HashSet.mem_insertMany_list.mpr (.inr (List.contains_iff_mem.mpr ha)))
    · intro a ha prev
      rcases List.mem_append.mp ha with here | later
      · exact fresh a here prev
      · exact ih.2 a later (Std.HashSet.mem_insertMany_list.mpr (.inl prev))

private def owner : Wire → Option Atom
  | .cell a => some a
  | .ground g => some g.head
  | _ => none

private def Preserves (seen : Std.HashSet Atom) (e out : Env) : Prop :=
  ∀ k, (∀ a ∈ owner k, a ∈ seen) → out k = e k

private theorem protected_writes (code : Circuit) (e : Env)
    (writes : ∀ s ∈ code, ∃ a ∉ seen, owner s.target = some a) :
    Preserves seen e (Program.denote code e) := by
  intro k hk
  apply Program.untouched
  intro mem
  obtain ⟨s,hs,rfl⟩ := List.mem_map.mp mem
  obtain ⟨a,ha,eq⟩ := writes s hs
  exact ha (hk a eq)

private theorem retained {loop : Bool} (e : Env)
    (fresh : ∀ a ∈ ds.map Definition.head, a ∉ seen)
    (indexed : FromIndex source ds) (ok : checkedStratum ds loop = .ok code) :
    Preserves seen e (Program.denote code e) := by
  obtain ⟨rfl,_,_,_⟩ := checked_structure ok
  let apps := ds.flatMap Definition.applications
  let step := apps ++ ds.map Definition.publish
  let safe (s : Assignment Wire) := ∃ a ∉ seen, owner s.target = some a
  have first (s) (hs : s ∈ apps) : safe s := by
    obtain ⟨d,hd,h⟩ := List.mem_flatMap.mp hs
    obtain ⟨r,hr,rfl⟩ := List.mem_map.mp h
    exact ⟨d.head,fresh _ (List.mem_map_of_mem hd),congrArg some ((indexed _ hd).2 r hr)⟩
  have both (s) (hs : s ∈ step) : safe s := by
    rcases List.mem_append.mp hs with a | b
    · exact first _ a
    obtain ⟨d,hd,rfl⟩ := List.mem_map.mp b
    exact ⟨d.head,fresh _ (List.mem_map_of_mem hd),rfl⟩
  apply protected_writes
  cases loop with
  | false => exact both
  | true =>
    intro s hs
    simp only [stratum, ↓reduceIte, List.mem_append] at hs
    rcases hs with ((clear | rounds) | finish)
    · obtain ⟨d,hd,rfl⟩ := List.mem_map.mp clear
      exact ⟨d.head,fresh _ (List.mem_map_of_mem hd),rfl⟩
    · obtain ⟨block,hb,hs⟩ := List.mem_flatten.mp rounds
      obtain ⟨_,rfl⟩ := List.mem_replicate.mp hb
      exact both _ hs
    · exact first _ finish

private theorem edge (q : Expr Atom) (strict : Bool) (a : Atom) (ha : a ∈ q.vars) :
    ∃ r ∈ reads strict q, r.cell = a := by
  induction q generalizing strict with
  | lit => simp [Expr.vars] at ha
  | var => simpa [reads] using (show _ = _ from (List.mem_singleton.mp ha).symm)
  | neg q ih => exact ih true ha
  | group op n f ih =>
    obtain ⟨terms,ht,ha⟩ := List.mem_flatten.mp ha
    obtain ⟨i,rfl⟩ := List.mem_ofFn.mp ht
    obtain ⟨r,hr,eq⟩ := ih i (op.strictBelow strict) ha
    exact ⟨r,List.mem_flatten.mpr ⟨_,List.mem_ofFn.mpr ⟨i,rfl⟩,hr⟩,eq⟩

/-- The solution, its leastness and its direct grounds are stated against
    the final state. In particular, all earlier components must remain
    valid after every later write. -/
def Settled (ds : List Definition) (out : Env) : Prop :=
  Solution ds out (cells out) ∧ (∀ x, Solution ds out x → Below (cells out) x) ∧
    ∀ d ∈ ds, ∀ r ∈ d.rules, out (.ground r.origin) = true ↔ Fires out (cells out) d r

private theorem transfer {loop : Bool} {e out : Env}
    (ready : ∀ d ∈ ds, ∀ r ∈ d.deps, r.cell ∈ seen ∨ r.cell ∈ ds.map Definition.head)
    (ordered : Stratified ds loop) (prior : Preserves seen e out)
    {u v : Extension} (left : Extends ds e u) (right : Extends ds out v)
    (localEq : ∀ a ∈ ds.map Definition.head, u a = v a) (d : Definition) (hd : d ∈ ds) :
    (Follows e u d ↔ Follows out v d) ∧
      ∀ r ∈ d.rules, Fires e u d r ↔ Fires out v d r := by
  have params (p : Parameter) : out (.param p) = e (.param p) :=
    prior _ (by simp [owner])
  have guard (a : Atom) (ha : a ∈ d.coverage) : cells out a = cells e a := by
    have read : (⟨a,true⟩ : Read) ∈ d.deps :=
      List.mem_append_left _ (List.mem_map.mpr ⟨a,by simpa using ha,rfl⟩)
    have outside : a ∉ ds.map Definition.head :=
      fun key => Bool.noConfusion (ordered _ hd _ read key).2
    have old : a ∈ seen := (ready _ hd _ read).resolve_right outside
    exact prior _ (by simp [owner,old])
  have supports (r : Rule) (hr : r ∈ d.rules) : Fires e u d r ↔ Fires out v d r := by
    have body : r.body.eval u = r.body.eval v := by
      apply Expr.eval_congr
      intro a ha
      by_cases key : a ∈ ds.map Definition.head
      · exact localEq a key
      obtain ⟨read,h,rfl⟩ := edge _ false a ha
      have old : read.cell ∈ seen := (ready _ hd read
        (List.mem_append_right _ (List.mem_flatMap.mpr ⟨r,hr,h⟩))).resolve_right key
      rw [left _ key,right _ key]
      exact (prior _ (by simp [owner,old])).symm
    simp only [Fires,params,body]
    exact and_congr_right fun _ => and_congr_right fun _ =>
      forall_congr' fun a => forall_congr' fun ha => by rw [guard _ ha]
  refine ⟨or_congr (exists_congr fun r => and_congr_right (supports r)) ?_,supports⟩
  exact exists_congr fun a => and_congr_right fun ha => by rw [guard _ ha,params]

private theorem settled {loop : Bool} {e out : Env}
    (indexed : FromIndex source ds)
    (ready : ∀ d ∈ ds, ∀ r ∈ d.deps, r.cell ∈ seen ∨ r.cell ∈ ds.map Definition.head)
    (ok : checkedStratum ds loop = .ok code)
    (prior : Preserves seen e out)
    (later : Preserves (seen.insertMany (ds.map Definition.head)) (Program.denote code e) out) :
    Settled ds out := by
  let mid := Program.denote code e
  have run : (Program.run code e).read = mid := funext (Program.run_correct _ _)
  have localEq (a) (ha : a ∈ ds.map Definition.head) : cells mid a = cells out a :=
    (later (.cell a) (by
      simp only [owner, Option.mem_def, Option.some.injEq, forall_eq']
      exact Std.HashSet.mem_insertMany_list.mpr (.inr (List.contains_iff_mem.mpr ha)))).symm
  have component := checked_correct ok e
  simp only [run] at component
  obtain ⟨sol,least,grounds⟩ := component
  have preserve := transfer ready (checked_structure ok).2.2.2 prior sol.1
    (show Extends ds out (cells out) from fun _ _ => rfl) localEq
  refine ⟨⟨fun _ _ => rfl,?_⟩,?_,?_⟩
  · intro d hd
    rw [← localEq _ (List.mem_map_of_mem hd)]
    exact (sol.2 d hd).trans (preserve d hd).1
  · intro x hx
    let reset : Extension := fun a => if a ∈ ds.map Definition.head then x a else cells e a
    have fixed : Extends ds e reset := fun _ ha => ite_eq_right ha
    have here (a) (ha : a ∈ ds.map Definition.head) : reset a = x a := ite_eq_left ha
    have solution : Solution ds e reset := by
      refine ⟨fixed,?_⟩
      intro d hd
      rw [here _ (List.mem_map_of_mem hd)]
      exact (hx.2 d hd).trans
        (transfer ready (checked_structure ok).2.2.2 prior fixed hx.1 here d hd).1.symm
    intro a ha
    by_cases key : a ∈ ds.map Definition.head
    · exact (here a key).symm.trans (least reset solution a ((localEq a key).trans ha))
    · exact (hx.1 a key).trans ha
  · intro d hd r hr
    have held : out (.ground r.origin) = mid (.ground r.origin) := by
      apply later
      simp [owner,(indexed _ hd).2 r hr,Std.HashSet.mem_insertMany_list]
      exact .inr ⟨d,hd,rfl⟩
    rw [held]
    exact (grounds d hd r hr).trans ((preserve d hd).2 r hr)

private theorem Chain.run (h : Chain source roots seen stages layers code) (e : Env) :
    let out := Program.denote code e
    Preserves seen e out ∧ ∀ ds ∈ layers, Settled ds out := by
  induction h generalizing e with
  | done => exact ⟨fun _ _ => rfl,by simp⟩
  | @more seen ds stages layers steps loop part fresh indexed ready ok rest ih =>
    simp only [Program.denote_append]
    obtain ⟨later,tail⟩ := ih (Program.denote part e)
    have prior : Preserves seen e (Program.denote steps (Program.denote part e)) := by
      intro k hk
      exact (later k fun a ha => Std.HashSet.mem_insertMany_list.mpr (.inl (hk a ha))).trans
        (retained e fresh indexed ok k hk)
    refine ⟨prior,?_⟩
    intro block hb
    rcases List.mem_cons.mp hb with rfl | mem
    · exact settled indexed ready ok prior later
    · exact tail block mem

private theorem Chain.emits (h : Chain source roots seen stages layers code)
    (allowed : Expr Parameter) (limits : Expansion.Limits) (acc : Expansion.Buffer) :
    ∃ out, stages.foldlM (Stage.emit allowed limits) acc = .ok out ∧ out.code = acc.code ++ code.toArray := by
  induction h generalizing acc with
  | done => exact ⟨acc,rfl,by simp⟩
  | more _ _ _ _ _ ih =>
    obtain ⟨out,run,eq⟩ := ih (acc.append _)
    refine ⟨out,run,?_⟩
    rw [eq,← List.append_toArray,← Array.append_assoc]
    rfl

variable {facts : List (Atom × Expr Parameter)}

private theorem load (unique : (facts.map Prod.fst).Nodup) (e : Env) :
    let out := Program.denote (inputs facts) e
    (∀ p, out (.param p) = e (.param p)) ∧
    (∀ a ∉ facts.map Prod.fst, cells out a = cells e a) ∧
    ∀ a q, (a,q) ∈ facts → cells out a = q.eval (fun p => e (.param p)) := by
  induction facts generalizing e with
  | nil => simp [inputs,Program.denote]
  | cons pair rest ih =>
    obtain ⟨a,q⟩ := pair
    obtain ⟨fresh,unique⟩ := List.nodup_cons.mp unique
    let mid := fun k => if k = Wire.cell a then q.eval (fun p => e (.param p)) else e k
    have eq : Program.denote (inputs ((a,q) :: rest)) e = Program.denote (inputs rest) mid := by
      simp [inputs,Program.denote,mid,Expr.eval_subst,Expr.eval]
    rw [eq]
    obtain ⟨params,other,set⟩ := ih unique mid
    refine ⟨fun p => (params p).trans (by simp [mid]),?_,?_⟩
    · intro b hb
      simp only [List.map_cons,List.mem_cons,not_or] at hb
      rw [other _ hb.2]
      simp [cells,mid,hb.1]
    · intro b r mem
      rcases List.mem_cons.mp mem with h | h
      · cases h
        rw [other _ fresh]
        simp [cells,mid]
      · rw [set b r h]
        simp [mid]

/-- For a requested derived cell, the verdict and every ground use the
    definition supplied under that key. Inputs and switches retain the
    selected world's values. -/
structure Realizes (source : Index) (facts : List (Atom × Expr Parameter))
    (roots : List Atom) (layers : Layers) (w : Parameter → Bool) (out : Env) : Prop where
  parameters : ∀ p, out (.param p) = w p
  inputs : ∀ a q, (a,q) ∈ facts → cells out a = q.eval w
  components : ∀ ds ∈ layers, Settled ds out
  results : ∀ a ∈ roots, ∀ d, source[a]? = some d →
    (cells out a = true ↔ Follows out (cells out) d) ∧
      ∀ r ∈ d.rules, out (.ground r.origin) = true ↔ Fires out (cells out) d r

private theorem realizes (h : Chain source roots (.ofList (facts.map Prod.fst)) stages layers code)
    (unique : (facts.map Prod.fst).Nodup) (disjoint : ∀ a ∈ facts.map Prod.fst, a ∉ source)
    (w : Parameter → Bool) :
    Realizes source facts roots layers w
      (Program.run (inputs facts ++ code) (fun k => (Model.input k).eval w)) := by
  let e := fun k => (Model.input k).eval w
  let start := Program.denote (inputs facts) e
  let out := Program.denote code start
  have run : (Program.run (inputs facts ++ code) e).read = out := by
    funext k
    rw [Program.run_correct,Program.denote_append]
  rw [run]
  obtain ⟨params,_,assigned⟩ := load unique e
  obtain ⟨preserved,done⟩ := h.run start
  refine ⟨fun p => (preserved (.param p) (by simp [owner])).trans (params p),?_,done,?_⟩
  · intro a q ha
    have mem : a ∈ facts.map Prod.fst := List.mem_map.mpr ⟨(a,q),ha,rfl⟩
    have known : a ∈ Std.HashSet.ofList (facts.map Prod.fst) :=
      Std.HashSet.mem_ofList.mpr (List.contains_iff_mem.mpr mem)
    exact (preserved (.cell a) (by simpa [owner] using known)).trans (assigned a q ha)
  · intro a ha d hd
    rcases h.covers a ha with input | ⟨b,hb,rfl,eq⟩
    · have old := List.contains_iff_mem.mp (Std.HashSet.mem_ofList.mp input)
      rw [Std.HashMap.getElem?_eq_none (disjoint a old)] at hd
      contradiction
    · obtain rfl := Option.some.inj (hd.symm.trans eq)
      obtain ⟨ds,hs,mem⟩ := List.mem_flatten.mp hb
      exact ⟨(done _ hs).1.2 _ mem,(done _ hs).2.2 _ mem⟩

/-- A successful ordinary emission expands to a model whose execution
    solves each component of the settled index in order. The theorem is
    pointwise in the world, including arbitrary provision switches and
    fixed-input edits. It does not assume that the metadata selected by
    a caller names the right roots or describes the right domain. -/
theorem check_correct {plan : Plan} (ok : check source ∅ facts roots plan = .ok stages)
    (outputs : List Atom) (grounds : List Ground) (allowed : Expr Parameter)
    (provisions : List String) :
    ∃ tail layers code,
      stages = .writes (inputs facts) :: tail ∧
      Chain source roots (.ofList (facts.map Prod.fst)) tail layers code ∧
      let model : Model := ⟨inputs facts ++ code,outputs,grounds,allowed,provisions⟩
      (Schedule.mk stages outputs grounds allowed provisions).expand = .ok model ∧
      ∀ w, Realizes source facts roots layers w (model.run w) := by
  simp only [check] at ok
  split at ok <;> try contradiction
  rename_i valid
  obtain ⟨tail,layers,code,rfl,h⟩ := emitted ok
  simp only [Bool.and_eq_true] at valid
  obtain ⟨fresh,disjoint⟩ := valid
  refine ⟨tail,layers,code,rfl,h,?_,realizes h (fresh_sound _ _ fresh).1 ?_⟩
  · simp only [expand,Evaluation.text,expandChecked,expandWith,List.reverse_singleton,List.singleton_append,List.foldlM_cons]
    obtain ⟨out,run,eq⟩ := h.emits allowed {} (Expansion.Buffer.append {} (inputs facts).toArray)
    simp only [Stage.emit,pure_bind,run]
    simp [Bind.bind,Except.bind,eq,Expansion.Buffer.append]
    rfl
  · simpa [List.all_eq_true] using disjoint

end Law.Schedule
