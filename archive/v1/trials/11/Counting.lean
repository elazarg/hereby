import Law.Replication
open Law.Across Law.Rel Law.Register
#print axioms Law.Across.majority_iff
#print axioms Law.Across.duplicate_witnesses
#print axioms Law.Across.one_more_no
#print axioms Law.Across.same_decisions

def main : IO Unit := do
  let a := Atom.mk "right" ["R"]
  let h := Hit.mk "rule" [] a
  let row := fun hs => Report.mk ⟨[],[]⟩ [] hs
  let yes := row (some [h,h,h])
  let no := row (some [])
  for n in [0:9] do
    for k in [0:n+1] do
      let xs := List.replicate k yes ++ List.replicate (n-k) no
      unless (accepts .majority a xs == decide (k > n - k)) &&
          (accepts .every a xs == (n > 0 && k == n)) &&
          (accepts .some a xs == decide (k > 0)) &&
          !accepts .majority a (row none :: xs) do throw (IO.userError "threshold")
  IO.println "All 45 support counts through eight rows passed. Three proofs per positive row. Missing results block."
