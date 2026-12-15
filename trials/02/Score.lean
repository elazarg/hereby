import TrialTwo

open TrialTwo TrialTwo.Flag

#eval show IO Unit from do
  smoke
  let mut n := 0
  for r in routes do
    let e := {bad with facts := deprived :: process :: r}
    unless direct 4 e == .noDefectFoundHere do throw (IO.userError "route")
    unless direct 4 {e with facts := deprived :: r} == .procedureMissing do
      throw (IO.userError "shared condition")
    unless direct 4 {e with facts := process :: r} == .outside do
      throw (IO.userError "scope")
    for f in r do
      unless direct 4 {e with facts := e.facts.erase f} == .noListedGround do
        throw (IO.userError s!"omitted prerequisite {repr f}")
      n := n+1
  unless direct 9 good == .outside do throw (IO.userError "foreign record")
  unless direct 4 {good with facts := good.facts ++ [diseasePrevention], convictionDay := 7}
      == .noDefectFoundHere do throw (IO.userError "overlapping grounds")
  IO.println s!"Direct comparator: {routes.length} minimal routes, {n} individual deletions."
#print axioms TrialTwo.anyPerson
#print axioms TrialTwo.lostDistinction
#print axioms TrialTwo.orderMatters
