import Law.Focus.Reads
import Law.Indexed.Stage

/-! On every successful focused enumeration, all assignments that can
    produce a demanded head survive in their original product order. -/
namespace Law.Focus
open Law.Rel Law.Indexed
abbrev Request := Layers.Selection

theorem head_name {env : Env} {head a : Atom} (ok : ground env head = .ok a) :
    a.name = head.name := by
  unfold ground at ok
  rw [bind_ok] at ok
  obtain ⟨_,_,h⟩ := ok
  cases h; rfl

theorem includes {d : Request} {a : Atom} (ha : d.allows a) : d.includes a.name := by
  simp only [Layers.Selection.allows,Bool.or_eq_true,List.contains_iff_mem] at ha
  simp only [Layers.Selection.includes,Bool.or_eq_true,List.any_eq_true]
  exact ha.imp_right fun h => ⟨a,h,by simp⟩

private theorem accepted {d : Request} {head a : Atom} {env : Env}
    (keys : (env.map Prod.fst).Nodup) (hit : ground env head = .ok a)
    (mem : a ∈ d.cells) : (d.choices head).any (Bindings.agrees · env) := by
  have name := head_name hit
  have eq : a = {head with args := a.args} := by cases a; simp_all
  obtain ⟨length,pairs⟩ := (Bindings.ground_iff_lookup head a.args env).mp (eq ▸ hit)
  apply List.any_eq_true.mpr
  refine ⟨head.args.zip a.args, List.mem_filterMap.mpr ⟨a,mem,by simp [name,length]⟩,?_⟩
  apply List.all_eq_true.mpr
  rintro ⟨k,v⟩ hv
  have val := Bindings.key_lookup keys hv
  cases h : (head.args.zip a.args).lookup k with
  | none => simp [Bindings.accepts,h]
  | some x =>
    obtain ⟨_,_,e,_⟩ := List.lookup_eq_some_iff.mp h
    have reading := pairs (k,x) (by rw [e]; simp)
    change env.lookup k = some x at reading
    simp [Bindings.accepts,h,Option.some.inj (reading.symm.trans val)]

def Retains (d : Request) (head : Atom) (small full : List Env) :=
  ∃ keep : Env → Bool, small = full.filter keep ∧
    ∀ env ∈ full, ∀ a, ground env head = .ok a → d.allows a → keep env

theorem assign_retains {d : Request} {p : Program} {f : Frame} {r : Rel.Rule}
    {xs ys : List Env} (small : d.assign p f r = .ok xs) (full : exhaustive p f r = .ok ys) :
    Retains d r.result xs ys := by
  unfold Layers.Selection.assign at small
  split at small
  · simp only [Rel.bind,bindRoles] at small
    cases h : bindColumns p f r.label [] r.vars 1 with
    | error => simp [h,Except.map] at small
    | ok cs =>
      simp [h,Except.map] at small
      simp [exhaustive,bind_columns h,needSome,Bind.bind,Except.bind,pure,Except.pure] at full
      exact ⟨fun _ => true,by rw [← small,← full,List.filter_eq_self.mpr (by simp)],by simp⟩
  next no =>
    dsimp only at small
    rw [bind_ok] at small
    obtain ⟨cs,h,eq⟩ := small
    cases eq
    have cols := bind_columns h
    simp [exhaustive,cols,needSome,Bind.bind,Except.bind,pure,Except.pure] at full
    subst ys
    refine ⟨_,Bindings.restrict_eq_filter ..,?_⟩
    intro env mem a hit ha
    have keys : (env.map Prod.fst).Nodup := by
      rw [Bindings.product_keys mem,Order.column_keys cols]
      exact Order.nodup_eraseDups _
    apply accepted keys hit
    simpa [Layers.Selection.allows,head_name hit,no] using ha

end Law.Focus
