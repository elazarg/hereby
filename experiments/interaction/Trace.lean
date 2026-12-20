import Protocol

/-! The external comparison gets a transition table for the translator
    and an independent list of expected observations from the history
    interpreter. None of the history answers enter the translated rules. -/
open Interaction Protocol Lean

deriving instance ToJson for Position, Edge, Machine

private def layer (l : Stage) : List Json :=
  l.histories.map fun h =>
    let roles := h.state.menus.map Prod.fst
    let here := fun t : l.Point => t.state.name == h.state.name
    Json.mkObj [
      ("position", toJson h.state),
      ("views", toJson (roles.map fun r => (r,(h.view r).reverse))),
      ("known", toJson (roles.filter fun r => l.knows r here h)),
      ("common", toJson (l.common roles here h))]

private def fixture (file : String) (editions : List (List String)) : IO (List Json) := do
  let source ← IO.FS.readFile s!"experiments/interaction/{file}.law"
  let b ← IO.ofExcept (Law.Text.read source)
  editions.mapM fun disabled => do
    let m ← IO.ofExcept (Protocol.compile b 10 disabled)
    let mut l := m.start
    let mut rows := #[]
    for _ in [:4] do
      rows := rows ++ (layer l).toArray
      l := l.step (m.moves l)
    unless l.entries.isEmpty do throw (IO.userError "fixture exceeds three moves")
    return Json.mkObj [("book",toJson file), ("disabled",toJson disabled),
      ("machine",toJson m), ("histories",toJson rows)]

def main : IO Unit := do
  let courier ← fixture "receipt" [[],["Name the desk"]]
  let applicant ← fixture "hearing" [[],["Closing notice"],["Grant notice"],
    ["Closing notice","Grant notice"]]
  IO.println (toJson (courier ++ applicant)).compress
