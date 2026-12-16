import Law.Probes
open Law.Probes

def clauses (m : Draft) :=
  match m.who with
  | "Either" => [["Tal"],["Noa"]]
  | "Both" => [["Tal","Noa"]]
  | name => [[name]]

def check (ok : Bool) (msg : String) : IO Unit := unless ok do throw (IO.userError msg)

def best (ts : List Translation) (qs : List Nat) (witness : List Nat) : IO Unit := do
  let some solution := (problem qs).minimum ts | throw (IO.userError "no adaptive solution")
  let k := solution.cost
  check (k == witness.length && table ts witness == ts.length) "fixed witness"
  check (static ts qs (k-1) < ts.length) "insufficient lower bound"
  IO.println s!"{ts.length} drafts, {qs.length} possible questions. Adaptive and fixed both {k}. Fixed witness {witness}."

def main (args : List String) : IO Unit := do
  let drafts := initial ++ ["Either","Both"].flatMap variations
  let .ok ts := drafts.mapM (fun d => evaluate d (clauses d))
    | throw (IO.userError "failed translation")
  if args == ["table"] then
    IO.println (String.intercalate "\n---\n" (ts.map publish))
    return
  let old := List.range 6
  check (table ts old == 13) "single-recipient answers"
  let tied := (ts.filter (·.draft.who == "Both"))
  check (table tied old == 1 && (problem old).settled tied == false) "missing joint probe"
  IO.println "Single deliveries give only 13 answer patterns for 16 drafts. All four both-required timings coincide."
  let qs := List.range 10
  best (ts.take 8) qs [0,7,8]
  best ts qs [0,3,7,8]
  check (table ts [0,3,7,8] == 16) "four-bit code"
  for target in ts do
    for q in [0,3,7,8] do
      let others := [0,3,7,8].erase q
      check (ts.any fun other => other.draft != target.draft &&
        (others.all fun i => target.answers[i]? == other.answers[i]?)) "lost bit"
  IO.println "All 16 possible four-answer patterns occur. No spare answers to detect a new reading."
