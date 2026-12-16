/-! Comparing what two offices will see under arbitrary finite sequences
    of downstream actions. A refused attempt has a reply too. -/
namespace Law.Continuations

abbrev View := List String
abbrev Script := List String
abbrev Trace := List (View × Option String)

structure Edge where
  reply : Option String
  next : Nat
  deriving Repr, DecidableEq

structure Node where
  report : View
  edges : List Edge
  deriving Repr, DecidableEq, Inhabited

structure Machine where
  menu : List String
  nodes : List Node
  deriving Repr, DecidableEq

namespace Machine

def states (m : Machine) := List.range m.nodes.length
def see (m : Machine) (s : Nat) := (m.nodes[s]?.getD default).report

def act (m : Machine) (s : Nat) (a : String) : Edge :=
  let row := m.nodes[s]?.getD default
  row.edges[m.menu.idxOf a]?.getD ⟨none,s⟩

def trace (m : Machine) (s : Nat) : Script → Trace
  | [] => [(m.see s,none)]
  | a::as =>
    let e := m.act s a
    (m.see s,e.reply) :: m.trace e.next as

def signature (m : Machine) (qs : List Script) (s : Nat) :=
  qs.map (m.trace s)

def indistinguishable (m : Machine) (s t : Nat) :=
  ∀ q : Script, q ⊆ m.menu → m.trace s q = m.trace t q

/-- The receiver has only the public machine, plus a starting index. -/
def simulates (m n : Machine) (send : Nat → Nat) :=
  m.menu == n.menu && m.states.all fun s =>
    n.states.contains (send s) && m.see s == n.see (send s) && m.menu.all fun a =>
      let x := m.act s a
      let y := n.act (send s) a
      m.states.contains x.next && x.reply == y.reply && send x.next == y.next

theorem replay {m n : Machine} {send : Nat → Nat} (ok : m.simulates n send = true)
    (s : Nat) (hs : s ∈ m.states) (q : Script) (allowed : q ⊆ m.menu) :
    m.trace s q = n.trace (send s) q := by
  simp only [simulates,Bool.and_eq_true,beq_iff_eq,List.contains_iff_mem,List.all_eq_true] at ok
  induction q generalizing s with
  | nil => simp [trace,(ok.2 s hs).1.2]
  | cons a rest ih =>
    obtain ⟨⟨_,report⟩,step⟩ := ok.2 s hs
    obtain ⟨⟨mem,rep⟩,next⟩ := step a (allowed (by simp))
    have h := ih _ mem (fun _ t => allowed (List.mem_cons_of_mem _ t))
    simp only [trace,report,rep,h,next]

def codes (m : Machine) (qs : List Script) :=
  (m.states.map (m.signature qs)).eraseDups

def code (m : Machine) (qs : List Script) : Nat → Nat :=
  let keys := m.codes qs
  fun s => keys.idxOf (m.signature qs s)

def shrink (m : Machine) (qs : List Script) : Machine :=
  let all := m.states.map (m.signature qs)
  let keys := all.eraseDups
  let nodes := keys.map fun key =>
    let s := all.idxOf key
    Node.mk (m.see s) (m.menu.map fun a =>
      let e := m.act s a
      {e with next := keys.idxOf (m.signature qs e.next)})
  ⟨m.menu,nodes⟩

def respects (m : Machine) (key : Nat → Nat) :=
  ∀ s ∈ m.states, ∀ t ∈ m.states, key s = key t → m.indistinguishable s t

structure Certificate (m : Machine) where
  tests : List Script
  valid : ∀ q ∈ tests, q ⊆ m.menu
  closed : m.simulates (m.shrink tests) (m.code tests) = true

variable {m : Machine}

theorem Certificate.exact (c : Certificate m) (s t : Nat)
    (hs : s ∈ m.states) (ht : t ∈ m.states) :
    m.code c.tests s = m.code c.tests t ↔ m.indistinguishable s t := by
  constructor
  · intro eq q allowed
    rw [replay c.closed s hs q allowed,replay c.closed t ht q allowed,eq]
  · intro agree
    have same : m.signature c.tests s = m.signature c.tests t := by
      apply List.map_congr_left
      exact fun q h => agree q (c.valid q h)
    simp only [code,same]

