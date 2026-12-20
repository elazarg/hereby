import Law.Alternatives

/-! A scope replays a whole slice once per setting. A private register
    is indexed by the scope number, the setting and the original wire.
    Different settings must coexist until the final quantifier is read. -/
namespace Law.Alternatives

open Decision

private theorem subset {on xs : List Parameter} (h : on ∈ settings xs) : on ⊆ xs := by
  induction xs generalizing on with
  | nil => simp [settings] at h; simp [h]
  | cons x xs ih =>
    simp only [settings,List.mem_append,List.mem_map] at h
    rcases h with h | ⟨bs,h,rfl⟩
    · exact (ih h).trans (List.subset_cons_of_subset x (by simp))
    · exact List.cons_subset_cons _ (ih h)

private theorem unique {xs : List Parameter} (h : xs.Nodup) : (settings xs).Nodup := by
  induction xs with
  | nil => simp [settings]
  | cons x xs ih =>
    obtain ⟨fresh,distinct⟩ := List.nodup_cons.mp h
    rw [settings,List.nodup_append]
    refine ⟨ih distinct,(ih distinct).map _ (by simp),?_⟩
    rintro a ha b hb rfl
    obtain ⟨bs,_,rfl⟩ := List.mem_map.mp hb
    exact fresh (subset ha (by simp))

variable {scope : Nat} {hidden on : List Parameter} {steps : Circuit}
    {worlds : List (List Parameter)}

private abbrev copies (scope : Nat) (hidden : List Parameter) (steps : Circuit)
    (worlds : List (List Parameter)) := worlds.flatMap fun bs => replay scope hidden bs steps

private theorem batch_list (scope : Nat) (hidden : List Parameter) (steps : Circuit)
    (worlds : List (List Parameter)) (code : Array (Assignment Wire)) :
    (batch scope hidden steps worlds code).toList = code.toList ++ copies scope hidden steps worlds := by
  induction worlds generalizing code with
  | nil => simp [batch,copies]
  | cons bs worlds ih =>
    rw [show batch scope hidden steps (bs :: worlds) code =
      batch scope hidden steps worlds (code ++ (replay scope hidden bs steps).toArray) from rfl,ih]
    simp [copies]

private theorem untouched (steps : Circuit) (u : Wire → Bool) (k : Wire)
    (apart : ∀ bs ∈ worlds, ∀ src, k ≠ .copy scope bs src) :
    Program.denote (copies scope hidden steps worlds) u k = u k := by
  apply Program.untouched
  intro h
  obtain ⟨s,hs,rfl⟩ := List.mem_map.mp h
  obtain ⟨bs,hb,hs⟩ := List.mem_flatMap.mp hs
  obtain ⟨s,_,rfl⟩ := List.mem_map.mp hs
  exact apart bs hb _ rfl

private theorem other (steps : Circuit) (u : Wire → Bool) (apart : on ∉ worlds) :
    view scope hidden on (Program.denote (copies scope hidden steps worlds) u) =
    view scope hidden on u := by
  have p (x) : Program.denote (copies scope hidden steps worlds) u (.param x) = u (.param x) :=
    untouched _ _ _ (by simp)
  have k (a) : Program.denote (copies scope hidden steps worlds) u (.copy scope on a) =
      u (.copy scope on a) := by
    apply untouched
    intro bs hb src eq
    exact apart ((Wire.copy.inj eq).2.1.symm ▸ hb)
  funext a
  cases a <;> simp [view,read,Expr.eval,k]
  split <;> simp [Expr.eval,p]

private theorem each (u : Wire → Bool)
    (constant : ∀ s ∈ steps, ∀ p, s.target ≠ .param p)
    (distinct : worlds.Nodup) (mem : on ∈ worlds) :
    view scope hidden on (Program.denote (copies scope hidden steps worlds) u) =
      Program.denote steps (view scope hidden on u) := by
  induction worlds generalizing u with
  | nil => contradiction
  | cons bs worlds ih =>
    obtain ⟨fresh,distinct⟩ := List.nodup_cons.mp distinct
    rw [show copies scope hidden steps (bs :: worlds) =
      replay scope hidden bs steps ++ copies scope hidden steps worlds from rfl,Program.denote_append]
    rcases List.mem_cons.mp mem with rfl | mem
    · rw [other _ _ fresh,replay_correct _ _ _ _ constant]
    · have apart : on ∉ [bs] := by simp; exact fun h => fresh (h ▸ mem)
      have eq := other (scope := scope) (hidden := hidden) steps u apart
      simp [copies] at eq
      rw [ih _ distinct mem,eq]

private theorem slice_mem {ports : List Wire} {s : Assignment Wire}
    (mem : s ∈ (Program.slice steps ports).steps) : s ∈ steps := by
  induction steps with
  | nil => contradiction
  | cons a rest ih =>
    change s ∈ (Program.retain a (Program.slice rest ports)).steps at mem
    unfold Program.retain at mem
    split at mem
    · exact List.mem_cons.mpr ((List.mem_cons.mp mem).imp_right ih)
    · exact List.mem_cons_of_mem _ (ih mem)

/-- Conditions required of the actual program prefix at a replay site. -/
structure Available (code : Array (Assignment Wire)) : Prop where
  parameters : ∀ s ∈ code.toList, ∀ p, s.target ≠ .param p
  fresh : ∀ s ∈ code.toList, ∀ on k, s.target ≠ .copy code.size on k

