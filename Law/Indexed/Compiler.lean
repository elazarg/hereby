import Law.Indexed.Execution

/-! Every stage compiled from one program keeps its input signatures as
    a prefix. Extra columns from prior results and the private recursive
    relation cannot reinterpret an earlier signed cell. -/
namespace Law.Indexed
open Law.Rel

def original : Layers.Stage .sorts → Program
  | .plain doc => doc.body
  | .inductiveRule step => {step.doc.body with inputs := step.doc.body.inputs.dropLast}

def Compatible (p : Program) (stages : Stages) :=
  ∀ st ∈ stages, st.document.body.roles = p.roles ∧ p.inputs <+: st.document.body.inputs

private theorem published {p : Program} {doc : Document policy}
    (ok : Rel.publish policy p = .ok doc) : doc.body = p := by
  unfold Rel.publish at ok
  split at ok
  · contradiction
  · split at ok
    · contradiction
    · split at ok
      · cases ok; rfl
      · contradiction

private theorem recursive {p : Program} {out : Atom} {step : Induction.Step .sorts}
    (ok : Induction.check .sorts p out = .ok step) :
    step.doc.body.roles = p.roles ∧ ∃ a, step.doc.body.inputs = p.inputs ++ [a] := by
  unfold Induction.check at ok
  dsimp only at ok
  simp only [bind_ok] at ok
  obtain ⟨key,_,doc,read,eq⟩ := ok
  cases eq
  dsimp only
  rw [published read]
  exact ⟨rfl,_,rfl⟩

private theorem built {p : Program} {steps : Bool} {inputs outputs : List Atom}
    {stages : Stages} (ok : Layers.buildStages .sorts p steps inputs outputs = .ok stages) :
    (∀ st ∈ stages, st.document.body.roles = p.roles ∧ inputs <+: st.document.body.inputs) ∧
    ∀ st, stages.head? = some st → (original st).roles = p.roles ∧ (original st).inputs = inputs := by
  induction outputs generalizing stages inputs with
  | nil => simp [Layers.buildStages] at ok; cases ok; simp
  | cons out rest ih =>
    rw [Layers.buildStages] at ok
    dsimp only at ok
    split at ok
    · contradiction
    · simp only [bind_ok] at ok
      obtain ⟨stage,one,tail,more,eq⟩ := ok
      cases eq
      have properties : stage.document.body.roles = p.roles ∧ inputs <+: stage.document.body.inputs ∧
          (original stage).roles = p.roles ∧ (original stage).inputs = inputs := by
        unfold Layers.compileStage at one
        split at one
        · cases h : Induction.check .sorts
              {p with inputs, outputs := [out],rules := p.rules.filter (·.result.name == out.name)}
              out <;> simp [h,Except.map] at one
          subst stage
          obtain ⟨roles,a,slots⟩ := recursive h
          simp [Layers.Stage.document,original,roles,slots]
        · cases h : Rel.publish .sorts
              {p with inputs,outputs := [out],rules := p.rules.filter (·.result.name == out.name)}
              <;> simp [h,Except.map] at one
          subst stage
          simp [Layers.Stage.document,original,published h]
      constructor
      · intro st hs
        rcases List.mem_cons.mp hs with rfl|hs
        · exact ⟨properties.1,properties.2.1⟩
        obtain ⟨roles,extra,eq⟩ := (ih more).1 st hs
        exact ⟨roles,[out] ++ extra,by simpa using eq⟩
      · simpa using properties.2.2

theorem checked {p : Program} {steps : Bool} {plan : Layers.Checked .sorts}
    (ok : Layers.check .sorts p steps = .ok plan) :
    Compatible p plan.stages ∧ ∀ st, plan.stages.head? = some st →
      (original st).roles = p.roles ∧ (original st).inputs = p.inputs := by
  unfold Layers.check at ok
  dsimp only at ok
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  split at ok <;> try contradiction
  rw [bind_ok] at ok
  obtain ⟨stages,h,eq⟩ := ok
  cases eq
  exact built h

end Law.Indexed