/-- Every safe deterministic handoff makes at least these distinctions. -/
theorem Certificate.least (c : Certificate m) {key : Nat → Nat}
    (safe : m.respects key) {s t : Nat} (hs : s ∈ m.states) (ht : t ∈ m.states)
    (same : key s = key t) : m.code c.tests s = m.code c.tests t :=
  (c.exact s t hs ht).mpr (safe s hs t ht same)

def verify (m : Machine) (tests : List Script) : Option (Certificate m) :=
  if h : (tests.all (fun q => q.all m.menu.contains)) = true ∧
      m.simulates (m.shrink tests) (m.code tests) = true then
    some ⟨tests,by simpa [List.subset_def] using h.1,h.2⟩
  else none

/-- Split classes by adding actions to the front of distinguishing scripts.
    Keep just tests which actually split an existing class. Stop only on
    a checked simulation certificate. Fuel exhaustion is an error. -/
def generate (m : Machine) (qs : List Script) : Nat → Option (Certificate m)
  | 0 => m.verify qs
  | fuel+1 =>
    match m.verify qs with
    | some c => some c
    | none =>
      let candidates := m.menu.flatMap fun a => qs.map (a :: ·)
      let extended := candidates.foldl (fun (acc : List Script × Nat) q =>
        let next := acc.1 ++ [q]
        let k := (m.codes next).length
        if k > acc.2 then (next,k) else acc) (qs,(m.codes qs).length)
      if extended.1 == qs then none else m.generate extended.1 fuel

def certify (m : Machine) := m.generate [[]] m.nodes.length

/-- A concrete collision in a proposed public key. -/
def collision (m : Machine) (qs : List Script) (key : Nat → View) :
    Option (Nat × Nat × Script) := Id.run do
  for q in qs do
    for s in m.states do
      for t in m.states do
        if s < t && key s == key t && m.trace s q != m.trace t q then
          return some (s,t,q)
  return none

end Machine
end Law.Continuations

namespace Law.Continuations.Machine
variable {m : Machine}

/-- Test an existing export vocabulary. Equality of its values must imply
    equality of the certified code, with no requirement on unused data. -/
def adequate (c : Certificate m) (key : Nat → View) :=
  let ids := m.code c.tests
  m.states.all fun s => m.states.all fun t =>
    key s != key t || ids s == ids t

theorem adequate_iff (c : Certificate m) (key : Nat → View) :
    adequate c key = true ↔
    ∀ s ∈ m.states, ∀ t ∈ m.states, key s = key t → m.indistinguishable s t := by
  simp only [adequate,List.all_eq_true,Bool.or_eq_true,beq_iff_eq,bne_iff_ne]
  constructor
  · intro ok s hs t ht eq
    exact (c.exact s t hs ht).mp ((ok s hs t ht).resolve_left (by simp [eq]))
  · intro ok s hs t ht
    by_cases e : key s = key t
    · exact .inr ((c.exact s t hs ht).mpr (ok s hs t ht e))
    · exact .inl e

/-- A receiver allowed to stop or to branch on a reply sees the same
    transcript. Arbitrarily long terminating interactions use finite fuel. -/
def interact (m : Machine) (client : Trace → View → Option String) :
    Nat → Nat → Trace → Trace
  | 0, s, past => past ++ [(m.see s,none)]
  | k+1, s, past =>
    match client past (m.see s) with
    | none => past ++ [(m.see s,none)]
    | some a =>
      if m.menu.contains a then
        let e := m.act s a
        m.interact client k e.next (past ++ [(m.see s,e.reply)])
      else past ++ [(m.see s,none)]

theorem adaptive {n : Machine} {send : Nat → Nat} (ok : m.simulates n send = true)
    (s : Nat) (hs : s ∈ m.states) (client : Trace → View → Option String)
    (fuel : Nat) (past : Trace) :
    m.interact client fuel s past = n.interact client fuel (send s) past := by
  simp only [simulates,Bool.and_eq_true,beq_iff_eq,List.contains_iff_mem,List.all_eq_true] at ok
  induction fuel generalizing s past with
  | zero => simp [interact,(ok.2 s hs).1.2]
  | succ k ih =>
    obtain ⟨⟨_,see⟩,step⟩ := ok.2 s hs
    simp only [interact,see,← ok.1]
    split
    · rfl
    next a _ =>
      split
      next h =>
        obtain ⟨⟨mem,rep⟩,nxt⟩ := step a (List.contains_iff_mem.mp h)
        simp only [rep,ih _ mem,nxt]
      · rfl

end Law.Continuations.Machine
