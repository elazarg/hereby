import Law.Indexed.Validation

/-! Equality of raw lookups, including their errors. -/
namespace Law.Indexed
open Law.Rel

theorem Store.lookup_other {s : Store} {a : Atom} {name : String} (rows : List Names)
    (supplied : Option (Std.HashSet Names)) (ne : name ≠ a.name) :
    (s.add name rows supplied).lookup a = s.lookup a := by
  cases supplied <;> simp [Store.lookup,Store.add,Std.HashMap.getElem?_insert,
    Std.HashMap.getElem?_erase,ne]

theorem Store.lookup_add (s : Store) (name : String) (rows : List Names) (a : Atom) :
    (s.add name rows).lookup a =
      if name == a.name then .ok (rows.contains a.args) else s.lookup a := by
  by_cases eq : name = a.name
  · subst name
    simp [Store.lookup,Store.add,pure,Except.pure]
  · rw [Store.lookup_other _ _ eq]; simp [eq]

private theorem record_names {r : Record} {p : Program} (ok : r.check p = .ok ()) :
    (r.fixed.map Prod.fst).Nodup ∧
    (∀ name ∈ r.closed, name ∈ p.inputs.map Atom.name) ∧
    (∀ pair ∈ r.fixed, pair.1.name ∈ p.inputs.map Atom.name) := by
  have facts := (record_valid ok).2
  unfold Record.check at ok
  dsimp only at ok
  split at ok
  · simp only [bind_ok] at ok
    obtain ⟨_,_,_,refs,ok⟩ := ok
    split at ok
    next nodup =>
      have nd := Order.nodup_eraseDups (r.fixed.map Prod.fst ++ r.disputed.map Prod.fst)
      rw [beq_iff_eq.mp nodup] at nd
      refine ⟨(List.nodup_append.mp nd).1,?_,?_⟩
      · unfold Record.checkReferences at refs
        rw [bind_ok] at refs
        obtain ⟨_,_,refs⟩ := refs
        dsimp only at refs
        split at refs
        · rw [bind_ok] at refs
          obtain ⟨_,_,closed⟩ := refs
          intro name hn
          have hit := each_ok closed name hn
          split at hit
          next yes => exact List.contains_iff_mem.mp yes
          · contradiction
        · contradiction
      · intro pair hp
        have fact := facts pair hp
        unfold Program.checkFact at fact
        split at fact
        next sig fn =>
          exact List.mem_map.mpr ⟨sig,List.mem_of_find?_eq_some fn,by have h := List.find?_some fn; exact beq_iff_eq.mp h⟩
        · contradiction
    · contradiction
  · contradiction

private theorem lookup_iff {pairs : List (Atom × Bool)} (nd : (pairs.map Prod.fst).Nodup)
    (a : Atom) (b : Bool) : pairs.lookup a = some b ↔ (a,b) ∈ pairs := by
  induction pairs with
  | nil => simp
  | cons entry rest ih =>
    obtain ⟨k,v⟩ := entry
    simp only [List.map_cons,List.nodup_cons] at nd
    by_cases eq : a = k
    · subst k
      have no : (a,b) ∉ rest := fun mem => nd.1 (List.mem_map_of_mem mem)
      simp [no,eq_comm (a := v)]
    · simp [List.lookup_cons,beq_eq_false_iff_ne.mpr eq,eq,ih nd.2]

private theorem installed (s : Store) (r : Record) (sig a : Atom)
    (nd : (r.fixed.map Prod.fst).Nodup) (empty : r.disputed = []) :
    (install r s sig).lookup a =
      if sig.name = a.name then r.lookup [] a else s.lookup a := by
  split
  next eq =>
    obtain ⟨name,args⟩ := a
    change sig.name = name at eq
    let facts := r.fixed.filter (fun x => x.1.name == name)
    have yes : (facts.filterMap fun (x,b) => if b then some x.args else none).contains args =
        (r.fixed.lookup ⟨name,args⟩ == some true) := by
      rw [Bool.eq_iff_iff,List.contains_iff_mem,beq_iff_eq,lookup_iff nd,List.mem_filterMap]
      constructor
      · rintro ⟨⟨⟨n,xs⟩,b⟩,mem,h⟩
        obtain ⟨mem,e⟩ := List.mem_filter.mp mem
        simp only [beq_iff_eq] at e
        cases b <;> simp at h
        exact (show n = name from e) ▸ h ▸ mem
      · intro mem
        exact ⟨_,List.mem_filter.mpr ⟨mem,by simp⟩,rfl⟩
    have known : (facts.map (·.1.args)).contains args = (r.fixed.lookup ⟨name,args⟩).isSome := by
      rw [Bool.eq_iff_iff,List.contains_iff_mem,Option.isSome_iff_exists,List.mem_map]
      simp only [lookup_iff nd,facts,List.mem_filter,beq_iff_eq]
      constructor
      · rintro ⟨⟨⟨n,xs⟩,b⟩,⟨mem,e⟩,h⟩
        exact ⟨b,(show n = name from e) ▸ (show xs = args from h) ▸ mem⟩
      · rintro ⟨b,mem⟩
        exact ⟨_,⟨mem,rfl⟩,rfl⟩
    unfold install
    rw [eq]
    cases closed : r.closed.contains name <;> cases h : r.fixed.lookup ⟨name,args⟩ <;>
      simp [facts] at yes known closed <;>
      simp [Store.lookup,Store.add,Record.lookup,closed,empty,h,yes,known,pure,Except.pure,Bind.bind,Except.bind] <;> rfl
  next ne => exact Store.lookup_other _ _ ne

theorem inputs_lookup {p : Program} {r : Record} {s : Store} (built : inputs p r = some s) :
    s.lookup = r.lookup [] := by
  unfold inputs at built
  cases h : r.check p with
  | error => simp [h,Except.toOption] at built
  | ok x =>
    cases x
    cases hr : r.disputed.isEmpty <;> simp [h,hr,guard,failure,Except.toOption] at built
    subst s
    obtain ⟨nd,closed,facts⟩ := record_names h
    have empty := List.isEmpty_iff.mp hr
    funext a
    have step (as : List Atom) (s : Store) :
        (as.foldl (install r) s).lookup a =
          if a.name ∈ as.map Atom.name then r.lookup [] a else s.lookup a := by
      induction as generalizing s with
      | nil => simp
      | cons sig rest ih =>
        rw [List.foldl_cons,ih,installed _ _ _ _ nd empty]
        simp only [List.map_cons,List.mem_cons]
        grind
    rw [step]
    split
    · rfl
    next miss =>
      have nc : a.name ∉ r.closed := fun hc => miss (closed _ hc)
      have unknown : r.fixed.lookup a = none := by
        cases hx : r.fixed.lookup a with
        | none => rfl
        | some b => exact False.elim (miss (facts (a,b) ((lookup_iff nd _ _).mp hx)))
      simp [Store.lookup,Record.lookup,empty,nc,unknown]

end Law.Indexed
