import Law.Layers
import Law.Indexed.Rule
import Law.Indexed.Queue
import Law.Indexed.Lookup

/-! Refinement for a whole stage. The finite product is a specification
    even when the command line's assignment budget would refuse to run it. -/
namespace Law.Indexed
open Law.Rel

def exhaustive : Assignments := fun p f r => do
  return product (← needSome "missing domain" (Order.columns (domain p f) r.vars))

def Complete (assign : Assignments) (p : Program) (f : Frame) : Prop :=
  ∀ r ∈ p.rules, ∀ cs, Order.columns (domain p f) r.vars = some cs →
    assign p f r = .ok (product cs)

theorem exhaustive_complete (p : Program) (f : Frame) : Complete exhaustive p f := by
  intro r _ cs cols
  simp [exhaustive,cols,needSome,Bind.bind,Except.bind,pure,Except.pure]

theorem bind_columns {p : Program} {f : Frame} {label : String} {fixed roles : Names}
    {n : Nat} {cs : Order.Columns} (ok : bindColumns p f label fixed roles n = .ok cs) :
    Order.columns (domain p f) roles = some cs := by
  induction roles generalizing n cs with
  | nil => simp [bindColumns] at ok; cases ok; rfl
  | cons k ks ih =>
    rw [bindColumns,bind_ok] at ok
    obtain ⟨d,hd,ok⟩ := ok
    split at ok
    next xs lookup =>
      dsimp only at ok
      generalize (if fixed.contains k then n else n * xs.length) = size at ok
      split at ok
      · contradiction
      · rw [bind_ok] at ok
        obtain ⟨rest,tail,eq⟩ := ok
        cases eq
        have dom : domain p f k = some xs := by
          unfold Program.domain needSome at hd
          cases h : p.roles.lookup k <;> simp [h] at hd
          subst d; simp [domain,h,lookup]
        have more := ih tail
        unfold Order.columns at *
        rw [List.mapM_cons,more]
        simp [dom]
    · contradiction

def WithinBudget (p : Program) (f : Frame) :=
  ∀ r ∈ p.rules, ∃ xs, Rel.bind p f r = .ok xs

theorem bind_complete {p : Program} {f : Frame} (small : WithinBudget p f) :
    Complete Rel.bind p f := by
  intro r hr cs cols
  obtain ⟨xs,ok⟩ := small r hr
  unfold Rel.bind bindRoles at ok ⊢
  cases h : bindColumns p f r.label [] r.vars 1 with
  | error => simp [h,Except.map] at ok
  | ok ys =>
    have eq := Option.some.inj ((bind_columns h).symm.trans cols)
    cases eq; rfl

def Store.assign (s : Store) (key : Option String) : Assignments := fun p frame r =>
  needSome "index unavailable" (s.select p frame r key)

/-- A successful assignment strategy may omit bindings only when the
    clause produces the same ordered effect on every incoming trace. -/
private def Sound (fast : Assignments) (p : Program) (f : Frame) (ask : Lookup)
    (key : Option String) :=
  ∀ r ∈ p.rules, ∀ envs, fast p f r = .ok envs →
    ∃ cs, Order.columns (domain p f) r.vars = some cs ∧
      ∀ hits, (r.active key).evaluate p f (viewed p f ask) hits envs =
        (r.active key).evaluate p f (viewed p f ask) hits (product cs)

private theorem index_sound {doc : Document policy} {f : Frame} {s : Store}
    (nd : DistinctDomains f) (valid : s.Valid doc.body f) (key : Option String) :
    Sound (s.assign key) doc.body f s.lookup key := by
  intro r hr envs sel
  apply evaluate_selection key nd valid hr
  unfold Store.assign needSome at sel
  split at sel
  next eq => cases sel; exact eq
  · contradiction

private theorem bind_sound (p : Program) (f : Frame) (ask : Lookup) (key : Option String) :
    Sound Rel.bind p f ask key := by
  intro r _ envs sel
  unfold Rel.bind bindRoles at sel
  cases h : bindColumns p f r.label [] r.vars 1 with
  | error => simp [h,Except.map] at sel
  | ok cs =>
    simp [h,Except.map] at sel
    exact ⟨cs,bind_columns h,by subst envs; intro; rfl⟩

