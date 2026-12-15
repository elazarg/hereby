import Law.Statements
open Law.Testimony
open Law.Rel (Row)

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

def check (x : Bool) (msg : String) : IO Unit :=
  unless x do throw (IO.userError msg)

def read (s : String) := IO.FS.readFile ("trials/07/" ++ s)
def denies (r : Row) := r.hits.isEmpty
def failed (x : Except String α) := match x with | .error _ => true | _ => false

/-- A slower calculation enumerating collections of statements to retain.
    The main evaluator searches records and never needs this powerset. -/
def direct (ss : List Statement) (rs : List Row) :=
  let all := (subsets ss).filter fun us => rs.any fun r => us.all (accepts r)
  let maximal := all.filter fun us =>
    !all.any (fun vs => us.length < vs.length && us.all vs.contains)
  rs.filter fun r => maximal.any fun xs => xs.all (accepts r)

def settings (ss : List Statement) (rs : List Row) : IO Unit := do
  let some st := ss.head? | throw (IO.userError "empty")
  let part := ss ++ [ {st with id := "3",claims := [("timely",true)]},
    {st with id := "4",claims := [("resident",true)]},
    {st with id := "5",claims := [("timely",false)]}]
  let mut n := 0
  for xs in subsets part do
    for worlds in (subsets rs).filter (!·.isEmpty) do
      for p in [Policy.strict,.together,.apart,.requireSource "Office"] do
        let us := units p xs
        let allowed := worlds.filter (fun r => (us.filter (required p)).all (accepts r))
        let answer := resolve p xs worlds
        check (answer == direct us allowed && answer == resolve p xs.reverse worlds) "direct search"
        n := n+1
  IO.println s!"{n} policy and evidence combinations matched direct search and reversed input."

#print axioms Law.Testimony.frontier_iff
#print axioms Law.Testimony.no_leak
#print axioms Law.Testimony.prospective
#print axioms Law.Testimony.injective

def main : IO Unit := do
  let rules ← read "grant.rules"
  let record ← read "grant.record"
  let text ← read "grant.statements"
  let d ← get (prepare rules record text)
  let f := d.source.doc
  let whole := d.atTime 2 2
  let xs := whole.current
  check (f.text ++ "\n" == text && whole.conflicts == [xs] && whole.retained.length == 2 &&
    whole.retained.all denies) "bundle conflict"
  let apart := resolve .apart xs d.rows
  check (apart.length == 4 && (apart.filter (!denies ·)).length == 1 &&
    (resolve .strict xs d.rows).isEmpty) "strict and split"
  let trusted := resolve (.requireSource "Office") xs d.rows
  check (trusted.length == 1 && trusted.all (fun r => r.answers.lookup "timely" == some true)) "source"
  let some first := xs.head? | throw (IO.userError "no statement")
  let copy := {first with id := "copy"}
  check (resolve .together (copy :: xs) d.rows == whole.retained) "duplicate"
  let extra := {first with id := "second",claims := [("timely",false)]}
  check ((resolve (.requireSource "Office") [first,extra] d.rows).isEmpty) "authority disagrees"
  let one := {first with claims := [("timely",true)]}
  let two := {first with id := "two",claims := [("resident",true)]}
  let noGrant := d.rows.filter denies
  check ((clashes noGrant [one,two]) == [[one,two]]) "conflict through a constraint"
  IO.println "Whole 0/2 grants, split 1/4, strict blocked, named source 0/1. Duplicate did not break the tie."
  let retro ← get (prepare rules record (← read "correction.statements"))
  let later ← get (prepare rules record (← read "move.statements"))
  for day in [1:8] do
    for known in [1:8] do
      for (ex,when) in [(retro,decide (known ≥ 5)),(later,decide (known ≥ 5 ∧ day ≥ 5))] do
        let [r] := (ex.atTime day known).retained | throw (IO.userError "unique")
        check ((!denies r) == when) "time"
  IO.println "98 combinations of effective date and filing cutoff distinguish correction and move."
  let r := retro.source.doc.text
  for (old,new) in [("by \"Office\" recorded 5 effective from 1\n  Yes", "by \"Other\" recorded 5 effective from 1\n  Yes"),
      ("Retract \"One\" by \"Office\"","Retract \"One\" by \"Other\""),
      ("Retract \"One\"","Retract \"Ghost\""),("recorded 5","recorded 0"),
      ("\"resident\"","\"timely\""),("timely","unknown"),("Correction","One"),("Yes","yes")] do
    let changed := r.replace old new
    let ok := !failed (prepare rules record changed)
    check (ok == old.startsWith "by") old
  IO.println "Seven invalid edits rejected. A different source may make a new statement."
  settings xs d.rows
