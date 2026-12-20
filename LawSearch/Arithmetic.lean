import LawSearch.Gates

/-! Arithmetic correctness for the shared lowering code. Fix an assignment
    and an interpretation of edges. The postcondition of a gate operation
    concerns successful runs. The laws do not assume that all computations
    terminate successfully, or that distinct inputs are independent. -/
namespace Law.Search.Gates
open Law

variable {M : Type → Type} [Monad M] {E : Type} {g : Gates M E}
    {v : E → Bool}

structure Laws (g : Gates M E) (v : E → Bool) where
  post : {α : Type} → M α → (α → Prop) → Prop
  pure {α : Type} {a : α} {p : α → Prop} : p a → post (Pure.pure a) p
  bind {α β : Type} {x : M α} {f : α → M β} {p : α → Prop} {q : β → Prop} :
    post x p → (∀ a, p a → post (f a) q) → post (x >>= f) q
  lit (b) : v (g.lit b) = b
  inv (a) : v (g.inv a) = !v a
  conj (a b) : post (g.conj a b) fun z => v z = (v a && v b)
  disj (a b) : post (g.disj a b) fun z => v z = (v a || v b)
  diff (a b) : post (g.diff a b) fun z => v z = (v a ^^ v b)

namespace Laws
variable (L : Laws g v)

def number (value : E → Bool) : List E → Nat
  | [] => 0
  | x :: xs => (value x).toNat + 2 * number value xs

private theorem cell (a b c : Bool) :
    (a ^^ b ^^ c).toNat + 2 * ((a && b) || ((a ^^ b) && c)).toNat =
    a.toNat + b.toNat + c.toNat := by decide +revert

theorem add (x : E) (bits : List E) (w : Nat) (carry : E)
    (fits : number v bits + (if v x then w else 0) + (v carry).toNat < 2^bits.length) :
    L.post (g.add x bits w carry) fun ys =>
      ys.length = bits.length ∧
      number v ys = number v bits + (if v x then w else 0) + (v carry).toNat := by
  induction bits generalizing w carry with
  | nil =>
    simp only [Gates.add, List.length_nil, Nat.pow_zero, number] at *
    apply L.pure
    simp only [List.length_nil, number]
    exact ⟨trivial,by omega⟩
  | cons a bits ih =>
    rw [Gates.add]
    let b := if w % 2 = 1 then x else g.lit false
    apply L.bind (L.diff a b)
    intro ab hab
    apply L.bind (L.diff ab carry)
    intro bit hbit
    apply L.bind (L.conj a b)
    intro u hu
    apply L.bind (L.conj ab carry)
    intro z hz
    apply L.bind (L.disj u z)
    intro next hn
    have step : (v bit).toNat + 2 * (v next).toNat =
        (v a).toNat + (v b).toNat + (v carry).toNat := by
      rw [hbit,hn,hz,hu,hab]
      exact cell ..
    have split : (if v x then w else 0) =
        (v b).toNat + 2 * (if v x then w / 2 else 0) := by
      dsimp [b]
      by_cases h : w % 2 = 1 <;> cases hx : v x <;> simp [h,L.lit,hx] <;> omega
    rw [number, List.length_cons, Nat.pow_succ] at fits
    apply L.bind (ih (w/2) next (by omega))
    intro ys hy
    apply L.pure
    simp only [List.length_cons, number]
    omega

variable [LawfulMonad M]

theorem weaken {α : Type} {x : M α} {p q : α → Prop} (h : L.post x p)
    (imp : ∀ a, p a → q a) : L.post x q := by
  rw [← bind_pure x]
  exact L.bind h fun a ha => L.pure (imp a ha)

/-- On equal upper bits, keep the comparison of the lower bits. -/
theorem atLeast (bits : List E) (n : Nat) (ok : E) (fits : n < 2^bits.length) :
    L.post (g.atLeast bits n ok) fun k =>
      v k = decide (number v bits > n ∨ (number v bits = n ∧ v ok)) := by
  induction bits generalizing n ok with
  | nil =>
    simp at fits
    rw [Gates.atLeast]
    apply L.pure
    simp [number,fits]
  | cons b bits ih =>
    rw [Gates.atLeast]
    rw [List.length_cons,Nat.pow_succ] at fits
    have upper : n / 2 < 2^bits.length := by omega
    split
    · apply L.bind (L.conj b ok)
      intro next hn
      apply L.weaken (ih (n/2) next upper)
      intro k hk
      rw [hk,hn,number]
      cases v b <;> cases v ok <;> rw [Bool.eq_iff_iff] <;> simp <;> omega
    · apply L.bind (L.disj b ok)
      intro next hn
      apply L.weaken (ih (n/2) next upper)
      intro k hk
      rw [hk,hn,number]
      cases v b <;> cases v ok <;> rw [Bool.eq_iff_iff] <;> simp <;> omega

