import Law.Focus.Compiler

/-! A separate question contract. Reuse the ordinary evaluator on a closed
    set of assignments. Certification still checks the entire source. -/
namespace Law.Book
open Law.Rel

namespace Focus

private structure Demand (requested : List Atom) where
  whole : Names := []
  cells : List Atom
  keeps : requested ⊆ cells

private def Demand.selection {requested} (d : Demand requested) : Layers.Selection :=
  ⟨d.whole.contains,d.cells⟩

/-- A negative premise reads the same cell as a positive one. A reduction
    needs the complete column for this group, even when the threshold is zero. -/
private def premises (p : Program) (frame : Frame) (env : Env) (g : Guard) :
    Except String (List Atom) := do
  let some (_,a) := g.read? | return []
  if let .aggregate m _ := g then
    let columns ← bindRoles p frame m.columns a.name
    return ← columns.mapM fun xs => ground (xs ++ env) a
  return [← ground env a]

/-- Read the checked dependency order backwards. Induction, output-key
    checks and calculators are atomic. A calculator can inspect more than
    one group and emit several relations in one invocation. -/
private def select (p : Plan) (target : Atom) :
    Except String {s : Layers.Selection // ∀ a ∈ Law.Focus.requested p.coverage target, s.allows a} := do
  let outputs := p.program.outputs ++ p.boundaries.flatMap (·.calculation.outputs)
  let seed := Law.Focus.requested p.coverage target
  let mut d : Demand seed := ⟨[],seed.eraseDups,fun _ h => List.mem_eraseDups.mpr h⟩
  for (name,reads) in p.dependencies.reverse do
    unless d.selection.includes name do continue
    let atomic := reads.contains name || p.resultKeys.any (·.spec.name == name) ||
      !p.program.outputs.any (·.name == name)
    if atomic || d.whole.contains name then
      d := {d with whole := (name :: reads ++ d.whole).eraseDups}
    else
      for rule in p.program.rules.filter (·.result.name == name) do
        for env in ← d.selection.assign p.program p.base.frame rule do
          for g in rule.tests do
            let some (_,a) := g.read? | continue
            -- Keep the full raw record for lookups, including earliest views.
            unless outputs.any (·.name == a.name) do continue
            for cell in ← premises p.program p.base.frame env g do
              d := {d with cells := d.cells.insert cell, keeps := fun a h =>
                List.mem_insert_of_mem (d.keeps h)}
  return ⟨d.selection,fun a h => by simp [Demand.selection,Layers.Selection.allows,d.keeps h]⟩

end Focus

/-- A focused answer says nothing about the validity of skipped assignments.
    No missing finding in a selected assignment can become a negative fact. -/
def Certified.focus {catalog} (d : Certified catalog) (target : Atom) :
    Except String (List (Option Nat × Answer)) := do
  let p := d.plan
  let some sig := (p.program.outputs ++ p.boundaries.flatMap (·.calculation.outputs)).find?
      (·.name == target.name)
    | throw "focus requires a per-reading result before the register"
  p.checkTarget sig target
  let selection ← Focus.select p target
  p.initialAnswers target (some selection.val)

/-- If both questions succeed on a book without computed outputs, their complete
    answers agree in every reading. An unrelated open cell can still block
    the full question while allowing the focused question to succeed. -/
theorem Certified.focus_eq_query {catalog} {d : Certified catalog} {target : Atom}
    (relational : d.source.computed = [])
    {xs ys : List (Option Nat × Answer)}
    (small : d.focus target = .ok xs) (full : d.query target = .ok ys) : xs = ys := by
  obtain ⟨plain,checked,indexed⟩ := Law.Focus.certified relational
  unfold focus at small
  dsimp only at small
  split at small <;> try contradiction
  next found =>
    simp only [Indexed.bind_ok] at small
    obtain ⟨_,valid,selection,_,answers⟩ := small
    rw [d.query_initial found valid] at full
    exact Law.Focus.answers plain checked indexed selection.property answers full

end Law.Book
