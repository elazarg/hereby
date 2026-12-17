import Reading
import Law.Text
import RegistryTypes

/-! Two releases attempted by Ada. The dates, office rules and roles are
fixed by this interpretation. The signature is the one disputed fact. -/

namespace Realization.Registry
open Law Normative Set

inductive Claim where
  | rent | repairs
  deriving DecidableEq, Fintype

inductive Day where
  | first | second | third
  deriving DecidableEq, Fintype

open Claim Day

def Claim.name : Claim → String
  | rent => "rent" | repairs => "repairs"

def Day.name : Day → String
  | first => "first" | second => "second" | third => "third"

def filed : Claim → Day
  | rent => first | repairs => second

def next : Day → Day
  | first => second | second => third | third => third

inductive Standard where
  | due (c : Claim)
  | leave
  deriving DecidableEq, Fintype

abbrev Point := Bool × Day
abbrev Acts := fun _ : Unit ↦ Claim
abbrev Account := System Point Claim Standard Acts

inductive Field where
  | live (c : Claim) (d : Day)
  | release (c : Claim) (d : Day)
  | violation (c : Claim)
  deriving DecidableEq, Fintype

def Field.day : Field → Day
  | .live _ d | .release _ d => d
  | .violation c => filed c

def assignment (signature : Bool) : Parameter → Bool
  | .provision _ => true
  | .finding "signature" => signature
  | _ => false

/-- The violation questions concern the two actual filings. A release
tests effectiveness, distinct from the clerk recording the form. -/
def reading : Reading (Bool × Field) Point Claim Standard Acts where
  assignment s := assignment s.1
  point i := (i.1, i.2.day)
  test i := match i.2 with
    | .live c _ => .live (.due c)
    | .release c d => .counts c (i.1, next d)
    | .violation c => .barred () c
  output i := match i.2 with
    | .live c d => ⟨"live",[c.name,d.name]⟩
    | .release c d => ⟨"release",[c.name,d.name]⟩
    | .violation c => ⟨"violation",["Ada",c.name,(filed c).name]⟩

/-- The declared observation table, independent of the proposed explanation. -/
def expected : Bool × Field → Bool
  | (b, .live rent d) => d == first || !b
  | (_, .live repairs _) => true
  | (b, .release rent d) => d == first && b
  | (_, .release repairs _) => false
  | (_, .violation c) => c == rent

/-- Filing requires leave, held only on day two. Ada is the holder of
rent alone. A live rent claim allows its holder to release it with an
authentic signature. The filing rule is constant within each history. -/
def rules : Scheme Point Claim Standard Acts where
  frame s c := {t | s.2 = filed c ∧ t = (s.1, next s.2)}
  meets s _ n := {_x | n = .leave → s.2 = second}
  mandatory _ := {.leave}
  grants s c _ := {n | n = .due rent ∧ c = rent ∧ s.1 = true}
  requires s n t m := s.1 = t.1 ∧ n = .leave ∧ m = .leave

def stock (s : Point) : Set Standard :=
  {n | n ≠ .due rent ∨ s.2 = first ∨ s.1 = false}

theorem attainable : ∃ k ∈ rules.models, k.force = stock := by
  apply (Kind.force_bijective rules.frame id rules.grants rules.kind).surjOn
  constructor
  · rintro s n t m ⟨_,rfl,rfl⟩ _
    exact Or.inl (by decide)
  · rintro ⟨b,d⟩ c t ⟨⟨h,rfl⟩,reject⟩
    change d = filed c at h
    subst d
    cases c with
    | repairs => simp [stock, filed, next]
    | rent =>
      cases b with
      | false => simp [stock]
      | true => exact (reject ⟨.due rent, Or.inr (Or.inl rfl), rfl, rfl, rfl⟩).elim

theorem explains {k : Account} (hk : k ∈ rules.models) (h : k.force = stock) :
    reading.Agrees expected k := by
  rintro ⟨b, q⟩
  rw [Scheme.observed_iff hk, h]
  cases q with
  | live c d =>
    cases c <;> simp [reading, Scheme.witnesses, stock, Field.day, expected]
  | violation c =>
    cases c <;> simp [reading, Scheme.witnesses, stock, Field.day, expected, rules, filed]
  | release c d =>
    cases c <;> simp [reading, Scheme.witnesses, stock, Field.day, expected, rules, filed,
      and_assoc, and_left_comm, and_comm]
    exact fun _ hd ↦ Or.inl hd

