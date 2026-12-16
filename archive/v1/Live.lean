/-- Keep Lake and the standalone regression command on the same suite. -/
def main : IO UInt32 := do
  let suite ← IO.Process.spawn {cmd := "bash", args := #["check.sh","--live"]}
  suite.wait