private theorem mapM {α : Type} (f : α → M E) (xs : List α) (value : α → Bool)
    (h : ∀ i ∈ xs, L.post (f i) fun k => v k = value i) :
    L.post (xs.mapM f) fun ys => ys.map v = xs.map value := by
  induction xs with
  | nil => rw [List.mapM_nil]; exact L.pure rfl
  | cons i is ih =>
    rw [List.mapM_cons]
    apply L.bind (h i (by simp))
    intro x hx
    apply L.bind (ih fun j hj => h j (by simp [hj]))
    intro ys hy
    apply L.pure
    simp [hx,hy]

/-- The threshold table holds a prefix of true bits. Its length can be
    smaller than the sum when every observable threshold has been met. -/
def Unary (g : Gates M E) (v : E → Bool) (bits : List E) (n : Nat) :=
  ∀ i < bits.length, v (bits[i]?.getD (g.lit false)) = decide (i < n)

theorem bump (x : E) (w : Nat) (bits : List E) (n : Nat) (h : Unary g v bits n) :
    L.post (g.bump x w bits) fun ys =>
      ys.length = bits.length ∧ Unary g v ys (n + if v x then w else 0) := by
  unfold Gates.bump
  apply L.weaken
  · apply L.mapM _ _ (fun i => decide (i < n + if v x then w else 0))
    intro i hi
    simp only [List.mem_range] at hi
    simp only [List.getElem?_toArray]
    split
    · apply L.bind (L.conj ..)
      intro reaches hr
      apply L.weaken (L.disj ..)
      intro z hz
      rw [hz,hr,h i hi,h (i-w) (by omega),Bool.eq_iff_iff]
      cases v x <;> simp <;> omega
    · rw [pure_bind]
      apply L.weaken (L.disj ..)
      intro z hz
      rw [hz,h i hi,Bool.eq_iff_iff]
      cases v x <;> simp <;> omega
  intro ys hy
  have len := congrArg List.length hy
  simp at len
  refine ⟨len,?_⟩
  intro i hi
  have hi' : i < bits.length := by omega
  have mapped := congrArg (fun xs => xs[i]?) hy
  simp [List.getElem?_eq_getElem hi,
    List.getElem?_eq_getElem (l := List.range _) (by simpa using hi')] at mapped
  simpa [hi] using mapped

def Stores (g : Gates M E) (v : E → Bool) (unary : Bool) (bits : List E) (n : Nat) :=
  if unary then Unary g v bits n else number v bits = n

def contribution (v : E → Bool) (term : E × Int) :=
  if (if term.2 < 0 then !v term.1 else v term.1) then term.2.natAbs else 0

private theorem accumulate (unary : Bool) (bits : List E) (term : E × Int)
    (n : Nat) (h : Stores g v unary bits n)
    (fits : unary = false → n + term.2.natAbs < 2^bits.length) :
    L.post (g.accumulate unary bits term) fun ys =>
      ys.length = bits.length ∧ Stores g v unary ys (n + contribution v term) := by
  let p := if term.2 < 0 then g.inv term.1 else term.1
  have eq : contribution v term = if v p then term.2.natAbs else 0 := by
    unfold contribution
    dsimp [p]
    by_cases hw : term.2 < 0 <;> simp [hw,L.inv]
  rw [eq]
  cases unary with
  | true => exact L.bump p term.2.natAbs bits n h
  | false =>
    specialize fits rfl
    change number v bits = n at h
    apply L.weaken (L.add p bits term.2.natAbs (g.lit false) (by
      rw [L.lit,h]; simp; split <;> omega))
    intro ys hy
    simpa [Stores,h,L.lit] using hy

private theorem total (unary : Bool) (bits : List E) (terms : List (E × Int))
    (n : Nat) (h : Stores g v unary bits n)
    (fits : unary = false → n + (terms.map fun p => p.2.natAbs).sum < 2^bits.length) :
    L.post (terms.foldlM (g.accumulate unary) bits) fun ys =>
      ys.length = bits.length ∧ Stores g v unary ys (n + (terms.map (contribution v)).sum) := by
  induction terms generalizing bits n with
  | nil =>
    rw [List.foldlM_nil]
    apply L.pure
    simpa using h
  | cons x xs ih =>
    rw [List.foldlM_cons]
    simp only [List.map_cons,List.sum_cons] at fits ⊢
    apply L.bind (L.accumulate unary bits x n h (fun hu => by specialize fits hu; omega))
    intro ys hy
    have bound : contribution v x ≤ x.2.natAbs := by unfold contribution; split <;> split <;> omega
    rw [← Nat.add_assoc]
    apply L.weaken (ih ys _ hy.2 (fun hu => by rw [hy.1]; specialize fits hu; omega))
    intro zs hz
    exact ⟨hz.1.trans hy.1,hz.2⟩

private theorem normalized (terms : List (E × Int)) (v : E → Bool) :
    (terms.map (contribution v)).sum ≤ (terms.map fun p => p.2.natAbs).sum ∧
    (terms.map fun p => min 0 p.2).sum + ((terms.map (contribution v)).sum : Int) =
      (terms.map fun (x,w) => if v x then w else 0).sum := by
  induction terms with
  | nil => simp
  | cons term terms ih =>
    simp only [List.map_cons,List.sum_cons,contribution] at *
    by_cases h : term.2 < 0 <;> cases v term.1 <;> simp only [h,↓reduceIte,Bool.not_true,
      Bool.not_false,Bool.false_eq_true] <;> omega

private theorem ge (unary : Bool) (bits : List E) (n : Nat)
    (offset : Int) (bound : Nat) (k : Int)
    (stores : Stores g v unary bits n)
    (size : unary = true → (k - offset).toNat ≤ bits.length)
    (fits : unary = false → bound < 2^bits.length)
    (le : n ≤ bound) :
    L.post (g.ge unary bits offset bound k) fun z => v z = decide (offset + n ≥ k) := by
  unfold Gates.ge
  split
  · apply L.pure
    rw [L.lit,Bool.eq_iff_iff]; simp; omega
  split
  · apply L.pure
    rw [L.lit,Bool.eq_iff_iff]; simp; omega
  cases unary with
  | true =>
    specialize size rfl
    change Unary g v bits n at stores
    apply L.pure
    rw [stores _ (by omega),Bool.eq_iff_iff]; simp; omega
  | false =>
    specialize fits rfl
    change number v bits = n at stores
    apply L.weaken (L.atLeast bits (k-offset).toNat (g.lit true) (by omega))
    intro z hz
    rw [hz,L.lit,stores,Bool.eq_iff_iff]; simp; omega

omit [LawfulMonad M] in
include L in
private theorem zero (unary : Bool) (len : Nat) :
    Stores g v unary (List.replicate len (g.lit false)) 0 := by
  cases unary with
  | true =>
    intro i hi
    simp at hi
    simp [hi,L.lit]
  | false =>
    change number v _ = 0
    induction len with
    | zero => rfl
    | succ n ih => rw [List.replicate_succ,number,ih,L.lit]; rfl

/-- Both implementations of signed comparisons obey the same semantics.
    The width bound excludes lost carries. The cap keeps every threshold
    observed by the chosen comparison, including both sides of equality. -/
theorem linear (op : Comparison) (t : Int) (terms : List (E × Int)) :
    L.post (g.linear op t terms) fun z =>
      v z = op.test (terms.map fun (x,w) => if v x then w else 0).sum t := by
  let bound := (terms.map fun p => p.2.natAbs).sum
  let offset := (terms.map fun p => min 0 p.2).sum
  let width := bound.log2 + 1
  let cap := (t + 1 - offset).toNat
  let unary := decide (cap ≤ width)
  let len := if unary then cap else width
  have fits : unary = false → bound < 2^len := by
    intro h
    simp only [len,h,Bool.false_eq_true,↓reduceIte]
    exact Nat.lt_log2_self
  rw [Gates.linear]
  apply L.bind (L.total unary _ terms 0 (L.zero unary len) (by
    rw [Nat.zero_add,List.length_replicate]; exact fits))
  intro bits h
  rw [List.length_replicate,Nat.zero_add] at h
  obtain ⟨le,eq⟩ := normalized terms v
  have ge (k : Int) (hk : k ≤ t+1) :=
    L.ge unary bits _ offset bound k h.2 (fun hu => by
      rw [h.1]
      simp only [len,hu,↓reduceIte,cap]
      omega) (by rw [h.1]; exact fits) le
  have lo := ge t (by omega)
  have hi := ge (t+1) (by omega)
  rw [← eq]
  cases op with
  | ge =>
    apply L.weaken lo
    intro z h
    exact h
  | gt =>
    apply L.weaken hi
    intro z hz
    rw [hz,Comparison.test,Bool.eq_iff_iff]; simp; omega
  | lt =>
    apply L.bind lo
    intro z hz
    apply L.pure
    rw [L.inv,hz,Comparison.test,Bool.eq_iff_iff]; simp; omega
  | le =>
    apply L.bind hi
    intro z hz
    apply L.pure
    rw [L.inv,hz,Comparison.test,Bool.eq_iff_iff]; simp; omega
  | eq =>
    apply L.bind lo
    intro z hz
    apply L.bind hi
    intro y hy
    apply L.weaken (L.conj ..)
    intro x hx
    rw [hx,L.inv,hz,hy,Comparison.test,Bool.eq_iff_iff]; simp; omega

omit [LawfulMonad M] in
private theorem all (xs : List E) (acc : E) :
    L.post (xs.foldlM g.conj acc) fun k => v k = (v acc && (xs.map v).all id) := by
  induction xs generalizing acc with
  | nil => rw [List.foldlM_nil]; apply L.pure; simp
  | cons x xs ih =>
    rw [List.foldlM_cons]
    apply L.bind (L.conj ..)
    intro k hk
    simpa [← Bool.and_assoc,← hk] using ih k

omit [LawfulMonad M] in
private theorem any (xs : List E) (acc : E) :
    L.post (xs.foldlM g.disj acc) fun k => v k = (v acc || (xs.map v).any id) := by
  induction xs generalizing acc with
  | nil => rw [List.foldlM_nil]; apply L.pure; simp
  | cons x xs ih =>
    rw [List.foldlM_cons]
    apply L.bind (L.disj ..)
    intro k hk
    simpa [← Bool.or_assoc,← hk] using ih k

/-- Shared interpretation of literals, reads, negation and aggregates,
    using the same operand and weight pairing as Test.accepts. -/
theorem lower (read : α → E) (e : Expr α) :
    L.post (g.lower read e) fun k => v k = e.eval (v ∘ read) := by
  induction e with
  | lit b => rw [Gates.lower]; exact L.pure (L.lit b)
  | var x => rw [Gates.lower]; exact L.pure rfl
  | neg e ih =>
    rw [Gates.lower,map_eq_pure_bind]
    apply L.bind ih
    intro k hk
    apply L.pure
    rw [L.inv,hk,Expr.eval]
  | group op n f ih =>
    rw [Gates.lower,Expr.eval]
    apply L.bind (L.mapM _ _ (fun i => (f i).eval (v ∘ read)) (fun i _ => ih i))
    intro xs h
    have hx : xs.map v = List.ofFn (fun i => (f i).eval (v ∘ read)) := by
      rw [h]; apply List.ext_getElem <;> simp
    rw [← hx]
    cases op with
    | all =>
      apply L.weaken (L.all xs (g.lit true))
      intro z hz
      simp [hz,L.lit,Test.accepts]
    | any =>
      apply L.weaken (L.any xs (g.lit false))
      intro z hz
      simp [hz,L.lit,Test.accepts]
    | linear c t ws =>
      simp only [Test.accepts,List.zip_map_left,List.map_map]
      exact L.linear c t (xs.zip ws)

/-- Every output of a successfully lowered circuit denotes the result
    of Law's original program, including reads of overwritten registers. -/
theorem execute (read : Wire → E) (steps : Circuit) (initial : Std.HashMap Wire E)
    (env : Wire → Bool) (h : ∀ k, v (initial.getD k (read k)) = env k) :
    L.post (g.execute read steps initial) fun final =>
      ∀ k, v (final.getD k (read k)) = Program.denote steps env k := by
  unfold Gates.execute
  induction steps generalizing initial env with
  | nil => rw [List.foldlM_nil]; exact L.pure h
  | cons step steps ih =>
    rw [List.foldlM_cons,bind_assoc]
    apply L.bind (L.lower ..)
    intro z hz
    rw [pure_bind,Program.denote]
    apply ih
    intro k
    rw [Std.HashMap.getD_insert]
    by_cases hk : k = step.target
    · subst k
      simpa [Function.comp_def,h] using hz
    · simp [hk,Ne.symm hk,h]

end Laws
end Law.Search.Gates
