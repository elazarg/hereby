import LawSearch.Reference

open Law in
def main (args : List String) : IO UInt32 := do
  if args == ["--help"] then
    IO.println Observations.usage
    return 0
  try
    let request ← IO.ofExcept (Observations.parse args)
    let report ← IO.ofExcept (← request.load).check
    IO.println report.render
    return if report.difference.isSome then 2 else 0
  catch e =>
    IO.eprintln (toString e)
    return 1
