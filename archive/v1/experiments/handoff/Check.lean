import Law.Modal.Strategy
import Law.Modal.Procedure
import Law.Protocol
import Law.Hebrew

/-! A registrar may resend a report. Jo may request a copy before filing.
    The file and terminal obligations come from the existing filing book. -/
open Law.Modal Law.Book

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (ok : Bool) (what : String) : IO Unit :=
  unless ok do throw (IO.userError what)

structure World where
  cyReleased : Bool
  received : Bool
  deriving DecidableEq, Repr

def worlds : List World := [⟨true,false⟩,⟨true,true⟩,⟨false,false⟩,⟨false,true⟩]

def registrar (ack : Bool) (w : World) := (w.cyReleased, ack && w.received)

/-- A client can supply an operator without extending Law's syntax.
    Each observer uses their own information. -/
def both {X : Type} (left right : Operator X X) : Operator X X where
  eval p x := left.eval p x && right.eval p x
  strict x := by simp [left.strict]
  mono h x ok := by
    obtain ⟨l,r⟩ := Bool.and_eq_true_iff.mp ok
    exact Bool.and_eq_true_iff.mpr ⟨left.mono h x l,right.mono h x r⟩

/-- Knowing whether p holds is a test. It can succeed even for a
    proposition that is false everywhere. -/
def knowsWhether {X : Type} (k : Operator X X) (p : Test X) : Test X :=
  fun x => k.eval p x || k.eval (fun y => !p y) x

abbrev Outcome := Law.Strategy.Row Planning.Signal Planning.Bundle
abbrev Desk := World → Outcome

/-- Reuse the office rules without reading a hidden legal position as an
    observation. The planner also checks that the signal precedes the act. -/
def desk (src day deadline : String) : IO Desk := do
  let books ← worlds.mapM fun w => do
    -- The paid copy is received on the decision day, one day after asking.
    let arrival := if w.received then day else "later"
    let release := if w.cyReleased then "Cy" else "Di"
    let text := src.replace "Yes \"released\" for \"Cy\", " ("Yes \"released\" for " ++ Law.Draft.quote release ++ ", ")
      |>.replace "Yes \"decision day\" for \"F\", \"today\"" ("Yes \"decision day\" for \"F\", " ++ Law.Draft.quote day)
      |>.replace "Yes \"report arrives\" for \"F\", \"tomorrow\"" ("Yes \"report arrives\" for \"F\", " ++ Law.Draft.quote arrival)
      |>.replace "Yes \"due\" for \"F\", \"tomorrow\"" ("Yes \"due\" for \"F\", " ++ Law.Draft.quote deadline)
    get (Surface.read text)
  let rows ← get (Planning.strategy books ["visible release"])
  let [cy0,cy1,di0,di1] := rows | throw (IO.userError "missing background")
  return fun w => if w.cyReleased then (if w.received then cy1 else cy0)
    else (if w.received then di1 else di0)

private def knowledge (today : Desk) : IO Unit := do
  let actual : World := ⟨true,true⟩
  let missing : World := ⟨true,false⟩
  let p := World.cyReleased
  let clerk := knows worlds (fun w => (today w).signal)
  expect (knowsWhether clerk (fun _ => false) missing && !knowsWhether clerk p missing)
    "knowing whether is not monotone"
  for ack in [false,true] do
    let office := knows worlds (registrar ack)
    expect ((both clerk office).eval p actual) "first order"
    expect ((office.comp clerk).eval p actual == ack) "receipt uncertainty"
    expect ((clerk.comp office).eval p actual) "order of observers"
    expect (office.eval (knowsWhether clerk p) actual == ack) "nested test"
    expect (!clerk.eval p missing) "leaked release"
  let outside := knows [actual] (registrar false)
  expect (!outside.eval p missing) "outside point"

inductive Channel where
  | off | reliable | lossy
  deriving Repr, DecidableEq

structure Protocol where
  ack : Bool
  duplicatesBarred : Bool
  channel : Channel
  canAsk : Bool
  budget : Nat
  today : Desk
  tomorrow : Desk

