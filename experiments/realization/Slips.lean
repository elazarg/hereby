import Reports
import Law.Text

/-! Every two closures allow the same slip. Nevertheless the slip
can guide a choice from all three desks. -/

namespace Realization.Slips
open Law Normative

inductive Desk where
  | A | B | C
  deriving DecidableEq

open Desk

def desks := [A, B, C]

def slips : Reports Desk Desk where
  replies s := desks.filter (· != s)
  total s := by cases s <;> decide

def silent : Reports Desk Unit := ⟨fun _ ↦ [()], by simp⟩
def safe (s a : Desk) : Expr Unit := .lit (a != s)
def env : Unit → Bool := fun _ ↦ false

/-- A slip leaves any given pair of closures possible, just as silence does. -/
theorem pair (s t : Desk) :
    slips.channel.Together {s,t} ↔ silent.channel.Together {s,t} := by
  have common : ∃ i ∈ desks, i ∈ slips.replies s ∧ i ∈ slips.replies t := by
    cases s <;> cases t <;> decide
  obtain ⟨i, _, h, g⟩ := common
  exact iff_of_true ⟨i, Set.pair_subset h g⟩ ⟨(), fun _ _ ↦ List.mem_singleton_self _⟩

/-- On the full menu the courier can always go to the named desk.
Without the slip every proposed desk is blocked somewhere. -/
theorem separates :
    (slips.policy safe desks desks).eval env = true ∧
    (silent.policy safe desks desks).eval env = false := by
  rw [Reports.eval_iff, Bool.eq_false_iff, ne_eq, Reports.eval_iff]
  constructor
  · intro i _
    refine ⟨i, by cases i <;> simp [desks], fun s hs ↦ ?_⟩
    exact (List.mem_filter.mp hs.2).2
  · intro works
    obtain ⟨a, ha, ok⟩ := works () ⟨A, by simp [desks], List.mem_singleton_self _⟩
    have h := ok a ⟨ha, List.mem_singleton_self _⟩
    simp [accepted, safe, Expr.eval] at h

/-- Restrict the file and the menu to A and B. A slip naming C no
longer helps. Hence there is no priority order per slip enforcing
compliance on every feasible menu. -/
theorem no_objective : ¬ ∃ R, slips.channel.AlignedObjective (accepted safe env) R := by
  rw [← Reports.full_information_iff]
  intro preserves
  have ok := preserves [A,B] [A,B] (by decide)
  have bad : (slips.policy safe [A,B] [A,B]).eval env = false := by decide
  exact Bool.false_ne_true (bad.symm.trans ok)

/- Compare every expanded row with the cases prepared from the source.
The two positive findings name the blocked desk and the slip. -/
def name : Desk → String
  | A => "A" | B => "B" | C => "C"

def slipBit : Desk → String
  | A => "x" | B => "y" | C => "z"

def matchesRow (s i : Desk) (c : Choice.Case) : Bool :=
  c.facts.contains (.finding (name s).toLower) && c.facts.contains (.finding (slipBit i)) &&
  c.facts.length == 2 && c.reports == [⟨"hint", [name i]⟩] &&
  desks.all fun a ↦ c.good.contains ⟨"safe", [name a]⟩ == (safe s a).eval env

def source : String := include_str "slips.law"

#guard (do
  let m ← (Text.read source >>= Book.build)
  let p ← Choice.prepare m "safe" ["hint", "known"]
  let rows := slips.rows desks
  return p.menu.length == desks.length && p.cases.length == rows.length &&
    rows.all fun (s,i) ↦ p.cases.any (matchesRow s i)).toOption == some true

end Realization.Slips
