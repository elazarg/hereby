import Law.Inquiry
import Law.Delegation

open Law

def liftE {α : Type} : Except String α → IO α
  | .ok a => pure a
  | .error s => throw (IO.userError s)

def document (path : String) : IO Draft.Document := do
  liftE (Draft.load (← IO.FS.readFile path))

def record (path : String) : IO Inquiry.File := do
  liftE (Inquiry.parse (← IO.FS.readFile path))

def compareBooks (before after : Book) (f : Inquiry.File) : IO Unit := do
  let xs ← liftE (Inquiry.rows before f)
  let ys ← liftE (Inquiry.rows after f)
  for e in ((before ++ after).map Rule.effect).eraseDups do
    let changes := (xs.zip ys).filter fun (a,b) => Inquiry.states a e != Inquiry.states b e
    let sources := (xs.zip ys).filter fun (a,b) => Inquiry.rulesFor a e != Inquiry.rulesFor b e
    IO.println (Draft.effectText e)
    IO.println s!"  Support changed in {changes.length}/{xs.length}. Supporting rule list changed in {sources.length}/{xs.length}."
    if let some (x,y) := changes.head? <|> sources.head? then
      IO.println ("  Before  " ++ Inquiry.explain x e)
      IO.println ("  After   " ++ Inquiry.explain y e)

def event (s : String) : Option Delegation.Event := do
  match s.splitOn " " with
  | ["grant", a, b] => return .grant (← a.toNat?) (← b.toNat?)
  | ["delegate", a, b] => return .delegate (← a.toNat?) (← b.toNat?)
  | ["exercise", a] => return .exercise (← a.toNat?)
  | ["revoke", a] => return .revoke (← a.toNat?)
  | _ => none

def main (args : List String) : IO Unit := do
  match args with
  | ["record", file] => IO.println (← record file).text
  | ["check", file] =>
    let d ← document file
    IO.println (Draft.printLines d.lines)
  | ["expand", file] =>
    let d ← document file
    IO.println (English.render d.book)
  | ["review", file, evidence] =>
    let d ← document file
    IO.println (← liftE (Inquiry.describe d.book (← record evidence)))
  | ["compare", file, change, evidence] =>
    compareBooks (← document file).book (← document change).book (← record evidence)
  | ["trace", file] =>
    let mut status := Delegation.Status.vacant
    for s in ((← IO.FS.readFile file).dropSuffix "\n").toString.splitOn "\n" do
      let some e := event s | throw (IO.userError s!"invalid event {s}")
      let (next,result) := Delegation.step status e
      status := next
      IO.println s!"{s} → {repr result} / {repr next}"
  | _ => throw (IO.userError "lab record RECORD | check FILE | expand FILE | review FILE RECORD | compare OLD NEW RECORD | trace LOG")
