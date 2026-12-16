import Law.AuditReport
import Law.Steps
open Law.Book Law.Rel

private def get (v : Except String α) : IO α := do
  match v with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def check (ok : Bool) (why : String) : IO Unit :=
  unless ok do throw (IO.userError why)

private def reject (v : Except String α) (why : String) : IO Unit := do
  let .error msg := v | throw (IO.userError ("expected " ++ why))
  check (msg.contains why) msg

private def readContract (name : String) : IO Steps.Contract := do
  let raw ← IO.FS.readFile ("experiments/" ++ name ++ ".steps")
  let c ← get (Steps.Contract.parse raw)
  let he ← get (Hebrew.convert true c.text)
  let en ← get (Hebrew.convert false he)
  check ((← get (Steps.Contract.parse en)) == c && raw == c.text ++ "\n") "contract round trip"
  return c

private def registry : IO Unit := do
  let raw ← IO.FS.readFile "experiments/steps/registry.book"
  let event := (Action.mk .did "clerk" "file" (some "holder") "case" none).atom
  let file := fun who => {event with args := ["Jo",who,"F"]}
  let entry := fun who => Atom.mk "on record" [who,"F"]
  let w : Steps.Replacement := ⟨⟨"on record",["holder","case"]⟩,⟨"ledger",["holder","case"]⟩⟩
  let contract : Steps.Contract := ⟨.record event,[w]⟩
  check ((← readContract "steps/registry") == contract) "registry text contract"
  let d ← get (Surface.read raw)
  let partialLedger := raw.replace "    under \"Keep existing entries\""
    "    only when \"registered\"\n    under \"Keep existing entries\""
  reject (Steps.compile (← get (Surface.read partialLedger)) contract) "execution output requires unconditional coverage"
  reject (Steps.compile d {contract with writes := []}) "exactly once"
  reject (Steps.compile d {contract with writes := [w,w]}) "exactly once"
  reject (Steps.compile d {contract with writes := [{w with source := ⟨"ledger",["case","holder"]⟩}]})
    "missing or incompatible"
  for strict in [false,true] do
    let text := if strict then
      raw.replace "concerning \"case\"\n  \"ledger\"" "concerning \"case\" and not \"released\"\n  \"ledger\""
      else raw
    let doc ← get (Surface.read text)
    for lang in [Surface.Language.en,.he] do
      let page ← get (Surface.articles doc lang)
      let copy ← get (Surface.read page.text)
      check (copy.source == doc.source) "registry source"
      let machine ← get (Steps.compile copy contract)
      let [first,second,third] ← get (Steps.replay machine 1 [file "Cy",file "Di",file "Di"])
        | throw (IO.userError "lost event")
      let facts := Law.Layers.tuples first.grounds
      check (facts.contains ⟨"violation",["Jo","Cy","F"]⟩) "suppressed violation"
      check (facts.contains ⟨"registered",["Cy","F"]⟩ == !strict) "institutional effect"
      check (first.after.state.contains (entry "Cy") == !strict) "replacement"
      check (second.after.state == (if strict then [entry "Di"] else [entry "Cy",entry "Di"])) "persistence"
      check (third.after.state == second.after.state && third.event == second.event) "repeated event"
      check (!(second.grounds.any (·.conclusion.name == "violation"))) "event leaked to next step"
      reject (Steps.step first.before (file "absent")) "outside"
      reject (Steps.step first.before (entry "Di")) "unexpected event"
  IO.println "Registry · same events, different effects, no lost violation or lingering event input"

private def game : IO Unit := do
  let raw ← IO.FS.readFile "experiments/turns/lantern.book"
  let original ← readContract "turns/lantern"
  discard <| readContract "calculations/ledger"
  let .choose turn _ winner := original.admission | throw (IO.userError "expected choices")
  let future := (raw.replace "Roles\n" "Roles\n  \"size\" from \"counts\"\n").replace "\n\nEvidence"
    ("\n  \"unsafe menu\" for \"player\", \"move\"\n" ++
     "    under \"Read future count\" for some \"size\" if \"turn\" and \"exit count\"\n\n" ++
     "Calculations\n  \"exit count\" for \"move\", \"size\" = count \"square\" in \"next lantern\"\n\n" ++
     "Evidence\nDomain \"counts\" contains \"0\", \"1\"")
  let unsafeMenu := Atom.mk "unsafe menu" ["player","move"]
  reject (Steps.compile (← get (Surface.read future))
    {original with admission := .choose turn unsafeMenu winner}) "future update"
  -- Rename every state and output binding, including the verb. The engine
  -- accepts the new vocabulary when the interface changes with it.
  let mut renamed := raw
  for (a,b) in [("next dark","extinguished"),("next lantern","destination"),("next turn","successor"),
      ("turn","current"),("lantern","token"),("dark","spent"),("play","visit"),("winner","result")] do
    renamed := renamed.replace (Law.Draft.quote a) (Law.Draft.quote b)
  let current : Atom := ⟨"current",["player"]⟩
  let menu := (Action.mk .may "player" "visit" none "move" none).atom
  let request := fun actor x => {menu with args := [actor,x]}
  let contract : Steps.Contract := {
    admission := .choose current menu ⟨"result",["player"]⟩
    writes := [⟨current,⟨"successor",["move","player"]⟩⟩,
      ⟨⟨"token",["square"]⟩,⟨"destination",["move","square"]⟩⟩,
      ⟨⟨"spent",["square"]⟩,⟨"extinguished",["move","square"]⟩⟩] }
  let machine ← get (Steps.compile (← get (Surface.read renamed)) contract)
  let start ← get (machine.start 1)
  reject (Steps.step start (request "Sun" "A")) "unavailable"
  reject (Steps.step start (request "Moon" "B")) "unavailable"
  let takeB := request "Sun" "B"
  let after := (← get (Steps.step start takeB)).after
  check (after.state == [⟨"current",["Moon"]⟩,⟨"spent",["F"]⟩,⟨"token",["B"]⟩]) "first transition"
  let some next := after.choices.head? | throw (IO.userError "unexpected terminal")
  let [_,last] ← get (Steps.replay machine 1 [takeB,next]) | throw (IO.userError "replay")
  check (last.before.state == after.state && last.after.state == (← get (Steps.step after next)).after.state)
    "inconsistent replay"
  reject (Steps.replay machine 1 [takeB,takeB]) "Event 2"
  let wrong := renamed.replace "\"move\" equals \"square\"" "\"move\" differs from \"square\""
  let bad ← get (Steps.compile (← get (Surface.read wrong)) contract)
  let opening ← get (bad.start 1)
  reject (Steps.step opening takeB) "Require exactly one"
  let invalid := (renamed.replace "under \"Strand the other player\" for some \"rival\""
    "under \"Strand the other player\" for some \"rival\", \"move\"").replace
    "and not \"can play\" using" "and \"successor\" and not \"can play\" using"
  reject (Steps.compile (← get (Surface.read invalid)) contract) "future update"
  IO.println "Play · renamed relations, atomic rejection, legal step, replay and future dependency checks"

def main : IO Unit := do
  registry
  game
