import Law.Choice
import Law.Text

/-! Search visits and report depth are different costs. The district
    decides which register a clerk may safely consult second. -/
namespace Tests.Inquiry

open Law

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError s!"inquiry failure · {what}")

private def get [ToString ε] : Except ε α → IO α
  | .ok x => pure x
  | .error e => throw (IO.userError (toString e))

private def stopped (p : Choice.Problem) (limit depth : Nat) : IO Unit := do
  match p.inquireWith limit with
  | .ok _ => throw (IO.userError s!"expected an inquiry state limit at {limit}")
  | .error e =>
    let why := Failure.limit .search "inquiry states" (limit+1) limit
    expect (e == why.under s!"inquiry depth {depth}") e.render

private def replay (p : Choice.Problem) (tree : Choice.Inquiry) : IO Unit := do
  expect (p.valid 2 tree && !p.valid 1 tree) "claimed depth"
  let .ask "district" branches := tree | throw (IO.userError "district must be requested first")
  expect (branches.length == 2) "lost a district"
  for (signal,subtree) in branches do
    let .ask office replies := subtree | throw (IO.userError "missing extract")
    let want := if signal.isEmpty then "west" else "east"
    expect (office == want && replies.length == 2) "wrong office or missing reply"
  for c in p.cases do
    let reply := fun name => c.reports.filter (·.name == name)
    expect (tree.run p.available reply 2 == some c.good) "wrong answer in a realized record"

def run : IO Unit := do
  let b ← get (Text.read (← IO.FS.readFile "books/inquiry.law"))
  let m ← get b.build
  let p ← get (Choice.prepare m "correct" ["district","east","west"])
  -- Depth 0 visits the root. Depth 1 visits the root and a losing leaf
  -- for each report. Depth 2 needs eight more visits, including an
  -- unsuccessful eastern extract in the western branch.
  for (cap,depth) in [(0,0),(1,1),(4,1),(5,2),(12,2)] do stopped p cap depth
  for cap in [13,14] do
    let found ← get (p.inquireWith cap)
    expect (found.states == 13) "the count must include abandoned depths and branches"
    let some (2,t) := found.answer | throw (IO.userError "missing bounded inquiry")
    replay p t
  let some (2,t) ← get p.inquire | throw (IO.userError "missing text API answer")
  replay p t
  let blocked ← get (Choice.prepare m "correct" ["district","east"])
  let absent ← get (blocked.inquireWith 0)
  expect (absent.states == 0 && absent.answer.isNone && (← get blocked.inquire).isNone)
    "infeasible report menu"
  let a := Atom.mk "common" []
  let trivial : Choice.Problem := ⟨[],[a],[⟨[],[],[a]⟩],[]⟩
  stopped trivial 0 0
  let done ← get (trivial.inquireWith 1)
  let some (0,tree) := done.answer | throw (IO.userError "missing depth-zero answer")
  expect (done.states == 1 && trivial.valid 0 tree) "a successful leaf costs one state"
  IO.println "inquiry limits · cumulative visits, adaptive replay and infeasible menus"

end Tests.Inquiry
