import Law
import LawCLI.Commands
import LawCLI.Snapshot
import LawSearch
import LawSearch.CLI

open Law Law.CLI

def main (args : List String) : IO UInt32 := do
  try
    if args == ["--help"] then IO.println usage; return 0
    let (getReader,args) ← inputs args
    let load := fun file => do loadSource (← getReader) file
    if args.head?.any (["--solver","--scopes"].contains ·) then
      throw (IO.userError "solver and scope options require --backend sat")
    if let "--backend" :: _ := args then
      let (backend,args) ← Scale.select args
      return ← Scale.check backend load args
    if args.head?.any (["verify","forget","preserve"].contains ·) then
      return ← Scale.check .reference load args
    if let "snapshot" :: rest := args then return ← snapshot load rest
    command (← getReader) args
  catch e =>
    IO.eprintln e
    return 1
