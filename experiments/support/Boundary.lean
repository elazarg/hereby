import Law.Support.Testimony

/-! Locality of derivation can fail for the combined procedure that first
    selects accounts. A new statement disputes only an unrelated finding,
    but the previous source bundled it with a relevant finding. -/
namespace Boundary
open Law.Support.Testimony Law.Testimony

def rules : List (Clause String String) :=
  [⟨"review rule", [.finding "signed" true], .effect "review required"⟩]

def clerk : Statement :=
  ⟨"s1", "clerk", ⟨1,1⟩, [("signed",true), ("blue ink",true)]⟩

def witness : Statement :=
  ⟨"s2", "witness", ⟨2,2⟩, [("blue ink",false)]⟩

def rows : List Law.Rel.Row :=
  (Law.Inquiry.completions ["signed","blue ink"]).map fun a => ⟨a,[]⟩

def review (xs : List Account) :=
  agreement (xs.map (run rules)) (.effect "review required")

def check : IO Unit := do
  let file : File := ⟨.together,[clerk,witness],[]⟩
  let before := accounts file 1 1 rows
  let after := accounts file 2 2 rows
  let split := accounts {file with policy := .apart} 2 2 rows
  unless review before == .everywhere && review after == .sometimes &&
      review split == .everywhere && review [pool file 2 2] == .everywhere do
    throw (IO.userError "unexpected account selection")
  -- No statement denies the signature. Rejecting the clerk's report
  -- removes the only positive ground, even in a row assuming signature.
  unless after.any (fun a => a.row.any (fun r => r.answers.lookup "signed" == some true)
      && status (run rules a) "signed" == .missing) do
    throw (IO.userError "expected a missing ground under whole-report selection")
  IO.println "Disputing ink color changes review from all accounts to some under whole-report selection."

end Boundary

def main : IO Unit := Boundary.check
