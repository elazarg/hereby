import Law

/-! Written against the frozen competing designs after recording CHECKLIST.md. -/
namespace First
open Law

structure Offer where
  key : Nat
  offeror : String
  irrevocable : Bool
  deriving Repr, DecidableEq

structure Message where
  key : Nat
  rejection : Bool
  reached : Option String
  day : Nat
  deriving Repr, DecidableEq

/-- The two record types provide only the offer key, actor, communication kind
    and event details. Dispatch alone has no recipient reached. -/
def qualifies (o : Offer) (m : Message) : Bool :=
  o.key == m.key && m.rejection && m.reached == some o.offeror

/-- Direct specification. First qualifying position, zero-based, in this prefix. -/
def direct (o : Offer) (ms : List Message) : Option Nat :=
  ((ms.zipIdx).find? (fun p => qualifies o p.1)).map Prod.snd

/-- New host-language instance of the event approach. -/
structure Status where
  seen : Nat := 0
  ended : Option Nat := none
  deriving Repr, DecidableEq

def step (o : Offer) (s : Status) (m : Message) : Status :=
  let result := match s.ended, m.reached with
    | some i, _ => some i
    | none, some toWho =>
      if m.rejection && toWho == o.offeror && o.key == m.key then some s.seen else none
    | none, none => none
  ⟨s.seen+1, result⟩

def events (o : Offer) (ms : List Message) : Status := ms.foldl (step o) {}

theorem survives (o : Offer) (i : Nat) (ms : List Message) (s : Status)
    (h : s.ended = some i) : (ms.foldl (step o) s).ended = some i := by
  induction ms generalizing s with
  | nil => exact h
  | cons m rest ih => apply ih; simp [step, h]

theorem equalTreatment (o : Offer) (ms : List Message) :
    events {o with irrevocable := true} ms = events {o with irrevocable := false} ms := by
  rfl

/-- Static attempt. A case is one communication considered at a review date.
    Record equality and recipient matching must be supplied by the case adapter. -/
def terminal : Effect := ⟨"this offer", .countsAs, "terminated under Article 17"⟩
def sale : Book := [
  ⟨"CISG 17",
    .both (.fact "the communication concerns this offer")
      (.both (.fact "the communication is a rejection")
        (.both (.fact "the communication reached the offeror")
          (.neg (.before "review" "communication")))), terminal⟩]

def saleWorld (o : Offer) (m : Message) (day : Nat) : World where
  judge q :=
    if q == "the communication concerns this offer" then some (m.key == o.key)
    else if q == "the communication is a rejection" then some m.rejection
    else if q == "the communication reached the offeror" then some (m.reached == some o.offeror)
    else none
  day k := if k == "review" then some day else if k == "communication" then some m.day else none

def target : Offer := ⟨7, "A", true⟩
def receipt : Message := ⟨7, true, some "A", 10⟩
def sent : Message := {receipt with reached := none}
def noise : List Message := [sent, {receipt with reached := some "B"},
    {receipt with key := 8}, {receipt with rejection := false}]

theorem contrast : direct target noise = none ∧
    direct target (noise ++ [receipt]) = some 4 ∧
    direct target (noise ++ [receipt, sent, receipt]) = some 4 := by decide +kernel

/-- The clause sees the same dated event record either side of an intra-day
    cutoff. Giving it a prefiltered prefix would move the ordering query outside. -/
theorem sameDay :
    direct target [sent] ≠ direct target [sent, receipt] ∧
    saleWorld target receipt sent.day = saleWorld target receipt receipt.day := by
  exact ⟨by decide +kernel, rfl⟩

inductive Activity where
  | assembly (peaceful : Bool)
  | association
  | other
  deriving Repr, DecidableEq

/-- A relation of express coverage by this paragraph. Every person is a possible subject. -/
def rightUnder20 {Person : Type} (_ : Person) : Activity → Bool
  | .assembly peaceful => peaceful
  | .association => true
  | .other => false

theorem anyone {Person : Type} (p : Person) :
    rightUnder20 p (.assembly true) ∧ rightUnder20 p .association ∧
    ¬rightUnder20 p (.assembly false) ∧ ¬rightUnder20 p .other := by
  simp [rightUnder20]

/-- A right on every prefix. All the work is done by the direct relation. -/
def invariant {Person Event : Type} (_log : List Event) (p : Person) (a : Activity) :=
  rightUnder20 p a

theorem atEveryPrefix {Person Event : Type} (xs : List Event) (p : Person) (a : Activity) :
    invariant xs p a = rightUnder20 p a := rfl

/-- A deliberately weaker approximation. The frozen modes have no right,
    and there is no binder from a premise into the beneficiary of a conclusion. -/
def weaker : Book := [
  ⟨"UDHR 20(1) / permission approximation", .both (.fact "this is an assembly")
    (.fact "the assembly is peaceful"), "the person", .may, "assemble"⟩,
  ⟨"UDHR 20(1) / permission approximation", .fact "this is association",
    "the person", .may, "associate"⟩]

def activityWorld (a : Activity) : World where
  judge q :=
    if q == "this is an assembly" then some (match a with | .assembly _ => true | _ => false)
    else if q == "the assembly is peaceful" then some (a == .assembly true)
    else if q == "this is association" then some (a == .association)
    else none

def check (b : Bool) : IO Unit := unless b do throw (IO.userError "failed held-out check")

def histories (o : Offer) (ms : List Message) : Nat → IO Nat
  | 0 => do
    check (direct o ms == (events o ms).ended)
    return 1
  | n+1 => do
    check (direct o ms == (events o ms).ended)
    let mut count := 1
    for m in receipt :: noise do count := count + (← histories o (m::ms) n)
    return count

def run : IO Unit := do
  let mut count := 0
  for irrevocable in [true,false] do
    let o := {target with irrevocable}
    count := count + (← histories o [] 4)
    for m in receipt :: noise do
      for t in [9,10,11] do
        let .ok f := inquire sale [saleWorld o m t] terminal | throw (IO.userError "missing input")
        check ((f == .always) == (t ≥ 10 && m == receipt))
  IO.println s!"CISG 17 — direct and event results agree on {count} prefixes."
  IO.println "30 single-message date checks passed. Same-day order lost by the clause adapter."
  for a in [Activity.assembly true, .assembly false, .association, .other] do
    let .ok answers := support weaker (activityWorld a) | throw (IO.userError "missing activity")
    check ((!answers.isEmpty) == rightUnder20 "unregistered person" a)
    check (invariant ([] : List Nat) "X" a == rightUnder20 "X" a)
  IO.println "UDHR 20(1) — 4 activity checks. The permission approximation lacks right and bearer."
  let some p := English.publish? (sale ++ weaker) | throw (IO.userError "round trip failed")
  IO.println (English.text p)

end First

def main := First.run
