import Law.Questions

/-! Trial 05, after scoring. Share observations across multiple uses.
    A fallback can supply a missing tuple. It cannot replace a primary
    justification for the same tuple. Raw matches remain inspectable. -/
namespace Law.Review
open Law.Rel Law.Fields Law.Draft

structure Fallback where
  secondary : String
  primary : Names
  deriving DecidableEq, Repr

def Fallback.text (f : Fallback) :=
  "Use " ++ quote f.secondary ++ " only for results missing from " ++ namesText f.primary

def fallback? (s : String) : Option Fallback := do
  let ["Use ",label," only for results missing from "] := (s.splitOn "\"").take 3 | none
  let pre := "Use " ++ quote label ++ " only for results missing from "
  let f : Fallback := ⟨label,← names? (s.dropPrefix pre).toString⟩
  guard (f.text == s && validName label && unique (label :: f.primary))
  return f

def Fallback.validate (f : Fallback) (p : Program) : Except String Unit := do
  let some secondary := p.rules.find? (·.label == f.secondary) | throw "unknown fallback"
  unless !f.primary.isEmpty && unique (f.secondary :: f.primary) do throw "bad fallback"
  for label in f.primary do
    let some rule := p.rules.find? (·.label == label) | throw s!"unknown primary {label}"
    unless rule.result.name == secondary.result.name do throw "unrelated result relations"

def blocks (f : Fallback) (a : Atom) (h : Hit) :=
  h.label != f.secondary && f.primary.contains h.label && h.conclusion == a

def operative (f : Fallback) (hits : List Hit) :=
  hits.filter fun h => h.label != f.secondary || !hits.any (blocks f h.conclusion)

/-- The procedure changes justifications. Its result set is unchanged,
    for arbitrary hits, including duplicates and unrelated instruments. -/
theorem same_results (f : Fallback) (hs : List Hit) (a : Atom) :
    (∃ h ∈ operative f hs, h.conclusion = a) ↔ (∃ h ∈ hs, h.conclusion = a) := by
  constructor
  · rintro ⟨h,mem,eq⟩
    exact ⟨h,(List.mem_filter.mp mem).1,eq⟩
  · rintro ⟨h,mem,rfl⟩
    cases e : hs.any (blocks f h.conclusion) with
    | false => exact ⟨h,List.mem_filter.mpr ⟨mem,by simp [e]⟩,rfl⟩
    | true =>
      obtain ⟨b,mb,ok⟩ := List.any_eq_true.mp e
      simp only [blocks,Bool.and_eq_true,beq_iff_eq] at ok
      exact ⟨b,List.mem_filter.mpr ⟨mb,by simp [ok.1.1]⟩,ok.2⟩

theorem only_if_missing (f : Fallback) {h : Hit} {hs : List Hit}
    (mem : h ∈ operative f hs) (second : h.label = f.secondary) :
    ∀ b ∈ hs, blocks f h.conclusion b = false := by
  have test := (List.mem_filter.mp mem).2
  simpa [second] using test

structure Reuse where
  key : String
  role : String
  relation : String
  fixed : Names
  deriving DecidableEq, Repr

def Reuse.text (a : Reuse) :=
  "Repeat " ++ quote a.key ++ " as " ++ quote a.role ++ " in " ++ quote a.relation ++
    if a.fixed.isEmpty then "" else " fixing " ++ namesText a.fixed

def reuse? (s : String) : Option Reuse := do
  let ["Repeat ",k," as ",role," in ",rel] := (s.splitOn "\"").take 6 | none
  guard ([k,role,rel].all validName)
  let pre := "Repeat " ++ quote k ++ " as " ++ quote role ++ " in " ++ quote rel
  let xs ← if s == pre then pure [] else names? (s.dropPrefix (pre ++ " fixing ")).toString
  let a : Reuse := ⟨k,role,rel,xs⟩
  guard (a.text == s)
  return a

structure Spec where
  rule : Option Fallback
  repeatAt : List Reuse
  program : Program
  evidence : File
  deriving Repr, DecidableEq

def Spec.text (s : Spec) : String × String :=
  (String.intercalate "\n" (s.rule.toList.map Fallback.text ++ [s.program.render]),
   String.intercalate "\n" (s.repeatAt.map Reuse.text ++ [s.evidence.text]))

def decode (pair : String × String) : Except String Spec := do
  let rules := pair.1.splitOn "\n"
  let evidence := pair.2.splitOn "\n"
  let fallback ← if pair.1.startsWith "Use " then do
      let f ← needSome "bad fallback directive" (fallback? (rules.headD ""))
      pure (some f)
    else pure none
  let headers := evidence.takeWhile (·.startsWith "Repeat ")
  let refs ← needSome "bad reuse directive" (headers.mapM reuse?)
  let p ← Law.Rel.parse (String.intercalate "\n" (rules.drop fallback.toList.length))
  let f ← Law.Fields.decode (String.intercalate "\n" (evidence.drop headers.length))
  return ⟨fallback,refs,p,f⟩

structure Checked (policy : Policy) where
  spec : Spec
  doc : Document policy
  same : spec.program = doc.body
  round : decode spec.text = .ok spec

def load (rules evidence : String) (policy := Policy.roles) : Except String (Checked policy) := do
  let spec ← decode ((rules.dropSuffix "\n").toString,(evidence.dropSuffix "\n").toString)
  let d ← publish policy spec.program
  if let some f := spec.rule then f.validate spec.program
  if e : spec.program = d.body then
    match h : decode spec.text with
    | .error msg => throw msg
    | .ok candidate =>
      if eq : candidate = spec then return ⟨spec,d,e,by rw [eq] at h; exact h⟩
      else throw "recovery failed"
  else throw "program changed"

theorem injective {x y : Checked pol} (same : x.spec.text = y.spec.text) :
    x.spec = y.spec := by
  have h := x.round
  rw [same,y.round] at h
  exact (Except.ok.inj h).symm

private def share (p : Program) (f : File) (r : Reuse) (rs : List Reading) :
    Except String (List Reading) := do
  let some src := f.fields.find? (·.name == r.key) | throw s!"unknown field {r.key}"
  unless (← p.domain src.role) == (← p.domain r.role) do throw "shared field changed sort"
  let col ← column p {src with role := r.role, relation := r.relation, fixed := r.fixed}
  rs.mapM fun x => do
    let vs ← needSome "missing value" (x.selected.lookup r.key)
    return {x with facts := x.facts ++ col.map (fun (v,a) => (a,vs.contains v))}

/-- Return raw and operative records separately, both with the same observed
    choices. Repeated fields neither add questions nor multiply records. -/
def run (d : Checked pol) : Except String (List Case × List Case) := do
  let spec := d.spec
  let (r,rs) ← compile spec.program spec.evidence
  let mut expanded := rs
  for ref in spec.repeatAt do
    expanded ← share spec.program spec.evidence ref expanded
  let raw ← expanded.mapM fun x => do
    let concrete := {r with fixed := r.fixed ++ x.facts}
    concrete.check spec.program
    return Case.mk x (← Law.Rel.run d.doc r.frame (concrete.lookup []))
  let some f := spec.rule | return (raw,raw)
  return (raw,raw.map fun c => {c with hits := operative f c.hits})

end Law.Review