structure Reply where
  file : World
  breach : Bool

/-- A second transmission can take effect even if it breaches the policy.
    A dropped transmission is a real successor, never a disabled move. -/
def relay (p : Protocol) : Round World Reply (Bool × Bool) Bool where
  see := registrar p.ack
  menu := if p.channel == .off then [false] else [false,true]
  next w send :=
    if !send then [⟨w,false⟩]
    else
      let duplicate := p.duplicatesBarred && w.received
      let delivered : Reply := ⟨{w with received := true},duplicate⟩
      if p.channel == .lossy then [delivered,⟨w,duplicate⟩] else [delivered]

abbrev FilingRow := Law.Strategy.Row (Bool × Planning.Signal) Planning.Bundle

/-- Requesting a copy is available only after a missing report. The final
    clerk remembers the request. It costs one credit and a day. -/
def inquiry (p : Protocol) : Round Reply FilingRow Planning.Signal Bool where
  see r := (p.today r.file).signal
  menu := if p.canAsk then [false,true] else [false]
  next r ask :=
    if ask && r.file.received then []
    else
      let row := if ask then p.tomorrow {r.file with received := true} else p.today r.file
      let good := row.good.filter fun
        | [("recipients",xs)] => !r.breach && (if ask then 1 else 0) + xs.length <= p.budget
        | _ => false
      [⟨(ask,row.signal),good⟩]

def protocol (p : Protocol) := (relay p).force.comp (inquiry p).force

def guaranteed (p : Protocol) := (protocol p).eval Law.Strategy.wins

/-- Retrieve the two policy tables and check the final recommendations.
    The second policy is selected once over the full successor family. -/
private def demonstrate (p : Protocol) : IO Unit := do
  let follow := (inquiry p).force.eval Law.Strategy.wins
  let some (send,replies) := (relay p).witness follow worlds
    | throw (IO.userError "missing relay")
  let some (request,final) := (inquiry p).witness Law.Strategy.wins replies
    | throw (IO.userError "missing inquiry")
  expect (((Law.Strategy.asRound final).force.eval (fun _ => true) final) && Law.Strategy.wins final)
    "terminal strategy disagreement"
  for r in final do
    let some act := Law.Strategy.choose final r.signal | throw (IO.userError "no final act")
    expect (r.good.contains act) "unsafe filing"
  if p.canAsk then
    expect (request.lookup [] == some true && request.all (fun (s,b) => b == s.isEmpty))
      "clerk must distinguish missing and received reports"
  else
    expect (send.all (fun (s,b) => !s.2 || !b) && send.any Prod.snd) "duplicate or no transmission"