/-- Prohibition on day one forces the otherwise unobserved leave rule.
The interpretation carries that rule forward even across an effective act. -/
theorem identifies {k : Account} (hk : k ∈ rules.models) (h : reading.Agrees expected k) :
    k.force = stock := by
  funext s
  obtain ⟨b,d⟩ := s
  ext n
  cases n with
  | due c =>
    have live : Standard.due c ∈ k.force (b,d) ↔ expected (b,.live c d) = true :=
      h (b,.live c d)
    rw [live]
    cases c <;> simp [expected, stock]
  | leave =>
    have ban := (h (b,.violation rent)).mpr rfl
    rw [Scheme.observed_iff hk] at ban
    obtain ⟨n, hn, hm, _⟩ := ban
    change n = Standard.leave at hm
    subst n
    exact iff_of_true (hk.1 (b,first) .leave (b,d) .leave ⟨rfl,rfl,rfl⟩ hn)
      (Or.inl (by decide))

theorem unique : ∃! k, k ∈ rules.models ∧ reading.Agrees expected k := by
  obtain ⟨k,hk,he⟩ := attainable
  refine ⟨k, ⟨hk, explains hk he⟩, ?_⟩
  rintro l ⟨hl, h⟩
  exact Kind.force_injective _ _ _ _ hl hk ((identifies hl h).trans he.symm)

/-- Even if all release answers are withheld and no particular rules are
assumed, the live balances and one violation force a barred effective act. -/
theorem forbidden_but_effective {k : Account}
    (step : (true,second) ∈ k.possible (true,first) rent)
    (seen : ∀ f ∈ [Field.live rent first, .live rent second, .violation rent],
      reading.test (true,f) ∈ k.observed (reading.point (true,f)) ↔ expected (true,f) = true) :
    rent ∉ (k.guidance (true,first) ()).choose {rent} ∧
    (true,second) ∈ k.recognized (true,first) rent := by
  have present : Standard.due rent ∈ k.force (true,first) :=
    (seen (.live rent first) (by simp)).mpr rfl
  have absent : Standard.due rent ∉ k.force (true,second) :=
    fun hn ↦ Bool.false_ne_true ((seen (.live rent second) (by simp)).mp hn)
  exact ⟨(seen (.violation rent) (by simp)).mpr rfl,
    k.recognized_of_change step fun eq ↦ absent (eq.symm ▸ present)⟩

/-- Check the domain and declared outputs before accepting any false answers.
An undeclared cell would otherwise read as false. -/
def check (m : Model) : Bool :=
  decide (∀ s, m.admissible.eval (reading.assignment s) = true) &&
  decide (∀ i, reading.output i ∈ m.outputs) &&
  decide (∀ i, reading.answers m i = expected i)

theorem check_iff (m : Model) :
    check m = true ↔ reading.Valid m ∧ reading.answers m = expected := by
  simp only [check, Bool.and_eq_true, decide_eq_true_eq, Reading.Valid, funext_iff]

theorem checked_unique (m : Model) (h : check m = true) :
    reading.Valid m ∧ ∃! k, k ∈ rules.models ∧ reading.Agrees (reading.answers m) k := by
  obtain ⟨valid, table⟩ := (check_iff m).mp h
  rw [table]
  exact ⟨valid, unique⟩

theorem represented (m : Model) (h : check m = true) : reading.Represents m rules :=
  ⟨(checked_unique m h).1, (checked_unique m h).2.exists⟩

/- Executable regression test. Parsing and elaborating this particular
book are outside the kernel proof above. Check that both named filings
are recorded and that the only free input is still the signature. -/
def source : String := include_str "../../books/registry.law"

#guard (Text.read source >>= Book.build).toOption.any fun m =>
  check m && (m.focus (m.outputs.map Wire.cell)).parameters == [.finding "signature"] &&
  [rent, repairs].all fun c =>
    let a : Atom := ⟨"recorded", ["Ada", c.name, (filed c).name]⟩
    m.outputs.contains a && [false,true].all fun b => m.run (assignment b) (.cell a)

end Realization.Registry
