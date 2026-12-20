import Law.Text

/-! Shared assertions and book loading for the native tests. -/
namespace Tests.Support

open Law

def expect (ok : Bool) (what : String) : IO Unit := do
  unless ok do throw (IO.userError what)

def get (r : Except String α) : IO α :=
  match r with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def parse (src : String) := (Text.read src).bind Book.build

def load (name : String) : IO Model := do
  get (parse (← IO.FS.readFile ("books/" ++ name ++ ".law")))

def answer (m : Model) (target : String) (o : Law.Options := {}) : IO (Decision Parameter) := do
  get (m.ask (← get (Text.atom target)) o)

def check (m : Model) (target result : String) (o : Law.Options := {}) : IO Unit := do
  let d ← answer m target o
  expect (d.render == result) s!"{target} expected {result}, received {d.render}"

def bad (v : Except String α) (msg : String) : IO Unit := do
  match v with
  | .ok _ => throw (IO.userError s!"expected rejection for {msg}")
  | .error e => expect (e.contains msg) s!"expected {msg}, received {e}"

def reject (src msg : String) : IO Unit := bad (parse src) msg

end Tests.Support