private def cases (today tomorrow : Desk) : IO Unit := do
  let p : Protocol := ⟨false,true,.reliable,false,1,today,tomorrow⟩
  let ack := {p with ack := true}
  let lost := {ack with channel := .lossy}
  let backup := {lost with canAsk := true, budget := 2}
  let delivery := fun cfg => ((relay cfg).force.comp (necessary id)).eval
    (fun reply => reply.file.received && !reply.breach) worlds
  expect (delivery ack && !delivery lost && !delivery p) "guaranteed delivery"
  expect (!guaranteed p worlds && guaranteed ack worlds) "acknowledgment"
  expect (guaranteed {p with duplicatesBarred := false} worlds) "resend allowed"
  expect (!guaranteed lost worlds && !guaranteed {backup with budget := 1} worlds &&
    guaranteed backup worlds) "lost transmissions and backup"
  -- Silence carries information under an agreed selective policy.
  -- With loss, the same silence may follow an attempted transmission.
  let successful := fun cfg =>
    ((relay cfg).branches worlds).filter (fun b => (inquiry cfg).force.eval Law.Strategy.wins b.2)
  let winners := successful ack
  let counts := (winners.map fun b => b.1.countP Prod.snd).mergeSort
  expect (counts == [1,1,2] && (successful lost).isEmpty) "meaning of silence"
  -- Each selective plan works with a matching response to silence.
  -- Suppose the registrar privately chooses which of the two plans to use.
  let selective := winners.filter (fun b => b.1.countP Prod.snd == 1)
  for (plan,replies) in selective do
    let some (_,rows) := (inquiry ack).witness Law.Strategy.wins replies
      | throw (IO.userError "missing continuation")
    let recipient := if plan.lookup (true,false) == some true then "Cy" else "Di"
    expect (Law.Strategy.choose rows (false,[]) == some [("recipients",[recipient])])
      "wrong action after silence"
  expect (!(inquiry ack).force.eval Law.Strategy.wins (selective.flatMap Prod.snd))
    "clerk learned a private choice of plan"
  let blind := {p with channel := .off}
  expect (worlds.all (fun w => guaranteed blind [w]) && !guaranteed blind worlds)
    "pointwise compliance leaked into the guarantee"
  -- Each registrar cell admits a continuation if Jo is secretly handed
  -- that cell. Giving Jo only the real signal defeats all such policies.
  expect (worlds.all fun w =>
    guaranteed blind (worlds.filter fun v => registrar false v == registrar false w))
    "private-cell control"
  expect (!guaranteed ack []) "empty family"
  demonstrate ack
  demonstrate backup

private def legacy : IO Unit := do
  let rules ← IO.FS.readFile "trials/04/desk.rules"
  let fields ← IO.FS.readFile "trials/05/desk.fields"
  for name in ["registry","referral"] do
    let steps ← IO.FS.readFile s!"trials/06/{name}.steps"
    let (p,s) ← get (Law.Procedure.prepare rules fields steps)
    for g in [Law.Procedure.Goal.know,.finish] do
      for k in [:s.remaining.length+1] do
        expect (Law.Procedure.reach p g k s == Law.Procedure.within p g k s) "procedure disagrees"
    -- Bypass the protocol validator to see why the theorem requires Live.
    -- An impossible step would win by vacuity in the old search.
    let broken := {s with remaining := [⟨"empty",none,[],[]⟩]}
    expect (Law.Procedure.within p .know 1 broken && !Law.Procedure.reach p .know 1 broken)
      "a step with no possible replies cannot establish knowledge"

private def bit (b : Bool) : Nat := if b then 1 else 0

def main (args : List String) : IO Unit := do
  let src ← IO.FS.readFile "experiments/filing/office.book"
  let today ← desk src "today" "tomorrow"
  let tomorrow ← desk src "tomorrow" "tomorrow"
  knowledge today
  legacy
  cases today tomorrow
  if args.isEmpty then
    IO.println "Both know of Cy's release. The registrar knows that Jo knows only with acknowledgment."
    IO.println "Three reliable relay policies work, two using silence. None survives possible loss."
    IO.println "If the registrar privately picks between the two selective plans, Jo loses the guarantee."
    IO.println "After silence, a paid copy restores the guarantee with two credits and a day to spare."
    IO.println "Procedure replay passed for registry and referral, for both goals at every bound tested."
    return
  unless args == ["--matrix"] do throw (IO.userError "expected --matrix")
  for dueNow in [false,true] do
    let later ← if dueNow then desk src "tomorrow" "today" else pure tomorrow
    let now ← if dueNow then desk src "today" "today" else pure today
    for ack in [false,true] do
      for barred in [false,true] do
        for (channel,c) in [Channel.off,.reliable,.lossy].zipIdx do
          for ask in [false,true] do
            for budget in [1,2] do
              let p : Protocol := ⟨ack,barred,channel,ask,budget,now,later⟩
              for ws in Law.Fields.choices .any worlds do
                if ws.isEmpty then continue
                let mask := (worlds.zipIdx.map fun (w,i) => if ws.contains w then 2^i else 0).sum
                IO.println s!"{bit dueNow} {bit ack} {bit barred} {c} {bit ask} {budget} {mask} {bit (guaranteed p ws)}"
