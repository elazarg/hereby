import Law.Support.Testimony

open Law.Support Law.Support.Testimony

namespace Example
open Law.Testimony

-- Fictional filing procedure. The labels describe the same notice.
def receipt : Claim String := .finding "received" true
def timely : Claim String := .finding "dispatch timely" true
def filed : Claim String := .effect "filing effective"
def review : Claim String := .effect "office must review"
def logEntry : Claim String := .effect "office must record attempt"

def rules : List (Clause String String) := [
  ⟨"review", [filed], review⟩,
  ⟨"filing", [receipt, timely], filed⟩,
  ⟨"receipt log", [receipt], logEntry⟩,
  ⟨"failed delivery log", [.finding "received" false], logEntry⟩,
  ⟨"unseeded cycle", [.effect "other"], .effect "other"⟩]

def statement (id : String) (received timely : Bool) : Statement :=
  ⟨id, id, ⟨1,1⟩, [("received",received),("dispatch timely",timely)]⟩

def file (p : Policy) : File :=
  ⟨p,[statement "desk" true false, statement "courier" false true],
    [⟨"courier","courier",⟨3,1⟩⟩]⟩

def rows : List Law.Rel.Row :=
  (Law.Inquiry.completions ["received","dispatch timely"]).map fun a => ⟨a,[]⟩

def showCase (name : String) (cases : List Account) (expected : Agreement) : IO Unit := do
  let traces := cases.map (run rules)
  let answer := agreement traces review
  unless answer == expected do throw (IO.userError name)
  IO.println s!"{name} ({cases.length}) — review {repr answer}, log {repr (agreement traces logEntry)}"

def test : IO Unit := do
  let f := file .together
  let raw := pool f 1 2
  let trace := run rules raw
  let grouped := accounts f 1 2 rows
  unless rows.length == 4 && grouped.length == 2 &&
      status trace "received" == .disputed && status trace "dispatch timely" == .disputed &&
      status trace "unreported" == .missing &&
      (trace.filter (·.head == logEntry)).length == 2 &&
      agreement [trace] (.effect "other") == .nowhere &&
      agreement (grouped.map (run rules)) logEntry == .everywhere do
    throw (IO.userError "ground retention, cycle or status")
  let programs := grouped.map (inputs rules)
  let first :: rest := programs | throw (IO.userError "no accounts")
  let common := derive (shared first rest)
  -- Add a shared last step to the shifting grounds for the log duty.
  let archive : Claim String := .effect "archive entry required"
  let finalRule : Entry String String := ⟨.clause "archive", [logEntry], archive⟩
  let allTraces := programs.map fun p => derive (finalRule :: p)
  unless allTraces.all (·.contains finalRule) &&
      agreement allTraces archive == .everywhere &&
      agreement [common] logEntry == .nowhere &&
      agreement [derive (shared (finalRule :: first) (rest.map (finalRule :: ·)))] archive == .nowhere
    do throw (IO.userError "shared last step mistaken for a shared proof")
  showCase "Pooled testimony" [raw] .everywhere
  showCase "Keep reports intact" grouped .nowhere
  showCase "Split reports" (accounts (file .apart) 1 2 rows) .sometimes
  showCase "Require all reports" (accounts (file .strict) 1 2 rows) .noAccounts
  let corrected := run rules (pool f 1 3)
  unless status corrected "received" == .affirmed && status corrected "dispatch timely" == .denied &&
      agreement [corrected] review == .nowhere do throw (IO.userError "withdrawal")
  let partialFile : File := ⟨.together,[⟨"partial","desk",⟨1,1⟩,[("received",true)]⟩],[]⟩
  let partials := (accounts partialFile 1 2 rows).map (run rules)
  unless partials.length == 2 && partials.all (fun t => status t "dispatch timely" == .missing)
    do throw (IO.userError "row assumption leaked into evidence")

end Example

namespace Exhaustive
abbrev R := Ground Nat Nat

-- Independent reference. Intersect every set closed under the ground rules.
def models := Law.Testimony.subsets [0,1,2]

def closed (p : List R) (m : List Nat) :=
  p.all fun r => !(r.needs.all m.contains) || m.contains r.head

def check (p : List R) : IO Unit := do
  let ms := models.filter (closed p)
  let supported := fun x => ms.all fun m => m.contains x
  let result := derive p
  let heads := result.map Ground.head
  unless !ms.isEmpty && [0,1,2].all (fun x => heads.contains x == supported x) &&
      p.all (fun r => result.contains r == r.needs.all supported) &&
      result.all p.contains do throw (IO.userError s!"mismatch {repr p}")

def test : IO Unit := do
  let candidates : List R := ([0,1,2].flatMap fun head =>
    (models.filter (·.length ≤ 2)).map fun needs => Ground.mk 0 needs head)
  let mut n := 0
  for r in candidates do
    for s in candidates do
      for t in candidates do
        check [r,s,t]
        n := n + 1
  IO.println s!"{n} ordered rule triples checked against closed sets"

end Exhaustive

#print axioms Law.Support.exact_support
#print axioms Law.Support.exact_ground
#print axioms Law.Support.localize
#print axioms Law.Support.pooled
#print axioms Law.Support.shared_support

def main : IO Unit := do
  Example.test
  Exhaustive.test
