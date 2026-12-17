import Interaction

/-! A receipt and a signature check can both return "yes". A clerk
    remembers which question was asked, even after the file is sealed. -/
open Law Interaction
namespace Registry

structure Filing where
  recorded : Bool
  authentic : Bool
  violation : Bool
  released : Bool
  live : Bool

/-- The existing book supplies the filing, the two possible signature
    findings and all their legal consequences. -/
def filings (book : Book) : Except String (List Filing) := do
  let model ← book.build
  let entry := Wire.cell ⟨"recorded",["Ada","rent","first"]⟩
  let signature := Wire.cell ⟨"authentic",["rent"]⟩
  let breach := Wire.cell ⟨"violation",["Ada","rent","first"]⟩
  let effect := Wire.cell ⟨"release",["rent","first"]⟩
  let debt := Wire.cell ⟨"live",["rent","second"]⟩
  let (_,rows) ← model.enumerate [entry,signature,breach,effect,debt] fun _ read =>
    Filing.mk (read entry) (read signature) (read breach) (read effect) (read debt)
  return rows

inductive Role where
  | clerk | auditor

inductive Action where
  | inspect | receipt | seal | issue | defer
  deriving DecidableEq

abbrev Stage := Layer Filing Role Action (Option Bool)
abbrev Event := Move Filing Role Action (Option Bool)

/-- Either official can inspect the signature or check that the filing
    was recorded. The other official sees neither the request nor its reply. -/
def consult (s : Filing) : List Event :=
  let requests := [Action.inspect,.receipt]
  requests.flatMap fun c => requests.map fun a =>
    let ask := fun r => match r with | Role.clerk => c | .auditor => a
    ⟨s, ask, fun r => some (if ask r == .inspect then s.authentic else s.recorded)⟩

/-- This publication rule is additional to the book. It can be followed
    using the clerk's view alone. Everyone sees whether a certificate appeared. -/
def publish (l : Stage) (h : l.Point) : List Event :=
  let yes := l.knows .clerk (·.state.released) h
  let act := if yes then Action.issue else .defer
  [⟨h.state, (fun | .clerk => act | .auditor => .defer), fun _ => some yes⟩]

def check (book : Book) : Except String Unit := do
  let rows ← filings book
  unless rows.length == 2 && rows.all (fun s => s.recorded && s.violation) &&
      rows.any (fun s => s.authentic && s.released && !s.live) &&
      rows.any (fun s => !s.authentic && !s.released && s.live) do
    throw "expected one unlawful filing with two possible effects"
  let opened : Stage := .start rows
  let read := opened.step fun h => consult h.state
  let sealed := read.step fun h => [⟨h.state,fun _ => .seal,fun _ => none⟩]
  let group := [Role.clerk,.auditor]
  let effect := fun h : sealed.Point => h.state.released
  let clerk := sealed.knows .clerk effect
  let auditor := sealed.knows .auditor effect
  unless sealed.histories.length == 8 do throw "missing private inspections"
  for h in sealed.histories do
    for r in group do
      let inspected := (h.view r).any fun (a,_) => a == .inspect
      unless sealed.knows r effect h == (inspected && h.state.authentic) do
        throw "private knowledge after resealing"
    unless sealed.common group (·.state.violation) h do throw "the breach is public"
    if sealed.common group effect h then throw "private checks cannot certify publicly"
  unless sealed.histories.any (fun h =>
      clerk h && auditor h && !sealed.knows .clerk auditor h) do
    throw "both know, yet the clerk cannot tell whether the auditor knows"
  let final := sealed.step (publish sealed)
  let issued := fun h : final.Point => (h.view .clerk).head?.map Prod.fst == some .issue
  unless final.histories.length == 8 && (final.histories.filter issued).length == 2 do
    throw "expected two certified histories"
  for h in final.histories do
    unless final.common group (·.state.released) h == issued h do
      throw "a certificate should make the release common knowledge"
  unless final.histories.any (fun h =>
      !issued h && !h.state.released && !final.knows .auditor (fun t => !t.state.released) h) do
    throw "silence alone cannot establish that the release failed"
end Registry

def main : IO Unit := do
  let source ← IO.FS.readFile "books/registry.law"
  match Text.read source >>= Registry.check with
  | .error e => throw (IO.userError e)
  | .ok () => IO.println "Registry passed. 8 histories, 2 public certificates, one effective but unlawful filing."
