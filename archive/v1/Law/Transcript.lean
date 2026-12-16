import Law.Transfer

namespace Law.Transcript
open Law.Continuations Law.Draft

abbrev printable := Law.English.printable

/-- Keep data lines tagged even when their text resembles a control line. -/
def read (src : String) (s : Nat) (q : Script) : Except String (List String) := do
  let t := (src.dropSuffix "\n").toString
  unless (t.splitOn "\n").all printable do throw "unsupported display character"
  let m ← Law.Transfer.decode t
  unless m.states.contains s do throw "unknown state"
  let mut result := []
  let mut i := s
  for a in q do
    unless m.menu.contains a do throw "unknown action"
    let e := m.act i a
    result := result ++ [s!"State {i}"] ++ (m.see i).map ("  Report " ++ ·) ++
      ["  On " ++ quote a ++ ((e.reply.map (fun r => " reply " ++ quote r)).getD " refuse")]
    i := e.next
  return result ++ [s!"State {i}"] ++ (m.see i).map ("  Report " ++ ·)

end Law.Transcript