private theorem rules_eq {doc : Document policy} {f : Frame} {s : Store} {fast : Assignments}
    {key : Option String} {assign : Assignments} {rs : List Rel.Rule} {start out : Array Hit}
    (sound : Sound fast doc.body f s.lookup key)
    (complete : Complete assign doc.body f) (sub : rs ⊆ doc.body.rules)
    (ok : runRules fast doc.body f (viewed doc.body f s.lookup) key rs start = .ok out) :
    runRules assign doc.body f (viewed doc.body f s.lookup) key rs start = .ok out := by
  unfold runRules at ok ⊢
  induction rs generalizing start with
  | nil => exact ok
  | cons r rs ih =>
    rw [List.foldlM_cons,bind_ok] at ok ⊢
    obtain ⟨hits,one,more⟩ := ok
    rw [bind_ok] at one
    obtain ⟨envs,sel,visit⟩ := one
    have hr := sub (List.mem_cons_self ..)
    obtain ⟨cs,cols,eq⟩ := sound r hr envs sel
    refine ⟨hits,?_,ih (fun _ h => sub (List.mem_cons_of_mem _ h)) more⟩
    rw [bind_ok]
    exact ⟨_,complete _ hr _ cols,(eq start).symm.trans visit⟩

private theorem document_eq {fast : Assignments} {doc : Document policy} {f : Frame} {s : Store}
    {key : Option String} {assign : Assignments} {out : List Hit}
    (sound : Sound fast doc.body f s.lookup key)
    (complete : Complete assign doc.body f)
    (ok : runDeferring key fast doc f s.lookup = .ok out) :
    runDeferring key assign doc f s.lookup = .ok out := by
  unfold runDeferring at ok ⊢
  split at ok
  next rangeOK =>
    rw [ite_eq_left rangeOK]
    cases h : runRules fast doc.body f (viewed doc.body f s.lookup) key doc.body.rules #[] with
    | error => simp [h,Except.map] at ok
    | ok hits =>
      rw [rules_eq (doc := doc) sound complete (fun _ h => h) h]
      rwa [h] at ok
  · contradiction

def Store.stage? (s : Store) (f : Frame) (stage : Layers.Stage .sorts) :
    Option (List Hit) := do
  match stage with
  | .plain doc => (Rel.runWith (s.assign none) doc f s.lookup).toOption
  | .inductiveRule step =>
    Queue.close (← (step.instancesWith (s.assign (some step.premise)) f s.lookup).toOption)

theorem stage_eq {s : Store} {f : Frame} {stage : Layers.Stage .sorts}
    {assign : Assignments} {out : List Hit}
    (nd : DistinctDomains f) (valid : s.Valid stage.document.body f)
    (complete : Complete assign stage.document.body f) (ok : s.stage? f stage = some out) :
    stage.evaluate assign assign f s.lookup = .ok out := by
  cases stage with
  | plain doc =>
    apply document_eq (doc := doc) (index_sound nd valid none) complete
    change (runDeferring none (s.assign none) doc f s.lookup).toOption = some out at ok
    cases h : runDeferring none (s.assign none) doc f s.lookup <;>
      simp [h,Except.toOption] at ok
    rw [ok]
  | inductiveRule step =>
    cases h : step.instancesWith (s.assign (some step.premise)) f s.lookup with
    | error => simp [Store.stage?,h,Except.toOption] at ok
    | ok rules =>
      simp only [Store.stage?,h,Except.toOption,Bind.bind,Option.bind] at ok
      have eq : step.instancesWith assign f s.lookup = .ok rules := by
        unfold Induction.Step.instancesWith at h ⊢
        rw [bind_ok] at h ⊢
        obtain ⟨hits,run,rest⟩ := h
        exact ⟨hits,document_eq (doc := step.doc) (index_sound nd valid _) complete run,rest⟩
      rw [Queue.close_eq ok,Layers.Stage.evaluate,eq]
      rfl

/-- Successful fallback itself certifies that every enumerated product fit.
    Other stages need no resource bound. -/
theorem replay_eq {s : Store} {f : Frame} {stage : Layers.Stage .sorts}
    {assign : Assignments} {out : List Hit}
    (complete : Complete assign stage.document.body f)
    (ok : stage.evaluate Rel.bind Rel.bind f s.lookup = .ok out) :
    stage.evaluate assign assign f s.lookup = .ok out := by
  cases stage with
  | plain doc => exact document_eq (doc := doc) (key := none) (bind_sound _ _ _ _) complete ok
  | inductiveRule step =>
    unfold Layers.Stage.evaluate at ok ⊢
    unfold Induction.Step.instancesWith at ok ⊢
    dsimp only at ok ⊢
    cases h : runDeferring (some step.premise) Rel.bind step.doc f s.lookup with
    | error => simp [h,Bind.bind,Except.bind,Except.map] at ok
    | ok hits =>
      rw [document_eq (doc := step.doc) (bind_sound _ _ _ _) complete h]
      rwa [h] at ok

end Law.Indexed
