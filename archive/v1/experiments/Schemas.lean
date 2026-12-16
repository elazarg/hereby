/-!
Second design, tested on material which by now is development data.
The shared part is small: nonempty lists, English publication, typed
attribution, and a first matching occurrence in an ordered history.
-/
namespace Schemas

structure Body (α : Type) where
  first : α
  rest : List α := []
  deriving DecidableEq, Repr

def Body.items (b : Body α) := b.first :: b.rest

/-- A library gives each typed term exactly one printable line. -/
structure Wording (α : Type) where
  heading : String
  say : α → String
  parse : String → Option α
  clean : '\n' ∉ heading.toList
  single : ∀ x, '\n' ∉ (say x).toList
  inverse : ∀ x, parse (say x) = some x

def render (w : Wording α) (b : Body α) :=
  String.intercalate (String.singleton '\n') (w.heading :: b.items.map w.say)

def readLines (s : String) := (s.split '\n').toList.map String.Slice.copy

theorem renderedLines (w : Wording α) (b : Body α) :
    readLines (render w b) = w.heading :: b.items.map w.say := by
  have clean : ∀ s ∈ w.heading :: b.items.map w.say, '\n' ∉ s.toList := by
    intro s h
    rcases List.mem_cons.mp h with rfl | tail
    · exact w.clean
    · obtain ⟨x, _, rfl⟩ := List.mem_map.mp tail
      exact w.single x
  exact (String.toList_split_intercalate clean).trans (by simp)

def readBody (w : Wording α) (s : String) : Option (Body α) := do
  let heading :: first :: tail := readLines s | none
  guard (heading == w.heading)
  return ⟨← w.parse first, ← tail.mapM w.parse⟩

private theorem parseItems (w : Wording α) (l : List α) :
    (l.map w.say).mapM w.parse = some l := by
  induction l with
  | nil => rfl
  | cons a l ih => simp [List.mapM_cons, w.inverse, ih]

/-- Total on all terms in the given library. No admission check on the document. -/
theorem read_render (w : Wording α) (b : Body α) :
    readBody w (render w b) = some b := by
  cases b
  simp only [readBody, renderedLines, Body.items, List.map_cons, w.inverse, parseItems]
  simp [guard]

theorem injective (w : Wording α) {a b : Body α} (eq : render w a = render w b) : a = b := by
  have h := congrArg (readBody w) eq
  rw [read_render, read_render] at h
  exact Option.some.inj h

/-- A reusable operation on evidence, with the matching position as a witness. -/
def trigger (test : Atom → Subject → Event → Bool) (rule : Body Atom)
    (who : Subject) (log : List Event) : Option Nat :=
  ((log.zipIdx).find? fun p => rule.items.all (fun a => test a who p.1)).map Prod.snd

/-- No roster, decision, or observed event is needed to bear a standing right. -/
structure RightOf (Subject Freedom : Type) where
  bearer : Subject
  object : Freedom
  deriving Repr, DecidableEq

def protects [DecidableEq Freedom] (rights : Body Freedom) (claim : RightOf Person Freedom) :=
  rights.items.contains claim.object

theorem allBearers [DecidableEq Freedom] (rights : Body Freedom) (p r : Person) (f : Freedom) :
    protects rights ⟨p,f⟩ = protects rights ⟨r,f⟩ := rfl

namespace Sale

inductive Condition where
  | reference | rejection | arrival
  deriving DecidableEq, Repr

def words : Wording Condition where
  heading := "CISG 17. For each offer, it ends at the first event meeting all the conditions below."
  say
    | .reference => "  The communication concerns this offer."
    | .rejection => "  The communication is a rejection."
    | .arrival => "  The communication reaches the offeror."
  parse
    | "  The communication concerns this offer." => some .reference
    | "  The communication is a rejection." => some .rejection
    | "  The communication reaches the offeror." => some .arrival
    | _ => none
  clean := by decide +kernel
  single := by intro x; cases x <;> decide +kernel
  inverse := by intro x; cases x <;> decide +kernel

def terms : Body Condition := ⟨.reference, [.rejection, .arrival]⟩
end Sale

namespace Pleading

inductive Condition where
  | afterService | timely
  deriving DecidableEq, Repr

def words : Wording Condition where
  heading := "FRCP 15(a)(1)(A). For each served pleading requiring no response, the first attempted amendment meeting all these conditions uses the one opportunity as of course."
  say
    | .afterService => "  Filing is on or after service."
    | .timely => "  Filing is no later than 21 counted days after service."
  parse
    | "  Filing is on or after service." => some .afterService
    | "  Filing is no later than 21 counted days after service." => some .timely
    | _ => none
  clean := by decide +kernel
  single := by intro x; cases x <;> decide +kernel
  inverse := by intro x; cases x <;> decide +kernel

def terms : Body Condition := ⟨.afterService, [.timely]⟩
def test (a : Condition) (served filed : Nat) : Bool :=
  match a with
  | .afterService => served ≤ filed
  | .timely => filed ≤ served + 21

end Pleading

namespace Declaration

inductive Freedom where
  | peacefulAssembly | association
  deriving DecidableEq, Repr

def words : Wording Freedom where
  heading := "UDHR 20(1). Every person has the following rights."
  say
    | .peacefulAssembly => "  Freedom of peaceful assembly."
    | .association => "  Freedom of association."
  parse
    | "  Freedom of peaceful assembly." => some .peacefulAssembly
    | "  Freedom of association." => some .association
    | _ => none
  clean := by decide +kernel
  single := by intro x; cases x <;> decide +kernel
  inverse := by intro x; cases x <;> decide +kernel

def rights : Body Freedom := ⟨.peacefulAssembly, [.association]⟩

end Declaration
end Schemas
