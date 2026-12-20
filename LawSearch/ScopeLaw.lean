import Law

/-! Eliminate the varying inputs of an alternative before reading the
    reports in the current record. The proof concerns Boolean functions,
    independently of the diagram used to represent them. -/

namespace Law.ScopeLaw
open Law Law.Decision

abbrev World := Parameter → Bool
abbrev Observation := Bool × List Bool × Bool

def pin (p : Parameter) (b : Bool) (w : World) : World :=
  fun x => if x = p then b else w x

/-- Existentially remove each bit by disjoining its two cofactors.
    The signal is a separate argument, so no substitution can capture it. -/
def eliminate : List Parameter → (World → List Bool → Bool) → World → List Bool → Bool
  | [], f => f
  | p :: ps, f => eliminate ps fun w s =>
    f (pin p false w) s || f (pin p true w) s

private theorem pin_overlay (p : Parameter) (b : Bool) (ps : List Parameter) (v w : World) :
    pin p b (overlay ps v w) = overlay (p :: ps) (pin p b v) w := by
  funext x
  by_cases h : x = p <;> simp [pin,overlay,h]

theorem eliminate_correct (ps : List Parameter) (f : World → List Bool → Bool)
    (w : World) (s : List Bool) :
    eliminate ps f w s = true ↔ ∃ v, f (overlay ps v w) s = true := by
  induction ps generalizing f with
  | nil =>
    have id (v : World) : overlay [] v w = w := by funext p; simp [overlay]
    simp [eliminate,id]
  | cons p ps ih =>
    rw [eliminate, ih]
    simp only [Bool.or_eq_true, pin_overlay]
    constructor
    · rintro ⟨v, h | h⟩
      · exact ⟨pin p false v,h⟩
      · exact ⟨pin p true v,h⟩
    · rintro ⟨v,h⟩
      have same : pin p (v p) v = v := by
        funext x
        by_cases hx : x = p <;> simp [pin,hx]
      refine ⟨v,?_⟩
      cases hv : v p <;> simp [hv] at same <;> simp [same,h]

def node (p : Parameter) (low high : World → List Bool → Bool) (w : World) (s : List Bool) :=
  if w p then high w s else low w s

/-- In an ordered diagram neither child reads its parent's bit. Thus a
    bottom-up pass can disjoin the children at a hidden node and rebuild
    a decision at a visible node. -/
theorem eliminate_node (ps : List Parameter) (p : Parameter)
    (low high : World → List Bool → Bool)
    (lo : ∀ v b, low (pin p b v) = low v) (hi : ∀ v b, high (pin p b v) = high v)
    (w : World) (s : List Bool) :
    eliminate ps (node p low high) w s =
      if p ∈ ps then eliminate ps low w s || eliminate ps high w s
      else node p (eliminate ps low) (eliminate ps high) w s := by
  rw [Bool.eq_iff_iff, eliminate_correct]
  by_cases hidden : p ∈ ps
  · simp only [hidden, ↓reduceIte, Bool.or_eq_true, eliminate_correct]
    have same (v : World) (b : Bool) :
        overlay ps (pin p b v) w = pin p b (overlay ps v w) := by
      funext x
      by_cases hx : x = p <;> simp [pin,overlay,hx,hidden]
    constructor
    · rintro ⟨v,hv⟩
      unfold node at hv
      split at hv
      · exact .inr ⟨v,hv⟩
      · exact .inl ⟨v,hv⟩
    · rintro (⟨v,hv⟩ | ⟨v,hv⟩)
      · refine ⟨pin p false v, ?_⟩
        rw [same, node, lo, hi]
        simpa [pin] using hv
      · refine ⟨pin p true v, ?_⟩
        rw [same, node, lo, hi]
        simpa [pin] using hv
  · have get (v : World) : overlay ps v w p = w p := by simp [overlay,hidden]
    cases hp : w p <;> simp [hidden,node,get,hp,eliminate_correct]

/-- Before supplying the current reports the relation depends only on the
    unbound inputs. Supplying reports may reintroduce dependence on a bit
    that was hidden inside the alternative. -/
