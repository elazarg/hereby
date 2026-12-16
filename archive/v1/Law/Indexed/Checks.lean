import Law.Indexed.Domains

/-! Conditions that can be checked by scanning columns independently,
    before any assignment is lost to a positive join. -/
namespace Law.Indexed
open Law.Rel

def numeric (p : Program) (f : Frame) (k : String) :=
  (domain p f k).any fun xs => xs.all fun v => (quantity v).toOption.isSome

def timed (p : Program) (f : Frame) (k : String) :=
  (p.roles.lookup k).any fun d =>
    (f.domains.lookup d).any fun xs => xs.all fun v => (f.times.lookup (d,v)).isSome

def total (p : Program) (f : Frame) (tables : Tables) : Guard → Bool
  | .ask _ a => tables.contains a.name
  | .aggregate (.count _ _ k) a => tables.contains a.name && (domain p f k).isSome
  | .aggregate (.total lhs _ w k) a =>
    tables.contains a.name && (domain p f w).any fun ws => (domain p f k).any fun ks =>
      ks.length * ws.length ≤ 65536 && numeric p f w && (termRoles lhs).all (numeric p f)
  | .same .. => true
  | .before _ x y | .within _ x y => timed p f x && timed p f y
  | .literal x v => (domain p f x).any (·.contains v)
  | .numeric c => c.roles.all (numeric p f)

theorem fold_ok {xs : List α} {step : Nat → α → Except String Nat}
    (each : ∀ x ∈ xs, ∀ n, ∃ m, step n x = .ok m) (n : Nat) :
    ∃ m, xs.foldlM step n = .ok m := by
  induction xs generalizing n with
  | nil => exact ⟨n,rfl⟩
  | cons x xs ih =>
    obtain ⟨v,hv⟩ := each x (by simp) n
    rw [List.foldlM_cons,hv]
    exact ih (fun y hy => each y (by simp [hy])) v

theorem BoundAt.value_ok {p : Program} {f : Frame} {env : Env} {k : String}
    (bound : BoundAt p f env k) : ∃ v, value env k = .ok v := by
  obtain ⟨_,v,_,h,_⟩ := bound
  exact ⟨v,by simp [value,needSome,h]⟩

theorem BoundAt.moment_ok {p : Program} {f : Frame} {env : Env} {k : String}
    (bound : BoundAt p f env k) (check : timed p f k) : ∃ n, moment p f env k = .ok n := by
  obtain ⟨xs,v,dom,eq,hv⟩ := bound
  obtain ⟨d,role,all⟩ := (Option.any_eq_true ..).mp check
  simp [domain,role] at dom
  have ok : (f.times.lookup (d,v)).isSome := List.all_eq_true.mp
    (show xs.all (fun v => (f.times.lookup (d,v)).isSome) by simpa [dom] using all) v hv
  obtain ⟨n,hn⟩ := Option.isSome_iff_exists.mp ok
  exact ⟨n,by simp [moment,Program.domain,value,needSome,role,eq,hn,Bind.bind,Except.bind]⟩

theorem quantity_ok {p : Program} {f : Frame} {k : String} {xs : Names} {v : String}
    (check : numeric p f k) (dom : domain p f k = some xs) (hv : v ∈ xs) :
    ∃ n, quantity v = .ok n := by
  simp only [numeric,dom,Option.any_some] at check
  have ok := List.all_eq_true.mp check v hv
  cases h : quantity v with
  | ok n => exact ⟨n,rfl⟩
  | error e => simp [h,Except.toOption] at ok

theorem sum_ok {p : Program} {f : Frame} {env : Env} {terms : List Summand}
    (bound : BoundOn p f env (termRoles terms))
    (check : (termRoles terms).all (numeric p f)) :
    ∃ n, sumTerms env terms = .ok n := by
  apply fold_ok
  intro term ht n
  cases term with
  | amount v _ => exact ⟨n+v,rfl⟩
  | role scale k =>
    have hk : k ∈ termRoles terms := List.mem_filterMap.mpr ⟨_,ht,rfl⟩
    obtain ⟨xs,v,dom,eq,hv⟩ := bound k hk
    obtain ⟨m,hm⟩ := quantity_ok (List.all_eq_true.mp check k hk) dom hv
    exact ⟨n + scale*m,by simp [value,needSome,eq,hm,Bind.bind,Except.bind,pure,Except.pure]⟩

theorem totals_ok {p : Program} {f : Frame} {env : Env} {c : Comparison}
    (bound : BoundOn p f env c.roles) (check : c.roles.all (numeric p f)) :
    ∃ pair, c.totals env = .ok pair := by
  have roles : c.roles = termRoles c.left ++ termRoles c.right := by
    simp [Comparison.roles,Comparison.terms,termRoles]
  rw [roles] at bound check
  rw [List.all_append,Bool.and_eq_true] at check
  obtain ⟨x,hx⟩ := sum_ok (fun k hk => bound k (List.mem_append_left _ hk)) check.1
  obtain ⟨y,hy⟩ := sum_ok (fun k hk => bound k (List.mem_append_right _ hk)) check.2
  exact ⟨(x,y),by rw [Comparison.totals,hx,hy]; rfl⟩

end Law.Indexed
