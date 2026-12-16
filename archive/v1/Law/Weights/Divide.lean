import Law.Weights.Judgments

/-! A reading that leaves a result unsettled stands for several complete
    readings, and nobody has said how its weight is divided among them.
    Dividing each such reading turns a question about unsettled results
    into the question already answered for settled ones. No rule for
    conditioning on an unsettled observation has to be chosen. -/
namespace Law.Weights
open Law.Book (Verdict)

/-- The parts of the divided readings. Each part settles every listed
    result and remembers the reading it came from. -/
structure Division where
  parent : List Nat
  results : List (List Bool)
  deriving Repr, DecidableEq

def Division.n (d : Division) : Nat := d.parent.length

/-- The parts in which the listed result at position `i` holds. -/
def Division.result (d : Division) (i : Nat) : Event :=
  fun part => (d.results.getD i []).getD part false

/-- The parts of one original reading. -/
def Division.reading (d : Division) (r : Nat) : Event :=
  fun part => d.parent[part]? == some r

/-- Divide `n` readings by the listed results. A reading with `k` of them
    unsettled gives `2 ^ k` parts. The parts treat unsettled results as
    unrelated. A relation between two of them has to be stated as a
    judgment. -/
def divide (n : Nat) (results : List (Nat → Verdict)) : Except String Division := do
  let mut parent := []
  let mut columns : List (List Bool) := results.map fun _ => []
  for r in List.range n do
    let verdicts := results.map (· r)
    if verdicts.any (· == .pending) then throw s!"reading {r + 1} is pending"
    let unsettled := (verdicts.filter (· == .unresolved)).length
    for choice in List.range (2 ^ unsettled) do
      let mut bit := 0
      let mut row := []
      for v in verdicts do
        if v == .unresolved then
          row := row ++ [choice.testBit bit]
          bit := bit + 1
        else
          row := row ++ [v == .yes]
      parent := parent ++ [r]
      columns := (columns.zip row).map fun (column,b) => column ++ [b]
  return ⟨parent,columns⟩

/-- The weights of the original readings, stated exactly. The division of
    each weight among its parts stays free. -/
def Division.weights (d : Division) (source : String) (weights : List Nat) :
    Except String (List Judgment) :=
  weights.zipIdx.mapM fun (w,r) =>
    Judgment.share s!"reading {r + 1} has weight {w}" source d.n (d.reading r) (fun _ => true)
      .equal w weights.sum

end Law.Weights
