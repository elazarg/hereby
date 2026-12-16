import Law.Indexed.Stage

/-! Execution of a sequence of completed layers. The comparison includes
    the lookup handed to the next client as well as every ordered hit. -/
namespace Law.Indexed
open Law.Rel
abbrev Stages := List (Layers.Stage .sorts)

def Store.publish (s : Store) (names : Names) (hits : List Hit) :=
  names.foldl (fun prev name => prev.add name (Layers.rows hits name)) s

theorem publish_lookup (s : Store) (names : Names) (hits : List Hit) :
    (s.publish names hits).lookup = Layers.extend s.lookup names hits := by
  unfold Store.publish Layers.extend
  induction names generalizing s with
  | nil => rfl
  | cons name rest ih =>
    rw [List.foldl_cons,List.foldl_cons,ih]
    rw [show (s.add name (Layers.rows hits name)).lookup = _ from
      funext (Store.lookup_add s name (Layers.rows hits name))]

theorem Store.Valid.publish {s : Store} {p : Program} {f : Frame} (valid : s.Valid p f)
    (names : Names) (hits : List Hit) : (s.publish names hits).Valid p f := by
  unfold Store.publish
  induction names generalizing s with
  | nil => exact valid
  | cons name rest ih => exact ih (valid.add _ _)

/-- A failed index attempt replays only the current layer, with the
    lookup built from the preceding layers. Strict mode exposes refusal. -/
def Store.walkFrom (f : Frame) (fallback : Bool) :
    Stages → Store → Array Hit → Except String (List Hit × Store)
  | [], s, hits => .ok (hits.toList,s)
  | stage :: rest, s, hits => do
    let more ← match s.stage? f stage with
      | some xs => pure xs
      | none =>
        if fallback then stage.evaluate Rel.bind Rel.bind f s.lookup
        else throw "index unavailable"
    walkFrom f fallback rest (s.publish stage.outputs more) (hits ++ more.toArray)

def Store.walk (s : Store) (f : Frame) (plan : Layers.Checked .sorts)
    (fallback : Bool) := Store.walkFrom f fallback plan.stages s #[]

def report (result : List Hit × Store) := (result.1,result.2.lookup)

theorem walk_eq {stages : Stages} {s : Store} {f : Frame} {fallback : Bool}
    {assign : Assignments} (nd : DistinctDomains f)
    (valid : ∀ stage ∈ stages, s.Valid stage.document.body f)
    (all : ∀ stage ∈ stages, Complete assign stage.document.body f)
    (hits : Array Hit)
    (ran : (fallback ∧ assign = Rel.bind) ∨ ∃ result, Store.walkFrom f fallback stages s hits = .ok result) :
    (Store.walkFrom f fallback stages s hits).map report =
      Layers.evaluateStages assign assign f stages s.lookup hits := by
  induction stages generalizing s hits with
  | nil => rfl
  | cons stage rest ih =>
    have tail := fun xs => ih (s := s.publish stage.outputs xs)
      (fun st mem => (valid st (by simp [mem])).publish _ _)
      (fun st mem => all st (by simp [mem])) (hits ++ xs.toArray)
    rw [Store.walkFrom] at ran ⊢
    rw [Layers.evaluateStages]
    cases h : s.stage? f stage with
    | some xs =>
      rw [stage_eq nd (valid stage (by simp)) (all stage (by simp)) h]
      rw [h] at ran
      have eq := tail xs ran
      rw [publish_lookup] at eq
      exact eq
    | none =>
      rw [h] at ran
      cases hf : fallback with
      | false => simp [hf,Bind.bind,Except.bind,throw,throwThe] at ran
      | true =>
        cases e : stage.evaluate Rel.bind Rel.bind f s.lookup with
        | error msg =>
          rcases ran with ⟨_,rfl⟩ | ⟨_,run⟩
          · rw [e]; rfl
          · simp [hf,e,Bind.bind,Except.bind] at run
        | ok xs =>
          have eq := tail xs (by simpa [hf,e,Bind.bind,Except.bind] using ran)
          rw [hf,publish_lookup] at eq
          rw [replay_eq (all stage (by simp)) e]
          exact eq

end Law.Indexed
