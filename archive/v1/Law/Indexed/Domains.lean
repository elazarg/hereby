import Law.Indexed.Store

/-! Resolve roles once. Bindings in a product and local bindings introduced
    by reductions satisfy the same pointwise domain invariant. -/
namespace Law.Indexed
open Law.Rel

def DistinctDomains (f : Frame) :=
  ∀ d xs, f.domains.lookup d = some xs → xs.Nodup

def Store.Typed (s : Store) (p : Program) (f : Frame) (a : Atom) : Prop :=
  ∀ cs, Footprint.columns (domain p f) a = some cs →
    ∀ cells, s.explicit[a.name]? = some cells → ∀ r ∈ cells, Footprint.Typed cs a r

theorem resolve {p : Program} {f : Frame} {k : String} {xs : Names}
    (found : domain p f k = some xs) :
    ∃ d, p.domain k = .ok d ∧ f.domains.lookup d = some xs := by
  cases h : p.roles.lookup k <;> simp [domain,h] at found
  exact ⟨_,by simp [Program.domain,needSome,h],found⟩

theorem column_ok {p : Program} {f : Frame} {k : String} {xs : Names}
    (found : domain p f k = some xs) : column p f k = .ok xs := by
  obtain ⟨d,role,vals⟩ := resolve found
  simp [column,role,Bind.bind,Except.bind,needSome,vals]

theorem Order.column_domain {lookup : String → Option Names} {ks : Names} {cs : Order.Columns}
    (found : Order.columns lookup ks = some cs) :
    ∀ c ∈ cs, lookup c.1 = some c.2 := by
  unfold Order.columns at found
  induction ks generalizing cs with
  | nil => simp at found; simp [found]
  | cons x xs ih =>
    rw [List.mapM_cons] at found
    cases h : lookup x <;>
      cases ht : xs.mapM (fun k => do return (k,← lookup k)) <;>
      simp only [ht,h] at found <;> simp at found
    subst cs
    intro c hc
    rcases List.mem_cons.mp hc with rfl|hc
    · exact h
    · exact ih ht _ hc

theorem DistinctDomains.columns {p : Program} {f : Frame} {ks : Names} {cs : Order.Columns}
    (nd : DistinctDomains f) (ok : Order.columns (domain p f) ks = some cs) :
    Order.Distinct cs := by
  intro c hc
  obtain ⟨d,_,vals⟩ := resolve (Order.column_domain ok c hc)
  exact nd d _ vals

def BoundAt (p : Program) (f : Frame) (env : Env) (k : String) :=
  ∃ xs v, domain p f k = some xs ∧ env.lookup k = some v ∧ v ∈ xs

def BoundOn (p : Program) (f : Frame) (env : Env) (roles : Names) :=
  ∀ k ∈ roles, BoundAt p f env k

theorem bound_guard {p : Program} {f : Frame} {r : Rel.Rule} {cs : Order.Columns}
    {env : Env} {g : Guard} (cols : Order.columns (domain p f) r.vars = some cs)
    (mem : env ∈ product cs) (hg : g ∈ r.tests) : BoundOn p f env g.args := by
  have keys := Order.column_keys cols
  have nk : (cs.map Prod.fst).Nodup := by rw [keys]; exact Order.nodup_eraseDups _
  intro k hk
  have key : k ∈ cs.map Prod.fst := by
    rw [keys,Rule.vars,List.mem_eraseDups]
    exact List.mem_flatMap.mpr ⟨g,hg,hk⟩
  obtain ⟨c,hc,rfl⟩ := List.mem_map.mp key
  obtain ⟨v,hv,eq⟩ := Order.product_value nk mem c hc
  exact ⟨_,v,Order.column_domain cols c hc,eq,hv⟩

theorem BoundOn.push {p : Program} {f : Frame} {env : Env} {roles xs : Names}
    {k v : String} (bound : BoundOn p f env (roles.erase k))
    (found : domain p f k = some xs) (mem : v ∈ xs) :
    BoundOn p f ((k,v)::env) roles := by
  intro x hx
  by_cases eq : x = k
  · subst x; exact ⟨xs,v,found,by simp,mem⟩
  obtain ⟨ys,w,h,hw,hy⟩ := bound x ((List.mem_erase_of_ne eq).mpr hx)
  exact ⟨ys,w,h,by simp [List.lookup_cons,beq_eq_false_iff_ne.mpr eq,hw],hy⟩

private theorem columns_exist {p : Program} {f : Frame} {env : Env} {ks : Names}
    (bound : BoundOn p f env ks) : ∃ cs, Order.columns (domain p f) ks = some cs := by
  induction ks with
  | nil => exact ⟨[],rfl⟩
  | cons k ks ih =>
    obtain ⟨xs,_,ok,_⟩ := bound k (by simp)
    obtain ⟨cs,h⟩ := ih (fun x hx => bound x (by simp [hx]))
    unfold Order.columns at *
    rw [List.mapM_cons,h]
    exact ⟨(k,xs)::cs,by simp [ok]⟩

theorem BoundOn.grounding {p : Program} {f : Frame} {env : Env} {a : Atom}
    (bound : BoundOn p f env a.args) :
    ∃ cs row, Footprint.columns (domain p f) a = some cs ∧
      ground env a = .ok {a with args := row} ∧ Footprint.Typed cs a row := by
  obtain ⟨cs,ok⟩ := columns_exist (ks := a.args.eraseDups) (p := p) (f := f) (env := env)
    (fun k hk => bound k (List.mem_eraseDups.mp hk))
  let row := a.args.map fun k => (env.lookup k).getD ""
  have zipped : a.args.zip row = a.args.map fun k => (k,(env.lookup k).getD "") := by
    simpa [row] using (List.zip_map' (l := a.args) (f := id)
      (g := fun k => (env.lookup k).getD ""))
  have arity : a.args.length = row.length := by simp [row]
  refine ⟨cs,row,ok,(Bindings.ground_iff_lookup ..).mpr ⟨arity,?_⟩,arity,?_⟩
  · rw [zipped]
    intro pair hp
    obtain ⟨k,hk,rfl⟩ := List.mem_map.mp hp
    obtain ⟨_,_,_,eq,_⟩ := bound k hk
    simp [eq]
  · rw [zipped]
    intro pair hp c hc same
    obtain ⟨k,hk,rfl⟩ := List.mem_map.mp hp
    obtain ⟨xs,v,h,eq,hv⟩ := bound k hk
    change c.1 = k at same
    have typed := Order.column_domain ok c hc
    rw [same,h] at typed
    simpa [eq,← Option.some.inj typed] using hv

end Law.Indexed
