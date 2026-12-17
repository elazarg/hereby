import Law

/-! Compile a question about a typed interface into ordinary clauses.
    A generator acts simultaneously at every occurrence of one carrier.
    The proposed legislation, including constants in it, stays fixed. -/
open Law

namespace Symmetry

/-- The two tests below suffice for an involution. In particular, looking
    for a positive answer that is lost also detects a negative one gained,
    by starting in the other record. -/
theorem exchange_iff {W S K : Type}
    (see : W → S) (answer : W → K → Bool) (move : S → S) (rename : K → K)
    (inverse : ∀ s, move (move s) = s) (undo : ∀ k, rename (rename k) = k) :
    ((∀ w, ∃ v, see v = move (see w)) ∧
      ¬∃ w v k, see v = move (see w) ∧ answer w k = true ∧ answer v (rename k) = false) ↔
    ∀ w, (∃ v, see v = move (see w)) ∧
      ∀ v, see v = move (see w) → ∀ k, answer v (rename k) = answer w k := by
  constructor
  · rintro ⟨closed,ok⟩ w
    refine ⟨closed w, fun v h k => ?_⟩
    have back : see w = move (see v) := by rw [h,inverse]
    cases l : answer w k <;> cases r : answer v (rename k) <;> try rfl
    · exact False.elim (ok ⟨v,w,rename k,back,r,by rw [undo,l]⟩)
    · exact False.elim (ok ⟨w,v,k,h,l,r⟩)
  · intro h
    refine ⟨fun w => (h w).1, ?_⟩
    rintro ⟨w,v,k,e,l,r⟩
    simp [(h w).2 v e k,l] at r

/-- Closure supplies an intermediate record. Without it, agreement on
    individual swaps need not imply agreement on their composition. -/
theorem compose {W S K : Type} (see : W → S) (answer : W → K → Bool)
    (f g : S → S) (p q : K → K)
    (first : ∀ w, (∃ v, see v = f (see w)) ∧
      ∀ v, see v = f (see w) → ∀ k, answer v (p k) = answer w k)
    (second : ∀ w, (∃ v, see v = g (see w)) ∧
      ∀ v, see v = g (see w) → ∀ k, answer v (q k) = answer w k) :
    ∀ w, (∃ v, see v = g (f (see w))) ∧
      ∀ v, see v = g (f (see w)) → ∀ k, answer v (q (p k)) = answer w k := by
  intro w
  obtain ⟨u,h⟩ := (first w).1
  rw [← h]
  exact ⟨(second u).1, fun v e k => ((second u).2 v e (p k)).trans ((first w).2 u h k)⟩

private def pair (x y : String) (positions : List Bool) (a : Atom) : Call × Call :=
  let change := fun (k : String) => if k == x then y else if k == y then x else k
  let moved := (positions.zip a.args).map fun (move,v) => Term.value (if move then change v else v)
  (⟨a.name,a.args.map Term.value⟩, ⟨a.name,moved⟩)

private def tautology : Formula := .compare .eq (.scalar (.value "1")) (.scalar (.value "1"))

/-- Emit ordinary definitions of the two failure modes. Every input row
    is a report, including negative answers. A provider beyond coverage
    is deliberately not treated as a disclosed fact. -/
def review (b : Book) (sort : String) (outputs fixed : List String) : Except String Book := do
  let m ← b.build
  let values ← b.domain sort
  let carrier := b.carrier sort
  let positions := fun (roles : Binding) => roles.map fun (_,t) => b.carrier t == carrier
  unless fixed.Nodup && fixed.all values.contains do throw s!"expected distinct members of {sort} to fix"
  unless !outputs.isEmpty && outputs.Nodup do throw "specify distinct output relations"
  let active := values.filter (!fixed.contains ·)
  unless active.length ≥ 2 do throw "no pair of movable values"
  let results ← outputs.mapM fun name => do
    let some r := b.relations.find? (·.name == name) | throw s!"unknown output {name}"
    return (positions r.roles, m.outputs.filter (·.name == name))
  let record ← b.record
  let given := b.inputs.map fun i => (positions i.roles, (record.map Prod.fst).filter (·.name == i.name))
  let mut missing := #[]
  let mut changed := #[]
  for (x,i) in active.zipIdx do
    for y in active.drop (i+1) do
      let label := s!"Exchange {x} and {y}"
      let reports := given.flatMap fun (mask,rows) => rows.map (pair x y mask)
      let existsWith := fun q => Formula.across false none q reports
      missing := missing.push (Clause.mk (label ++ " lacks a record") [] (.neg (existsWith tautology)))
      for (mask,rows) in results do
        for a in rows do
          let (here,there) := pair x y mask a
          let loss := Formula.and (.call here) (existsWith (.neg (.call there)))
          let name := label ++ " loses " ++ Text.callText here ++ " at " ++ Text.callText there
          changed := changed.push (Clause.mk name [] loss)
  let all := Formula.neg (.across false none (.or (.call ⟨"missing_record",[]⟩)
    (.call ⟨"lost_answer",[]⟩)))
  let tests := [Relation.mk "missing_record" [] missing.toList none,
    Relation.mk "lost_answer" [] changed.toList none,
    Relation.mk "symmetric" [] [⟨"Every exchange",[],all⟩] none]
  return {b with relations := b.relations ++ tests}

end Symmetry

private def checked (r : Except String α) : IO α :=
  match r with
  | .ok x => pure x
  | .error e => throw (IO.userError e)

def main (args : List String) : IO Unit := do
  let file :: sort :: rest := args | throw (IO.userError
    "usage: lake env lean --run experiments/symmetry/Check.lean BOOK TYPE OUTPUT... [--fix VALUE...]")
  let (outputs,tail) := rest.span (· != "--fix")
  if tail == ["--fix"] then throw (IO.userError "expected at least one fixed value")
  let b ← if file.endsWith ".parts" then do pure (← Compose.load file).book
          else checked (Text.read (← IO.FS.readFile file))
  let expanded ← checked (Symmetry.review b sort outputs (tail.drop 1))
  discard <| checked expanded.build
  IO.print (← checked (Text.write expanded))
