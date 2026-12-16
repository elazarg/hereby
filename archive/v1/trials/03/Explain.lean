import Law.Reasons
import Lean.Data.Json

open Law Law.Inquiry Law.Reasons

private def get (x : Except String α) : IO α :=
  match x with
  | .ok a => pure a
  | .error message => throw (IO.userError message)

private def require (ok : Bool) (why : String) : IO Unit :=
  unless ok do throw (IO.userError why)

private def partials : List String → List Answers
  | [] => [[]]
  | x :: xs => (partials xs).flatMap fun ps => [ps,(x,false)::ps,(x,true)::ps]

/-- Independent search over all 27 partial assignments, comparing each to
    every strictly smaller one instead of testing single erasures. -/
private def controls : IO Unit := do
  let keys := ["a","b","c"]
  let e : Effect := ⟨"X",.must,"file"⟩
  for m in [0:256] do
    let table := (completions keys).zipIdx.map fun (a,i) =>
      Row.mk a (if m.testBit i then [⟨"R",.fact "q",e⟩] else [])
    let good := (partials keys).filter fun p =>
      table.all fun r => !r.fired.isEmpty || p.any fun (x,v) => r.values.lookup x != some v
    let mins := good.filter fun p => !(good.any fun t =>
      t.length < p.length && t.all (p.contains ·))
    let result ← get (explainSupport keys table e)
    require (result.length == mins.length && mins.all (result.contains ·)) s!"wrong basis {m}"
    if m == 1 then
      require ((explainSupport keys table.reverse e).toOption.isNone &&
        (explainSupport keys table.tail e).toOption.isNone) "accepted bad table"
  IO.println "All minimal sets matched exhaustive search on all 256 three-input functions."

private def study (exporting : Bool) : IO Unit := do
  let f ← get (parse (← IO.FS.readFile "trials/03/all.case"))
  let sample ← get (parse (← IO.FS.readFile "trials/03/recollection.case"))
  let mut base : List (List Answers) := []
  let mut data := #[]
  for name in ["recollection","split","amended"] do
    let source ← IO.FS.readFile ("trials/03/" ++ name ++ ".law")
    let d ← get (Draft.load source)
    let rs ← get (rows d.book f)
    let effects := (d.book.map Rule.effect).eraseDups
    let reasons ← effects.mapM fun e => get (explainSupport f.disputed rs e)
    let sizes := reasons.map (·.map List.length)
    if name == "recollection" then
      base := reasons
      require (sizes == [[5,5],[1],[2]]) "baseline sizes"
    if name == "split" then require (reasons == base) "split changed explanations"
    if name == "amended" then
      require (sizes == [[6,6],[1],[2]]) "edit sizes"
      let withoutNew := reasons.map fun ps => ps.map fun p =>
        p.filter (·.1 != "the witness supplied written confirmation")
      require (withoutNew == base) "edit changed original findings"
    if exporting then
      let entries := rs.map fun r => effects.map (rulesFor r ·)
      let dict := entries.eraseDups
      data := data.push (Lean.Json.mkObj [
        ("name", Lean.toJson name), ("source", Lean.toJson source),
        ("effects", Lean.toJson (effects.map Draft.effectText)),
        ("dict", Lean.toJson dict), ("index", Lean.toJson (entries.map (dict.idxOf ·))),
        ("reasons", Lean.toJson reasons)])
    else IO.println s!"{name} — number of findings per minimal set: {sizes}"
  if exporting then
    let init := f.disputed.map fun k => sample.fixed.lookup k
    IO.println (Lean.Json.mkObj [("keys", Lean.toJson f.disputed),
      ("initial", Lean.toJson init), ("drafts", Lean.Json.arr data)]).compress

def main (args : List String) : IO Unit := do
  if args == ["--json"] then study true
  else
    controls
    study false
