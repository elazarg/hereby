/- Research probes only. No dependency on a legal interpreter.
   Each construction specifies which queries the observation must preserve. -/
namespace Distinguish

variable {L O A : Type}

/-- A complete test for whether an answer can be recovered on the image
    of a proposed representation. No default for impossible observations. -/
theorem recoverable (observe : L → O) (query : L → A) :
    (∃ answer : {o // ∃ l, observe l = o} → A,
      ∀ l, answer ⟨observe l, l, rfl⟩ = query l) ↔
    ∀ l m, observe l = observe m → query l = query m := by
  constructor
  · rintro ⟨f,h⟩ l m e
    rw [← h l, ← h m]
    exact congrArg f (Subtype.ext e)
  · intro h
    refine ⟨fun x => query (Classical.choose x.property), fun l => ?_⟩
    exact h _ l (Classical.choose_spec (show ∃ x, observe x = observe l from ⟨l,rfl⟩))

namespace Charter

structure Law where
  cyHoldsClaim : Bool
  empowered : Bool

-- One observable choice. The promise is in force before any intervention.
def compliant (_ : Law) (filed : Bool) := !filed
def titleChanged (l : Law) (filed : Bool) := l.empowered && filed
def compliantAfterCyRelease (l : Law) (filed : Bool) := !filed || l.cyHoldsClaim

theorem sameActsDifferentTitle :
    ∃ l m, compliant l = compliant m ∧ titleChanged l true ≠ titleChanged m true :=
  ⟨⟨true,true⟩, ⟨true,false⟩, rfl, by decide⟩

theorem sameActsAndTitleDifferentRelease :
    ∃ l m, compliant l = compliant m ∧ titleChanged l = titleChanged m ∧
      compliantAfterCyRelease l true ≠ compliantAfterCyRelease m true :=
  ⟨⟨true,true⟩, ⟨false,true⟩, rfl, rfl, by decide⟩

end Charter

namespace Correlation

variable {X Y : Type}

/-- A reading fixes answers across multiple inputs. X could be cases,
    histories, proposed amendments or queries about the same event. -/
abbrev Family (X Y : Type) := (X → Y) → Prop

def point (s : Family X Y) (x : X) (y : Y) := ∃ f, s f ∧ f x = y

def mix (s : Family X Y) : Family X Y := fun f => ∀ x, point s x (f x)

theorem sameObservations (s : Family X Y) : point (mix s) = point s := by
  funext x y
  apply propext
  constructor
  · rintro ⟨f,h,rfl⟩
    exact h x
  · rintro ⟨f,h,rfl⟩
    exact ⟨f, fun _ => ⟨f,h,rfl⟩, rfl⟩

/-- Pointwise reconstruction is lossless exactly when independently
    mixing the observed answers cannot produce a spurious reading. -/
theorem exact_iff (s : Family X Y) :
    mix s = s ↔ ∀ f : X → Y, (∀ x, ∃ g, s g ∧ g x = f x) → s f := by
  constructor
  · intro e f h
    exact (congrFun e f).mp h
  · intro h
    funext f
    exact propext ⟨h f, fun hf _ => ⟨f,hf,rfl⟩⟩

/-- Even the answer to *every* joint test of any two inputs may lose
    a single restriction involving three inputs. -/
structure Triple where
  a : Bool
  b : Bool
  c : Bool
  deriving DecidableEq

def even (x : Triple) := (x.a ^^ x.b ^^ x.c) = false

theorem pairwiseInsufficient :
    (∀ a b : Bool, even ⟨a,b,a ^^ b⟩ ∧ even ⟨a,a ^^ b,b⟩ ∧ even ⟨a ^^ b,a,b⟩) ∧
    ¬even ⟨true,true,true⟩ := by
  unfold even
  decide

-- Reuse the two proposal columns in docs/FRAMEWORKS.md §7 as data.
-- Unit is one hundredth of the monetary unit in that table.
def proposal (reading bill381 : Bool) : Nat :=
  match reading, bill381 with
  | false,false => 638800
  | false,true => 695300
  | true,false => 700050
  | true,true => 784800

def coupled : Family Bool Nat := fun f => ∃ r, f = proposal r
def dominates (s : Family Bool Nat) := ∀ f, s f → f false ≤ f true

theorem rankingLost :
    point (mix coupled) = point coupled ∧ dominates coupled ∧ ¬dominates (mix coupled) := by
  refine ⟨sameObservations _,?_,?_⟩
  · rintro _ ⟨r,rfl⟩
    cases r <;> decide
  · intro h
    have bad := h (fun x => proposal (!x) x) (fun x => ⟨proposal (!x),⟨!x,rfl⟩,rfl⟩)
    exact (by decide : ¬700050 ≤ 695300) bad

end Correlation

namespace Agency

variable {World Move Signal : Type}

/-- A single decision under imperfect information. Every observed signal
    needs a move that works throughout that information class. -/
theorem guaranteed_iff (see : World → Signal) (ok : World → Move → Prop) :
    (∃ policy : Signal → Move, ∀ w, ok w (policy (see w))) ↔
      ∀ s, ∃ m, ∀ w, see w = s → ok w m := by
  constructor
  · rintro ⟨p,h⟩ s
    exact ⟨p s,fun w e => e ▸ h w⟩
  · intro h
    exact ⟨fun s => Classical.choose (h s),fun w => Classical.choose_spec (h (see w)) w rfl⟩

def wins (staffed visit : Bool) := staffed = visit

theorem roster :
    (∀ w, ∃ m, wins w m) ∧ (∃ p : Bool → Bool, ∀ w, wins w (p w)) ∧
    ¬(∃ p : Unit → Bool, ∀ w, wins w (p ())) := by
  refine ⟨fun w => ⟨w,rfl⟩,⟨id,fun _ => rfl⟩,?_⟩
  rintro ⟨p,h⟩
  exact Bool.false_ne_true ((h false).trans (h true).symm)

end Agency

#print axioms recoverable
#print axioms Correlation.rankingLost
#print axioms Correlation.pairwiseInsufficient
#print axioms Agency.guaranteed_iff
#print axioms Agency.roster

end Distinguish
