import Law.Focus.Answers

/-! Recover the hypotheses of the execution theorems from certification.
    Without computed signatures the compiler checks a single plan on
    exactly the record that will be indexed at execution time. -/
namespace Law.Focus
open Law.Book Law.Rel Law.Indexed

private theorem fixed {p : Program} {file : Fields.File} {base : Record} {rows : List Fields.Reading}
    (ok : Fields.compile p file = .ok (base,rows)) : base.disputed.isEmpty := by
  unfold Fields.compile at ok
  rw [bind_ok] at ok
  obtain ⟨r,_,ok⟩ := ok
  dsimp only at ok
  split at ok <;> try contradiction
  next yes =>
    split at ok <;> try contradiction
    rw [bind_ok] at ok
    obtain ⟨_,_,ok⟩ := ok
    split at ok <;> try contradiction
    rw [bind_ok] at ok
    obtain ⟨_,_,eq⟩ := ok
    cases eq
    exact (Bool.and_eq_true _ _).mp yes |>.1

private theorem indexed {s : Source} {p : Program} {base : Record}
    {rows : List Fields.Reading} {keys : List Columns.Key}
    (ok : accounts s p keys = .ok (base,rows)) (row : Fields.Reading) (mem : row ∈ rows) :
    ∃ store, inputs p {base with fixed := base.fixed ++ row.facts} = some store := by
  unfold accounts at ok
  simp only [bind_ok] at ok
  obtain ⟨⟨b,rs⟩,file,chosen,_,_,checks,eq⟩ := ok
  cases eq
  have hm : row ∈ rows.zipIdx.map Prod.fst := by simpa
  obtain ⟨⟨x,i⟩,hx,he⟩ := List.mem_map.mp hm
  change x = row at he
  subst x
  have checked := each_ok checks _ hx
  dsimp only at checked
  split at checked <;> try contradiction
  let r := {b with fixed := b.fixed ++ row.facts}
  have check : r.check p = .ok () := by
    cases h : r.check p with
    | ok => rfl
    | error =>
      unfold r at h
      rw [h] at checked
      contradiction
  have no : r.disputed.isEmpty := fixed (base := b) file
  change ∃ store, inputs p r = some store
  simp [inputs,no,check,guard,Except.toOption]

private theorem lower_inputs {s : Source} {p : Program}
    (ok : lower s.roles s.inputs s.definitions s.views = .ok p) : p.inputs = s.inputs := by
  unfold lower at ok
  rw [bind_ok] at ok
  obtain ⟨_,_,eq⟩ := ok
  cases eq; rfl

theorem certified {catalog} {d : Certified catalog} (plain : d.source.computed = []) :
    d.plan.boundaries = [] ∧ Layers.check .sorts d.plan.program true = .ok d.plan.first ∧
      IndexedRows d.plan := by
  have ok := d.compiled
  unfold compile at ok
  simp only [bind_ok] at ok
  obtain ⟨⟨_,_⟩,_,p,lo,first,check,_,_,_,_,⟨bs,last⟩,sched,_,_,⟨base,rows⟩,data,⟨_,_⟩,_,eq⟩ := ok
  rw [plain,List.append_nil] at lo
  have names := lower_inputs lo
  unfold schedule at sched
  rw [plain,ite_eq_left (by rfl)] at sched
  cases sched
  have agree : {p with inputs := d.source.inputs} = p := by rw [← names]
  rw [agree] at data
  generalize d.plan = plan at eq ⊢
  cases eq
  exact ⟨rfl,check,indexed data⟩

end Law.Focus