theorem eliminated_irrelevant (ps : List Parameter) (f : World → List Bool → Bool)
    (v w : World) (s : List Bool) :
    eliminate ps f (overlay ps v w) s = eliminate ps f w s := by
  have shadow (u : World) : overlay ps u (overlay ps v w) = overlay ps u w := by
    funext x
    by_cases hx : x ∈ ps <;> simp [overlay,hx]
  rw [Bool.eq_iff_iff, eliminate_correct, eliminate_correct]
  simp only [shadow]

/-- Seek a matching positive example for 'some' or a matching negative
    example for 'every'. The latter succeeds exactly when the search fails. -/
def hit (all : Bool) (o : Observation) (s : List Bool) : Bool :=
  o.1 && o.2.1 == s && o.2.2 == !all

def bind (all : Bool) (hidden : List Parameter) (see : World → Observation)
    (w : World) (left : List Bool) : Bool :=
  let found := eliminate hidden (fun y => hit all (see y)) w left
  if all then !found else found

theorem bind_hit (all : Bool) (hidden : List Parameter) (see : World → Observation)
    (w : World) (left : List Bool) :
    bind all hidden see w left = !all ↔
      ∃ v, hit all (see (overlay hidden v w)) left = true := by
  cases all <;> simp [bind, eliminate_correct]

/-- Absence of an admitted match gives a vacuous universal even when
    the left and right report questions differ. -/
theorem no_match (all : Bool) (hidden : List Parameter) (see : World → Observation)
    (w : World) (left : List Bool)
    (none : ∀ v, let o := see (overlay hidden v w)
                 o.1 = true → o.2.1 ≠ left) :
    bind all hidden see w left = all := by
  suffices h : bind all hidden see w left ≠ !all by
    cases all <;> simpa using h
  intro h
  obtain ⟨v,hv⟩ := (bind_hit ..).mp h
  simp only [hit, Bool.and_eq_true, beq_iff_eq] at hv
  exact none v hv.1.1 hv.1.2

/-- With the same replay hypotheses as the two existing reduction theorems,
    binding the left reports after elimination agrees with explicit replay.
    This includes partial replacements and arbitrary report pairs. -/
theorem bind_eq_reduce (scope : Nat) (all : Bool) (hidden : List Parameter)
    (allowed : Expr Parameter) (q : Expr Wire) (reports : List (Wire × Wire))
    (env : Wire → Bool) (answer : World → Bool) (signal : World → List Bool)
    (ok : ∀ on ∈ settings hidden, q.eval (Alternatives.view scope hidden on env) =
      answer (overlay hidden on.contains (fun p => env (.param p))))
    (obs : ∀ on ∈ settings hidden,
      reports.map (fun pair => Alternatives.view scope hidden on env pair.2) =
      signal (overlay hidden on.contains (fun p => env (.param p)))) :
    bind all hidden (fun y => (allowed.eval y, signal y, answer y))
        (fun p => env (.param p)) (reports.map fun pair => env pair.1) =
      (Alternatives.reduce scope all hidden allowed q reports).eval env := by
  rw [Bool.eq_iff_iff]
  cases all with
  | false =>
    rw [Alternatives.existential scope hidden allowed q reports env answer signal ok obs]
    simp [bind, eliminate_correct, hit]
  | true =>
    rw [Alternatives.universal scope hidden allowed q reports env answer signal ok obs]
    simp only [bind, ↓reduceIte, Bool.not_eq_true', ← Bool.not_eq_true, eliminate_correct]
    simp [hit]

/-- For whole-record variation the sliced roots suffice, even if admission
    mentions parameters unused by the answer and the right reports. -/
theorem bind_record (all : Bool) (steps : Circuit) (allowed : Expr Parameter)
    (body : Expr Wire) (reports : List Wire) (w : World) (left : List Bool) :
    let part := Program.slice steps (body.vars ++ reports)
    let ps := Alternatives.recordParameters part allowed
    bind all ps (Alternatives.observe part.steps allowed body reports) w left = !all ↔
      ∃ v, hit all (Alternatives.observe steps allowed body reports (Alternatives.record v w)) left = true := by
  intro part ps
  rw [bind_hit]
  simp only [part,ps,Alternatives.record_complete]

end Law.ScopeLaw
