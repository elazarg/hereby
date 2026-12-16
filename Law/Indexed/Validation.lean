import Law.Alternatives
import Law.Indexed.Guards

/-! Relate the checks that admit a program and a record to the signed
    data used for pruning. Source slots can be renamed at a call. -/
namespace Law.Indexed
open Law.Rel

private theorem bind_ok (m : Except String α) (k : α → Except String β) (b : β) :
    (m >>= k) = .ok b ↔ ∃ a, m = .ok a ∧ k a = .ok b := by
  cases m <;> simp [Bind.bind,Except.bind]

private theorem each_ok {xs : List α} {test : α → Except String Unit}
    (ok : xs.forM test = .ok ()) : ∀ x ∈ xs, test x = .ok () := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.forM.eq_2,bind_ok] at ok
    obtain ⟨_,head,tail⟩ := ok
    intro y hy
    rcases List.mem_cons.mp hy with rfl|hy
    · exact head
    · exact ih tail _ hy

theorem record_valid {p : Program} {r : Record} (ok : r.check p = .ok ()) :
    DistinctDomains r.frame ∧ ∀ pair ∈ r.fixed, p.checkFact r.frame pair.1 = .ok () := by
  unfold Record.check at ok
  dsimp only at ok
  split at ok
  · simp only [bind_ok] at ok
    obtain ⟨_,domains,_,_,ok⟩ := ok
    split at ok
    · rw [bind_ok] at ok
      obtain ⟨_,facts,_⟩ := ok
      constructor
      · intro d xs h
        obtain ⟨left,right,eq,_⟩ := List.lookup_eq_some_iff.mp h
        have accepted := each_ok domains (d,xs) (by rw [eq]; simp)
        unfold Program.checkDomain at accepted
        dsimp only at accepted
        split at accepted
        next yes =>
          simp only [Bool.and_eq_true] at yes
          have distinct : xs.eraseDups = xs := beq_iff_eq.mp yes.1.1.2
          rw [← distinct]
          exact Order.nodup_eraseDups _
        · contradiction
      · intro pair mem
        exact each_ok facts _ (List.mem_append_left _ (List.mem_map_of_mem mem))
    · contradiction
  · contradiction

theorem test_valid {p : Program} {pol : Policy} {r : Rel.Rule} {g : Guard}
    (ok : p.validate pol = .ok ()) (hr : r ∈ p.rules) (hg : g ∈ r.tests) :
    p.checkTest pol g = .ok () := by
  rw [Program.validate,bind_ok] at ok
  obtain ⟨_,_,rules⟩ := ok
  have rule := each_ok rules _ hr
  unfold Program.checkRule at rule
  split at rule
  · contradiction
  · rw [bind_ok] at rule
    obtain ⟨_,tests,_⟩ := rule
    exact each_ok tests _ hg

private theorem slot_types {p : Program} {pol : Policy} {a sig : Atom}
    (accept : p.accept pol p.inputs a = .ok ())
    (fn : p.inputs.find? (·.name == a.name) = some sig) :
    sig.args.length = a.args.length ∧
    ∀ pair ∈ sig.args.zip a.args, p.domain pair.2 = p.domain pair.1 := by
  unfold Program.accept at accept
  rw [fn] at accept
  dsimp only at accept
  split at accept
  next arity =>
    refine ⟨beq_iff_eq.mp arity,?_⟩
    rintro ⟨x,y⟩ h
    have pair := each_ok accept _ h
    simp only [bind_ok] at pair
    obtain ⟨dy,hy,dx,hx,ok⟩ := pair
    split at ok
    next same => rw [hy,hx,beq_iff_eq.mp same]
    · contradiction
  · contradiction

private theorem fact_types {p : Program} {f : Frame} {a : Atom}
    (fact : p.checkFact f a = .ok ()) :
    ∃ sig, p.inputs.find? (·.name == a.name) = some sig ∧
    a.args.length = sig.args.length ∧ ∀ pair ∈ sig.args.zip a.args,
      ∃ d, p.domain pair.1 = .ok d ∧ pair.2 ∈ (f.domains.lookup d).getD [] := by
  unfold Program.checkFact at fact
  split at fact
  next sig fn =>
    split at fact
    next arity =>
      refine ⟨sig,fn,beq_iff_eq.mp arity,?_⟩
      rintro ⟨k,v⟩ h
      have pair := each_ok fact _ h
      rw [bind_ok] at pair
      obtain ⟨d,role,ok⟩ := pair
      split at ok
      next mem => exact ⟨d,role,List.contains_iff_mem.mp mem⟩
      · contradiction
    · contradiction
  · contradiction

theorem typed_fact {p : Program} {pol : Policy} {f : Frame} {a : Atom}
    {row : Names} {cs : Order.Columns} (ok : Footprint.columns (domain p f) a = some cs)
    (accept : p.accept pol p.inputs a = .ok ())
    (fact : p.checkFact f {a with args := row} = .ok ()) :
    Footprint.Typed cs a row := by
  obtain ⟨sig,fn,arity,vals⟩ := fact_types fact
  obtain ⟨len,types⟩ := slot_types accept fn
  change row.length = sig.args.length at arity
  change ∀ pair ∈ sig.args.zip row, _ at vals
  refine ⟨len.symm.trans arity.symm,?_⟩
  intro pair mem c hc slot
  obtain ⟨i,hi,rfl⟩ := List.mem_iff_getElem.mp mem
  simp only [List.length_zip] at hi
  have hf : i < (sig.args.zip row).length := by simp only [List.length_zip]; omega
  have ht : i < (sig.args.zip a.args).length := by simp only [List.length_zip]; omega
  obtain ⟨d,role,val⟩ := vals _ (List.getElem_mem hf)
  have same := types _ (List.getElem_mem ht)
  simp only [List.getElem_zip] at same role val slot ⊢
  obtain ⟨d',actual,dom⟩ := resolve (Order.column_domain (ks := a.args.eraseDups) ok c hc)
  rw [slot,same,role] at actual
  cases actual
  rw [dom] at val
  exact val

