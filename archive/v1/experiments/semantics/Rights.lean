/- Three different queries about a fictional right to review.
   Both people are eligible. There is one office and one filing opportunity.
   The office always accepts papers at the staffed desk. -/
namespace Rights

inductive Person where | jo | sam
  deriving DecidableEq

inductive Act where | accept | review | grant
  deriving DecidableEq

-- One fixed duty bearer (the office). Owed to a person, on filing.
structure Rules where
  owes : Person → Act → Prop

def claim (law : Rules) (who : Person) (what : Act) := law.owes who what

def directReview (law : Rules) := ∀ p, claim law p .review

-- World is the staffed desk. A person observes a signal and chooses once.
abbrev Environment := Person → Bool → Bool

def canFile (env : Environment) (p : Person) :=
  ∃ choose : Bool → Bool, ∀ staffed, choose (env p staffed) = staffed

def exercisable (law : Rules) (env : Environment) :=
  ∀ p, claim law p .review ∧ canFile env p

def charter : Rules := ⟨fun _ a => a = .review⟩
def posted : Environment := fun _ desk => desk
def uneven : Environment
  | .jo => id
  | .sam => fun _ => false

theorem rightWithoutOutcome :
    directReview charter ∧ ¬claim charter .sam .grant :=
  ⟨fun _ => rfl, by intro h; cases h⟩

theorem postedAccess : exercisable charter posted :=
  fun _ => ⟨rfl,id,fun _ => rfl⟩

theorem differentAccess :
    directReview charter ∧ canFile uneven .jo ∧ ¬canFile uneven .sam := by
  refine ⟨fun _ => rfl,⟨id,fun _ => rfl⟩,?_⟩
  rintro ⟨f,h⟩
  exact Bool.false_ne_true ((h false).symm.trans (h true))

theorem noRulesOnlyTest :
    ¬∃ test : Rules → Prop, ∀ law env, test law ↔ exercisable law env := by
  rintro ⟨test,h⟩
  have base := (h charter posted).mpr postedAccess
  exact differentAccess.2.2 (((h charter uneven).mp base .sam).2)

-- A designer can quantify over a specified class of environments.
def robust (assumptions : Environment → Prop) (law : Rules) :=
  (∃ env, assumptions env) ∧ ∀ env, assumptions env → exercisable law env

-- The signal need not be the desk label. Any known one-to-one binary
-- signal works, since the person may invert its encoding.
theorem robustForInformativeSignals :
    robust (fun env => ∀ p, env p false ≠ env p true) charter := by
  refine ⟨⟨posted,fun _ => Bool.false_ne_true⟩,?_⟩
  intro env visible p
  refine ⟨rfl,fun x => decide (x = env p true),?_⟩
  intro staffed
  cases staffed <;> simp [visible p]

#print axioms noRulesOnlyTest
#print axioms robustForInformativeSignals
end Rights