def state (steps : Circuit) (w : Parameter → Bool) : Wire → Bool :=
  (Program.run steps (fun k => (Model.input k).eval w)).read

variable {code : Array (Assignment Wire)}

private theorem parameter (safe : Available code) (w : Parameter → Bool) (p : Parameter) :
    state code.toList w (.param p) = w p := by
  rw [state, Program.run_correct, Program.untouched]
  · rfl
  intro h
  obtain ⟨s,hs,eq⟩ := List.mem_map.mp h
  exact safe.parameters _ hs _ eq

private theorem initial (safe : Available code) (hidden on : List Parameter) (w : Parameter → Bool) :
    view code.size hidden on (state code.toList w) =
      fun k => (Model.input k).eval (overlay hidden on.contains w) := by
  have params := parameter safe w
  have copies (k) : state code.toList w (.copy code.size on k) = false := by
    rw [state, Program.run_correct, Program.untouched]
    · rfl
    intro h
    obtain ⟨s,hs,eq⟩ := List.mem_map.mp h
    exact safe.fresh _ hs _ _ eq
  funext k
  cases k <;> simp [view,read,Expr.eval,Model.input,copies,overlay]
  split <;> simp_all [Expr.eval]

/-- The whole emitted batch leaves all original ports available.
    Reading any demanded port in any private copy gives the answer
    from a fresh run on the full prefix in the corresponding world. -/
theorem batch_correct (safe : Available code) (distinct : hidden.Nodup)
    (ports : List Wire) (w : Parameter → Bool) :
    let part := Program.slice code.toList ports
    let out := state (batch code.size hidden part.steps (settings hidden) code).toList w
    (∀ k, (∀ bs src, k ≠ .copy code.size bs src) → out k = state code.toList w k) ∧
      ∀ bs ∈ settings hidden, ∀ k ∈ ports,
        view code.size hidden bs out k = state code.toList (overlay hidden bs.contains w) k := by
  intro part out
  have run : out = Program.denote (copies code.size hidden part.steps (settings hidden))
      (state code.toList w) := by
    funext k
    simp only [out,state,batch_list,Program.run_correct,Program.denote_append]
    congr 1
    exact (funext (Program.run_correct _ _)).symm
  rw [run]
  refine ⟨fun k hk => untouched _ _ k (fun bs _ => hk bs),?_⟩
  intro bs hb k hk
  rw [each _ (fun s hs => safe.parameters s (slice_mem hs)) (unique distinct) hb,initial safe]
  have eq := Program.slice_correct code.toList ports
    (fun t => (Model.input t).eval (overlay hidden bs.contains w)) _ (fun _ _ => rfl) k hk
  rw [Program.run_correct] at eq
  exact eq

/-- The value written by the expanded replay branch of a gate. Admission
    and report matching are evaluated in each alternative. The left
    reports refer to the original run. This includes empty matches. -/
theorem reduce_correct (safe : Available code) (distinct : hidden.Nodup)
    (all : Bool) (allowed : Expr Parameter) (q : Expr Wire) (reports : List (Wire × Wire))
    (publicLeft : ∀ pair ∈ reports, ∀ bs k, pair.1 ≠ .copy code.size bs k)
    (w : Parameter → Bool) :
    let part := Program.slice code.toList (q.vars ++ reports.map Prod.snd)
    let out := state (batch code.size hidden part.steps (settings hidden) code).toList w
    let current := reports.map fun pair => state code.toList w pair.1
    let matching := fun v => allowed.eval v = true ∧
      reports.map (fun pair => state code.toList v pair.2) = current
    let holds := fun v => q.eval (state code.toList v) = true
    (reduce code.size all hidden allowed q reports).eval out = true ↔
      if all then ∀ v, let alt := overlay hidden v w
                       matching alt → holds alt
      else ∃ v, let alt := overlay hidden v w
                matching alt ∧ holds alt := by
  intro part out current matching holds
  obtain ⟨same,copy⟩ := batch_correct safe distinct (q.vars ++ reports.map Prod.snd) w
  have params : (fun p => out (.param p)) = w :=
    funext fun p => (same (.param p) (by simp)).trans (parameter safe w p)
  have original : reports.map (fun pair => out pair.1) = current :=
    List.map_congr_left fun pair hp => same _ (publicLeft _ hp)
  let answer := fun v => q.eval (state code.toList v)
  let signal := fun v => reports.map fun pair => state code.toList v pair.2
  have ok (bs) (hb : bs ∈ settings hidden) : q.eval (view code.size hidden bs out) =
      answer (overlay hidden bs.contains (fun p => out (.param p))) := by
    rw [params]
    exact q.eval_congr fun k hk => copy bs hb k (List.mem_append_left _ hk)
  have obs (bs) (hb : bs ∈ settings hidden) :
      reports.map (fun pair => view code.size hidden bs out pair.2) =
      signal (overlay hidden bs.contains (fun p => out (.param p))) := by
    rw [params]
    exact List.map_congr_left fun pair hp => copy bs hb _ (List.mem_append_right _
      (List.mem_map_of_mem hp))
  cases all
  · rw [existential _ _ _ _ _ _ answer signal ok obs,params,original]
    rfl
  · rw [universal _ _ _ _ _ _ answer signal ok obs,params,original]
    simp only [matching,holds,answer,signal, ↓reduceIte, and_imp]

end Law.Alternatives