/-- All explicitly signed rows pass the same signature check as input facts.
    Derived relations have no open cells. -/
def Store.Valid (s : Store) (p : Program) (f : Frame) : Prop :=
  ∀ name cells, s.explicit[name]? = some cells →
    ∀ row ∈ cells, p.checkFact f ⟨name,row⟩ = .ok ()

theorem Store.Valid.typed {s : Store} {p : Program} {f : Frame} {a : Atom} {pol : Policy}
    (valid : s.Valid p f) (accept : p.accept pol p.inputs a = .ok ()) : s.Typed p f a :=
  fun _ ok cells h row mem => typed_fact ok accept (valid a.name cells h row mem)

theorem Store.Valid.guard {s : Store} {p : Program} {f : Frame} {g : Guard} {pol : Policy}
    (valid : s.Valid p f) (check : p.checkTest pol g = .ok ()) : s.typedGuard p f g := by
  cases g with
  | ask sign a =>
    exact valid.typed (a := a) (pol := pol) (by simpa [Program.checkTest,Guard.quantities?] using check)
  | aggregate m a =>
    apply valid.typed (a := a) (pol := pol)
    cases m <;> simp only [Program.checkTest,Guard.quantities?,bind_ok] at check
    · exact check.choose_spec.1
    · exact check.choose_spec.2.choose_spec.1
  | _ => trivial

theorem Store.Valid.add {s : Store} {p : Program} {f : Frame} (valid : s.Valid p f)
    (name : String) (rows : List Names) : (s.add name rows).Valid p f := by
  intro key cells h
  simp [Store.add,Std.HashMap.getElem?_erase] at h
  exact valid key cells h.2

/-- Subsequent ordinary layers keep the role declarations and append
    completed signatures. Earlier signed inputs retain their meaning. -/
theorem Store.Valid.advance {s : Store} {p q : Program} {f : Frame} (valid : s.Valid p f)
    (roles : q.roles = p.roles) (inputs : p.inputs <+: q.inputs) : s.Valid q f := by
  obtain ⟨more,eq⟩ := inputs
  intro name cells he row hr
  have ok := valid name cells he row hr
  have keep : q.domain = p.domain := by funext k; simp [Program.domain,roles]
  unfold Program.checkFact at ok ⊢
  rw [← eq,List.find?_append,keep]
  split at ok
  next sig found => simpa only [found,Option.some_or] using ok
  · contradiction

private def install (r : Record) (s : Store) (a : Atom) : Store :=
  let facts := r.fixed.filter (·.1.name == a.name)
  let supplied := if r.closed.contains a.name then none
    else some (Std.HashSet.ofList (facts.map (·.1.args)))
  s.add a.name (facts.filterMap fun (x,b) => if b then some x.args else none) supplied

def inputs (p : Program) (r : Record) : Option Store := do
  guard r.disputed.isEmpty
  let () ← (r.check p).toOption
  return p.inputs.foldl (install r) {}

private theorem install_valid {s : Store} {p : Program} {r : Record}
    (ok : r.check p = .ok ()) (valid : s.Valid p r.frame) (a : Atom) :
    (install r s a).Valid p r.frame := by
  unfold install
  dsimp only
  split
  · apply valid.add
  · intro name cells he row hr
    simp only [Store.add,Std.HashMap.getElem?_insert] at he
    split at he
    next eq =>
      cases he
      obtain ⟨pair,mem,rfl⟩ := List.mem_map.mp (List.contains_iff_mem.mp (Std.HashSet.mem_ofList.mp hr))
      obtain ⟨fixed,same⟩ := List.mem_filter.mp mem
      have id : pair.1.name = name := (beq_iff_eq.mp same).trans (beq_iff_eq.mp eq)
      rw [← id]
      exact (record_valid ok).2 pair fixed
    · exact valid _ _ he row hr

theorem inputs_valid {p : Program} {r : Record} {s : Store} (built : inputs p r = some s) :
    DistinctDomains r.frame ∧ s.Valid p r.frame := by
  unfold inputs at built
  cases h : r.check p with
  | error => simp [h,Except.toOption] at built
  | ok x =>
    cases x
    cases hr : r.disputed.isEmpty <;> simp [h,hr,guard,failure,Except.toOption] at built
    subst s
    refine ⟨(record_valid h).1,?_⟩
    suffices ∀ (atoms : List Atom) (s : Store), s.Valid p r.frame →
        (atoms.foldl (install r) s).Valid p r.frame from
      this p.inputs {} (by simp [Store.Valid])
    intro atoms
    induction atoms with
    | nil => exact fun _ v => v
    | cons a rest ih => exact fun _ v => ih _ (install_valid h v a)

end Law.Indexed
