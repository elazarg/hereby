import Law.Rules
import Law.History

/-! Development examples for the three designs. The US clauses are scoped exercises.
    The cooperative and all input records are fictional. -/
namespace Law.Development

namespace Direct

def quorum (present members : Nat) : Bool := present > members / 2

def mayAmend (served today priorUses : Nat) : Bool :=
  priorUses == 0 && served ≤ today && today - served ≤ 21

/-- Effective issue and a breach are independent questions. -/
def issue (stock : Nat) (fresh consulted : Bool) : Bool × Bool :=
  let effective := stock > 0 && fresh
  (effective, effective && !consulted)

end Direct

def majority : Test := .majority "members" "present"
def sitting : Effect := ⟨"the group present", .countsAs, "a quorum for business"⟩
def adjourn : Effect := ⟨"the smaller group", .may, "adjourn from day to day"⟩

def house : Book := [
  ⟨"US Constitution I.5.1 / quorum", majority, sitting⟩,
  ⟨"US Constitution I.5.1 / smaller group",
    .both (.someMember "members" "present") (.neg majority), adjourn⟩]

def amend : Effect := ⟨"the party", .may, "amend this pleading as of course"⟩
def pleading : Book := [
  ⟨"FRCP 15(a)(1)(A) / served pleading with no response required",
   .both (.stock "remaining amendments as of course" 1)
     (.within "service" "filing" 21), amend⟩]

def issued : Effect := ⟨"this issue", .countsAs, "a live voucher"⟩
def prohibited : Effect := ⟨"the steward", .mustNot, "issue this voucher"⟩
def canRedeem : Effect := ⟨"the holder", .may, "redeem this voucher"⟩
def cooperative : Book := [
  ⟨"Cooperative 1", .both (.stock "available vouchers" 1)
      (.fact "the identifier is fresh"), issued⟩,
  ⟨"Cooperative 2", .neg (.every "members" "consulted"), prohibited⟩,
  ⟨"Cooperative 3", .fact "the voucher is live", canRedeem⟩]

def examples := house ++ pleading ++ cooperative

def assembly (names present : List String) : World where
  roster x := if x == "members" then some names else none
  holds x p := if p == "present" then some (present.contains x) else none

def filing (service today remaining : Nat) : World where
  balance x := if x == "remaining amendments as of course" then some remaining else none
  day x := if x == "service" then some service else if x == "filing" then some today else none

/-- A bridge for comparison only. Making a live voucher an atom forces
    the book's caller to consult an independent source of state. -/
def voucher (s : History.Ledger) (id : String) (consulted : Bool) : World where
  roster g := if g == "members" then some ["Ada", "Bo"] else none
  holds x p := if p == "consulted" then some (x == "Ada" || consulted) else none
  judge q :=
    if q == "the identifier is fresh" then some (!(s.live ++ s.spent).contains id)
    else if q == "the voucher is live" then some (s.live.contains id) else none
  balance x := if x == "available vouchers" then some s.stock else none

def demo : List (String × Except String Finding) :=
  let empty : History.Ledger := { stock := 1 }
  let variations := [voucher empty "A" true, voucher empty "A" false]
  [("A quorum with 2 of 4 present", inquire house [assembly ["a","b","c","d"] ["a","b"]] sitting),
   ("Amendment on day 21, one use left", inquire pleading [filing 0 21 1] amend),
   ("Amendment on day 21, no uses left", inquire pleading [filing 0 21 0] amend),
   ("Issue takes effect under disputed consultation", inquire cooperative variations issued),
   ("Issue is prohibited under disputed consultation", inquire cooperative variations prohibited)]

end Law.Development
