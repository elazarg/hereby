import Law.Serialization
import Law.Output
import Law.Explore

namespace Tests.Serialization

open Lean (Json)

private def require (ok : Bool) (message : String) : IO Unit :=
  unless ok do throw (IO.userError s!"JSON byte budget · {message}")

private def refused (json : Json) (bound : Nat) : IO Nat := do
  match Law.Serialization.render json bound with
  | .ok _ => throw (IO.userError s!"unexpected JSON success at {bound} bytes")
  | .error e =>
    let .limit "UTF-8 bytes" used cap := e.reason | throw (IO.userError e.render)
    require (e.stage == .output && cap == bound && used > bound) e.render
    return used

private def compare (json : Json) : IO Unit := do
  let reference := json.compress
  let bytes := reference.utf8ByteSize
  for cap in [0,bytes/2,bytes-1] do
    let detected ← refused json cap
    require (detected ≤ bytes) "overestimated a prefix"
  for cap in [bytes,bytes+1] do
    match Law.Serialization.render json cap with
    | .ok s => require (s.toUTF8 == reference.toUTF8) "changed the compact encoding"
    | .error e => throw (IO.userError e.render)

private def reports : IO Unit := do
  let header := [("format",Json.str "law.verify/1")]
  let fields := [("status",Json.str "counterexample"),("contracts",Json.arr #[.bool false])]
  let expected := (Json.mkObj (header ++ fields)).compress
  let call := fun bound =>
    Law.Output.response header (.ok (2,fields)) (fun _ => "error") bound
  let exact := expected.utf8ByteSize
  for n in [exact,exact+1] do
    require (call n == (2,expected)) "changed completed counterexample"
  let (exitCode,text) := call (exact-1)
  let report ← IO.ofExcept (Json.parse text)
  let why ← IO.ofExcept (report.getObjVal? "failure")
  require (exitCode == 1 && (report.getObjVal? "contracts").toOption.isNone) "partial counterexample"
  require ((← IO.ofExcept (report.getObjVal? "status")) == .str "error" &&
    (← IO.ofExcept (why.getObjVal? "stage")) == .str "output") "failure envelope"
  let label := "receipt"
  let g := Law.Ground.mk label ⟨"filed",[]⟩ [("place","west")]
  let sample := Law.Model.mk [] [] [g,g] (.lit true) []
  let .error e := Law.Explore.checkSize sample 30 | throw (IO.userError "missed repeated witness")
  require (e.reason == .limit "UTF-8 bytes" 32 30) "program size floor"

def run : IO Unit := do
  reports
  let ascii := String.ofList ((List.range 128).map Char.ofNat)
  let unicode := "ראובן · é · 漢字 · 🧭"
  let numbers := [Json.num ⟨-234,0⟩,.num ⟨0,9⟩,.num ⟨42000,3⟩,.num ⟨-51,2⟩,
    .num ⟨1,1000000⟩,.num ⟨2^512,0⟩]
  for j in [.null,.bool true,.bool false,.str "",.str ascii,.str unicode,.arr #[],.mkObj []]
      ++ numbers do compare j
  for c in ascii do compare (.str (String.singleton c))
  compare (.mkObj [(unicode,.str ascii),("z",.null),(ascii,.arr numbers.toArray),
    ("a",.mkObj [("first",.bool false),("second",.str unicode)])])
  for fixture in ["v1/why","v1/review","v2/review"] do
    let text ← IO.FS.readFile s!"checks/fixtures/{fixture}.json"
    compare (← IO.ofExcept (Json.parse text))
  let mut deep := Json.null
  for i in [:2048] do
    deep := if i % 2 == 0 then .arr #[deep] else .mkObj [("nested",deep)]
  compare deep
  -- A small shared tree denotes millions of occurrences. The detected
  -- count must already stop near the tiny requested limit.
  let mut shared := Json.null
  for _ in [:22] do shared := .arr #[shared,shared]
  require ((← refused shared 64) < 100) "walked the entire shared tree"
  discard <| refused (.arr (Array.replicate 20000 (.num 0))) 8
  discard <| refused (.num ⟨2^50000,0⟩) 64
  IO.println "serialization · compact UTF-8, exact boundaries, snapshots and early rejection"

end Tests.Serialization
