import Law.Output

/-! A diagnostic is display text. Preserve failure identity even when two
    messages agree, the wording changes, or a caller adds a subject. -/
namespace Tests.Failures

open Law
open Lean (Json toJson)

private def expect (ok : Bool) : IO Unit :=
  unless ok do throw (IO.userError "failure lost its identity or dimensions")

def run : IO Unit := do
  let notFound := Failure.invalid .load "no admissible world"
  expect (notFound.render == Failure.inconsistent.render)
  expect (notFound.reason.name == "invalid" && Failure.inconsistent.reason.name == "inconsistent")
  let width := Failure.limit .scope "parameters" 17 16
  let wrong := Failure.invalid .scope width.render
  expect (wrong.render == width.render && Output.failureJson wrong != Output.failureJson width)
  let subject := (width.under "vote()").under "before"
  expect (Output.failureJson subject == Json.mkObj [
    ("stage",toJson "across"),("reason",toJson "limit"),("resource",toJson "parameters"),
    ("requested",toJson 17),("bound",toJson 16),("context",toJson ["before","vote()"])])
  let huge := Output.failureJson (Failure.limit .grounding "input tuples" (2^70+1) 65536)
  expect ((huge.getObjVal? "requested").toOption == some (toJson "1180591620717411303425"))
  for stage in [Phase.search, .replay] do
    let x := Failure.rejected stage "no admissible world"
    let y := Failure.rejected stage "changed explanation"
    expect (x.render != y.render && Output.failureJson x == Output.failureJson y)
    expect (Output.failureJson x != Output.failureJson (Failure.incomplete stage x.render))
  IO.println "failures · typed phases, limits and subjects independent of diagnostic text"

end Tests.Failures
