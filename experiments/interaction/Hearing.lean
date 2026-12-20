import Protocol

/-! Knowledge of the menu, the end of proceedings and a grant.
    Test the whole layer before dropping completed histories. -/
open Law Interaction Interaction.Protocol

namespace Hearing

private def determined (l : Protocol.Stage) (answer : Position → Bool) : Bool :=
  l.histories.all fun h =>
    l.knows "Applicant" (fun t => answer t.state == answer h.state) h

-- Reversing who receives the notice or what the notice says can leave
-- the partition of histories unchanged. Check the actual words and moves.
private def checkNotice (closing grant : Bool) (h : History Position String String (List String))
    (expected : String) (earlier : List (String × List String)) : Except String Unit := do
  let ended := expected != "reserved"
  let granted := expected == "granted"
  let signals := [(closing && ended,"ended"),(grant && granted,"grantNotice")].filterMap
    fun (sent,s) => if sent then some s else none
  unless h.state.name == expected && h.state.terminal == ended &&
      h.state.outcomes == (if granted then ["grantIssued"] else []) &&
      h.state.menus.lookup "Applicant" == some ["wait"] &&
      h.view "Applicant" == ("wait",signals) :: earlier do
    throw s!"incorrect disposition or notice at {expected}"

def check (b : Book) : Except String Unit := do
  for closing in [true,false] do
    for grant in [true,false] do
      let repeal := [(closing,"Closing notice"),(grant,"Grant notice")].filterMap
        fun (enabled,label) => if enabled then none else some label
      let m ← Protocol.compile b 4 repeal
      let first := m.start.step (m.moves m.start)
      let later := first.step (m.moves first)
      let orders := [("grant","granted"),("dismiss","dismissed"),("reserve","reserved")]
      unless first.entries.length == orders.length do throw "expected three choices"
      for (action,result) in orders do
        let [h] := first.entries.filter (fun t => t.view "Panel" == [(action,[])])
          | throw s!"wrong panel view for {action}"
        checkNotice closing grant h result []
      let [last] := later.entries | throw "only the reserved matter may continue"
      unless last.view "Panel" == [("wait",[]),("reserve",[])] do throw "unexpected hearing"
      checkNotice closing grant last "granted" [("wait",[])]
      unless determined first (·.terminal) == closing &&
          determined first (·.outcomes.contains "grantIssued") == grant do
        throw s!"wrong knowledge of end or grant with notices disabled {repeal}"

end Hearing

def main : IO Unit := do
  let source ← IO.FS.readFile "experiments/interaction/hearing.law"
  IO.ofExcept (Text.read source >>= Hearing.check)
  IO.println "Hearing passed. Four notice policies distinguish knowing the menu, the end and the grant."
