import Law.Memory
import Law.Protocol
open Law.Procedure

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error msg => throw (IO.userError msg)

private def walk (s : State) (fuel : Nat) : IO (List State) := do
  let mut nodes := [s]
  for m in s.menu do
    for r in m.replies s do
      match fuel with
      | 0 => throw (IO.userError "one-use bound")
      | n+1 => nodes := nodes ++ (← walk (s.next m r) n)
  return nodes

private def read (s : String) := IO.FS.readFile ("trials/" ++ s)

#print axioms Law.Procedure.sufficient
#print axioms Law.Procedure.Related.within
#print axioms Law.Procedure.Related.cost

def main : IO Unit := do
  for name in ["unavailable","registry","referral","indirect","direct"] do
    let will := ["indirect","direct"].contains name
    let (p,s) ← get (prepare (← read (if will then "05/revised.rules" else "04/desk.rules"))
      (← read (if will then "05/will.fields" else "05/desk.fields"))
      (← read ("06/" ++ name ++ ".steps")) (if will then .sorts else .roles))
    let nodes ← walk s s.remaining.length
    let states := (nodes.map (compact p)).eraseDups
    let forget := fun x : State => {x with log := []}
    let blank := (nodes.map forget).eraseDups
    let loses := states.any fun a => states.any fun b =>
      forget a == forget b && (a.menu != b.menu || p.routes a != p.routes b)
    if loses != (name == "referral" || name == "direct") then
      throw (IO.userError ("unexpected information loss in " ++ name))
    for a in states do
      if a != compact p a then throw (IO.userError "not idempotent")
    IO.println s!"{name} — {nodes.length} histories, {states.length} with flags, {blank.length} with no history, changes permissions {loses}"
    if name == "direct" then
      let alt := p.text.replace "  after \"C\" returns \"yes\"" "  once established that \"C\" is in \"observers\""
      let (q,t) ← get (prepare (← read "05/revised.rules") (← read "05/will.fields") alt .sorts)
      let left ← get ((← get (s.play ⟨"C","declined"⟩)).play ⟨"A","no"⟩)
      let right ← get ((← get (t.play ⟨"C","declined"⟩)).play ⟨"A","no"⟩)
      unless left.records == right.records && left.log == right.log &&
          p.steps.map Step.name == q.steps.map Step.name &&
          cost p .know s == none && cost q .know t == some 3 &&
          cost p .know left == none && cost q .know right == some 1 do
        throw (IO.userError "single-condition change")
      IO.println "Changing just the access condition restores a three-step guarantee and one step after C declines and A answers no."
