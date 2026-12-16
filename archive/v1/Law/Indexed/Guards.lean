import Law.Indexed.Checks

/-! Safety of all guard forms, including the locally bound columns of a
    reduction. No argument depends on the outcomes of the other guards. -/
namespace Law.Indexed
open Law.Rel

def Store.covered (s : Store) (p : Program) (f : Frame) (g : Guard) : Bool :=
  match g.read? with
  | some (_,a) => s.covers p f a
  | none => true

def Store.typedGuard (s : Store) (p : Program) (f : Frame) (g : Guard) : Prop :=
  match g.read? with
  | some (_,a) => s.Typed p f a
  | none => True

private theorem count_ok {s : Store} {p : Program} {f : Frame} {a : Atom}
    {env : Env} {k : String} {xs : Names}
    (nd : DistinctDomains f) (typed : s.Typed p f a) (covered : s.covers p f a)
    (bound : BoundOn p f env (a.args.erase k)) (found : domain p f k = some xs) :
    ∃ n, countColumn (viewed p f s.lookup) xs env k a = .ok n := by
  apply fold_ok
  intro v hv n
  have localBound := BoundOn.push bound found (List.mem_eraseDups.mp hv)
  obtain ⟨cs,row,cols,hit,valid⟩ := BoundOn.grounding (a := a) localBound
  obtain ⟨_,b,_,read,_⟩ := Store.covers_viewed cols (nd.columns cols) (typed cs cols) covered hit valid
  cases b <;> simp [hit,read,Bind.bind,Except.bind,pure,Except.pure]

private theorem weighted_ok {s : Store} {p : Program} {f : Frame} {a : Atom}
    {env : Env} {w k : String} {xs ws : Names}
    (nd : DistinctDomains f) (typed : s.Typed p f a) (covered : s.covers p f a)
    (bound : BoundOn p f env ((a.args.erase w).erase k))
    (keys : domain p f k = some xs) (weights : domain p f w = some ws)
    (limit : xs.length * ws.length ≤ 65536) (check : numeric p f w) :
    ∃ n, (Reduction.total w k).observe p f (viewed p f s.lookup) env a = .ok n := by
  have inner : BoundOn p f env ((a.args.erase k).erase w) := by
    rw [List.erase_comm]
    exact bound
  simp only [Reduction.observe,column_ok keys,column_ok weights,Bind.bind,Except.bind,
    gt_iff_lt, Nat.not_lt.mpr limit,↓reduceIte]
  apply fold_ok
  intro v hv n
  have mem := List.mem_eraseDups.mp hv
  obtain ⟨weight,hw⟩ := quantity_ok check weights mem
  obtain ⟨count,hc⟩ := count_ok nd typed covered (BoundOn.push inner weights mem) keys
  exact ⟨n + weight*count,by simp [hw,hc,pure,Except.pure]⟩

private theorem aggregate_ok {s : Store} {p : Program} {f : Frame} {a : Atom}
    {env : Env} {m : Measure}
    (nd : DistinctDomains f) (typed : s.Typed p f a) (covered : s.covers p f a)
    (bound : BoundOn p f env (Guard.aggregate m a).args)
    (check : total p f s.tables (.aggregate m a)) :
    ∃ b, checkGuard p f (viewed p f s.lookup) env (.aggregate m a) = .ok b := by
  cases m with
  | count op n k =>
    obtain ⟨xs,found⟩ := Option.isSome_iff_exists.mp ((Bool.and_eq_true ..).mp check).2
    obtain ⟨count,hc⟩ := count_ok (k := k) nd typed covered bound found
    simp [checkGuard,Measure.test,Measure.observe,Measure.reduction,Reduction.observe,
      column_ok found,hc,Bind.bind,Except.bind,pure,Except.pure]
  | total lhs op w k =>
    simp only [total,Bool.and_eq_true,Option.any_eq_true,decide_eq_true_eq] at check
    obtain ⟨_,ws,weights,xs,keys,⟨limit,num⟩,terms⟩ := check
    rw [Guard.args] at bound
    obtain ⟨n,hn⟩ := weighted_ok nd typed covered (fun x hx => bound x (List.mem_append_right _ hx))
      keys weights limit num
    obtain ⟨sum,hs⟩ := sum_ok (fun x hx => bound x (List.mem_append_left _ hx)) terms
    simp [checkGuard,Measure.test,Measure.observe,Measure.reduction,
      hn,hs,Bind.bind,Except.bind,pure,Except.pure]

def SafeGuard (s : Store) (p : Program) (f : Frame) (env : Env) (g : Guard) : Prop :=
  match g with
  | .ask _ a => ∃ cs row,
      Footprint.columns (domain p f) a = some cs ∧ Order.Distinct cs ∧
      (∀ cells, s.explicit[a.name]? = some cells → ∀ r ∈ cells, Footprint.Typed cs a r) ∧
      s.covers p f a ∧ ground env a = .ok {a with args := row} ∧ Footprint.Typed cs a row
  | _ => ∃ b, checkGuard p f (viewed p f s.lookup) env g = .ok b

theorem guard_safe {s : Store} {p : Program} {f : Frame} {g : Guard} {env : Env}
    (nd : DistinctDomains f) (typed : s.typedGuard p f g)
    (bound : BoundOn p f env g.args) (covered : s.covered p f g)
    (check : total p f s.tables g) : SafeGuard s p f env g := by
  cases g with
  | ask sign a =>
    obtain ⟨cs,row,cols,hit,valid⟩ := BoundOn.grounding (a := a) bound
    exact ⟨cs,row,cols,nd.columns cols,(show s.Typed p f a from typed) cs cols,covered,hit,valid⟩
  | aggregate m a => exact aggregate_ok (m := m) (a := a) nd typed covered bound check
  | same sign x y =>
    obtain ⟨u,hu⟩ := (bound x (by simp [Guard.args])).value_ok
    obtain ⟨v,hv⟩ := (bound y (by simp [Guard.args])).value_ok
    simp [SafeGuard,checkGuard,hu,hv,Bind.bind,Except.bind,pure,Except.pure]
  | literal k v =>
    obtain ⟨xs,dom,mem⟩ := (Option.any_eq_true ..).mp check
    obtain ⟨d,role,vals⟩ := resolve dom
    obtain ⟨x,hx⟩ := (bound k (by simp [Guard.args])).value_ok
    simp [SafeGuard,checkGuard,role,vals,List.contains_iff_mem.mp mem,hx,Bind.bind,Except.bind,pure,Except.pure]
  | numeric c =>
    obtain ⟨pair,h⟩ := totals_ok (c := c) bound check
    simp [SafeGuard,checkGuard,h,Bind.bind,Except.bind,pure,Except.pure]
  | before _ x y | within _ x y =>
    obtain ⟨tx,ty⟩ := (Bool.and_eq_true ..).mp check
    obtain ⟨u,hu⟩ := (bound x (by simp [Guard.args])).moment_ok tx
    obtain ⟨v,hv⟩ := (bound y (by simp [Guard.args])).moment_ok ty
    simp [SafeGuard,checkGuard,hu,hv,Bind.bind,Except.bind,pure,Except.pure]

end Law.Indexed
