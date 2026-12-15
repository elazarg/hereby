import Law.Continuations
import Law.Hebrew

/-! Experimental comparison, scoped to a single amendment already issued.
    The full log is newest first. A delivery opportunity can deliver only
    a previously sent notice. No observation is made of a failed opportunity. -/
namespace Amendment
open Law.Continuations

inductive Event where
  | send | deliver
  deriving DecidableEq

inductive Phase where
  | waiting | sent | received | prior
  deriving Repr, DecidableEq, Inhabited

open Event Phase

def delivered : List Event → Bool
  | [] => false
  | e::past => delivered past || (e == deliver && past.contains send)

def fromLog (authorized : Bool) (past : List Event) : Phase :=
  if authorized then prior else if delivered past then received
  else if past.contains send then sent else waiting

def next : Phase → Event → Phase
  | waiting, send => sent
  | sent, deliver => received
  | p, _ => p

def machine : Bool → List Event → Phase
  | auth, [] => if auth then prior else waiting
  | auth, e::past => next (machine auth past) e

theorem agrees (auth : Bool) (past : List Event) :
    machine auth past = fromLog auth past := by
  induction past with
  | nil => cases auth <;> rfl
  | cons e past ih =>
    rw [machine,ih]
    cases auth <;> cases e <;> cases h : delivered past <;>
      by_cases g : send ∈ past <;> simp [fromLog, delivered, next, h, g]

structure State where
  phase : Phase
  applicant : Bool
  confirmer : Bool
  deriving Repr, DecidableEq, Inhabited

def effective (s : State) := s.phase == received || s.phase == prior

def legalView (s : State) : View :=
  if !effective s then ["pending"] else
    ["amended"] ++ (if s.applicant then [] else ["applicant protected"]) ++
    (if s.confirmer then [] else ["confirmer protected"])

def basis (s : State) : View :=
  if effective s then (if s.phase == prior then ["8(2)"] else ["8(3)"]) else ["pending"]

def states : List State := [waiting,sent,received,prior].flatMap fun p =>
  [false,true].flatMap fun a => [false,true].map fun c => ⟨p,a,c⟩

-- A second boundary: intake is told that valid acceptance has arrived.
-- The transport protocol now lies outside the module.
def intake : Phase → Event → Phase
  | waiting, deliver => received
  | p, e => next p e

def system (transition : Phase → Event → Phase) (observe : State → View) : Machine :=
  ⟨["send","deliver"],states.map fun s =>
    ⟨observe s,[send,deliver].map fun e =>
      ⟨none,states.idxOf {s with phase := transition s.phase e}⟩⟩⟩

def compare (table : Bool) (boundary : String) (step : Phase → Event → Phase) (label : String) (observe : State → View) (now later : Nat) : IO Unit := do
  let m := system step observe
  let some c := m.certify | throw (IO.userError "failed simulation check")
  let classes := (m.codes c.tests).length
  let current := (states.map observe).eraseDups.length
  unless current == now && classes == later do throw (IO.userError label)
  if table then
    for (s,i) in states.zipIdx do
      let phase := match s.phase with
        | waiting => "unsent"
        | sent => "in transit"
        | received => "received"
        | prior => "authorized"
      let values := [boundary,label,toString i,phase,toString s.applicant,toString s.confirmer,
        String.intercalate ", " (m.see i),toString (m.code c.tests i),
        toString (m.act i "send").next,toString (m.act i "deliver").next]
      IO.println ("CELL\t" ++ String.intercalate "\t" values)
  IO.println s!"{boundary} · {label}: {current} current reports, {classes} classes for all future scripts"
  if let some (i,j,script) := m.collision c.tests m.see then
    IO.println s!"  Same now, separated by {script}: {i} and {j}"

def evidence := r#"Evidence
Domain "changes" contains "X"
Domain "parties" contains "applicant", "confirmer"
Complete "valid amendment issued"
Complete "participant is protected by paragraph four"
Complete "beneficiary authorized in advance"
Complete "issuer has received valid acceptance"
Complete "participant consents"
Yes "valid amendment issued" for "X"
Yes "participant is protected by paragraph four" for "applicant", "X"
Yes "participant is protected by paragraph four" for "confirmer", "X""#

def scenario (s : State) (i : Nat) : String :=
  "\n\nReading \"" ++ toString i ++ "\"" ++
  (if s.phase == prior then "\nYes \"beneficiary authorized in advance\" for \"X\"" else "") ++
  (if s.phase == received then "\nYes \"issuer has received valid acceptance\" for \"X\"" else "") ++
  (if s.applicant then "\nYes \"participant consents\" for \"applicant\", \"X\"" else "") ++
  (if s.confirmer then "\nYes \"participant consents\" for \"confirmer\", \"X\"" else "")

def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

def compareRules : IO Unit := do
  let rules ← IO.FS.readFile "experiments/semantics/amendment.ruleset"
  let book := rules ++ "\n" ++ evidence ++ String.join (states.zipIdx.map fun (s,i) => scenario s i)
  let doc ← get (Law.Book.Surface.read book)
  let rows := (← get doc.run).reports
  unless rows.length == states.length do throw (IO.userError "rows lost")
  for (r,s) in rows.zip states do
    let some results := r.results | throw (IO.userError "unresolved")
    let mut actual : View := []
    for hit in results do
      match hit.conclusion.name,hit.conclusion.args with
      | "undertaking amended",["X"] =>
        actual := actual ++ ["amended"]
        unless basis s == [if hit.label == "article 8 paragraph 2" then "8(2)" else "8(3)"] do
          throw (IO.userError "wrong ground")
      | "paragraph four blocks a change for this participant",[name,"X"] =>
        actual := actual ++ [name ++ " protected"]
      | _,_ => throw (IO.userError "unexpected output")
    if actual.isEmpty then actual := ["pending"]
    unless legalView s == actual do throw (IO.userError s!"disagreement at {repr s}")
  IO.println "Ordinary rules agree on all 16 states, including grounds and protected parties."

#print axioms agrees

end Amendment
open Amendment

def main (args : List String) : IO Unit := do
  compareRules
  compare (args.contains "--table") "Transport" next "Amended?" (fun s => [toString (effective s)]) 2 3
  compare (args.contains "--table") "Transport" next "Amended and party protection" legalView 5 12
  compare (args.contains "--table") "Transport" next "Also report legal basis" (fun s => basis s ++ legalView s) 9 16
  compare (args.contains "--table") "Intake" intake "Amended?" (fun s => [toString (effective s)]) 2 2
  compare (args.contains "--table") "Intake" intake "Amended and party protection" legalView 5 8
  compare (args.contains "--table") "Intake" intake "Also report legal basis" (fun s => basis s ++ legalView s) 9 12
