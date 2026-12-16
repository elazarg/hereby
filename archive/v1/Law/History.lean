/-! Trial B. Domain-specific event interpreters, without a shared rule syntax.
    Membership and service are fixed inputs. Attempt logs are kept even on refusal. -/
namespace Law.History

inductive Attendance where
  | arrive (member : String)
  | leave (member : String)
  deriving Repr

def present (members : List String) (log : List Attendance) : List String :=
  log.foldl (fun here e => match e with
    | .arrive x => if members.contains x then x :: here.erase x else here
    | .leave x => here.erase x) []

def quorum (members : List String) (log : List Attendance) : Bool :=
  decide (members.eraseDups.length < 2 * (present members log).length)

/-- The one resource is the opportunity to amend this particular pleading.
    Days are a case input, with calendar counting already resolved. -/
structure Amendment where
  available : Bool := true
  attempts : List (Nat × Bool) := []
  deriving Repr, DecidableEq

def file (dayServed : Nat) (s : Amendment) (day : Nat) : Amendment :=
  let allowed := s.available && dayServed ≤ day && day ≤ dayServed + 21
  ⟨s.available && !allowed, (day, allowed) :: s.attempts⟩

inductive Event where
  | issue (id : String) (consulted : Bool)
  | redeem (id : String)
  deriving Repr, DecidableEq

inductive Result where
  | issued | issuedInBreach | unavailable | paid | refused
  deriving Repr, DecidableEq

structure Ledger where
  stock : Nat
  live : List String := []
  spent : List String := []
  log : List (Event × Result) := []
  deriving Repr, DecidableEq

def step (s : Ledger) (event : Event) : Ledger :=
  let note (r : Result) := (event, r) :: s.log
  match event with
  | .issue k consulted =>
    if s.stock == 0 || s.live.contains k || s.spent.contains k then
      { s with log := note .unavailable }
    else
      { s with stock := s.stock - 1, live := k :: s.live, log := note (if consulted then .issued else .issuedInBreach) }
  | .redeem k =>
    if s.live.contains k then
      { s with live := s.live.erase k, spent := k :: s.spent, log := note .paid }
    else { s with log := note .refused }

def run (n : Nat) (events : List Event) := events.foldl step { stock := n }

def total (s : Ledger) := s.stock + s.live.length + s.spent.length

theorem conserved (s : Ledger) (e : Event) : total (step s e) = total s := by
  cases e with
  | issue k consulted =>
    simp only [step]
    split
    · rfl
    · rename_i h
      have hz : s.stock ≠ 0 := by intro he; simp [he] at h
      simp only [total, List.length_cons]
      omega
  | redeem k =>
    simp only [step]
    split
    · rename_i h
      have hk : k ∈ s.live := by simpa using h
      have := List.length_erase_of_mem hk
      have pos : 0 < s.live.length := List.length_pos_of_mem hk
      simp only [total, List.length_cons]
      omega
    · rfl

theorem conservedAll (s : Ledger) (events : List Event) :
    total (events.foldl step s) = total s := by
  induction events generalizing s with
  | nil => rfl
  | cons e rest ih => exact (ih _).trans (conserved s e)

/-- A single use is consumed by a successful amendment. No later filing restores it. -/
theorem used_stays_used (start : Nat) (days : List Nat) (s : Amendment)
    (used : s.available = false) :
    (days.foldl (file start) s).available = false := by
  induction days generalizing s with
  | nil => exact used
  | cons day rest ih =>
    apply ih
    simp [file, used]

/-- Once a voucher has been spent and is absent from the live set, no
    sequence of later events can restore it. -/
theorem spent_stays_spent (k : String) (events : List Event) (s : Ledger)
    (spent : k ∈ s.spent) (closed : k ∉ s.live) :
    k ∈ (events.foldl step s).spent ∧ k ∉ (events.foldl step s).live := by
  induction events generalizing s with
  | nil => exact ⟨spent, closed⟩
  | cons e rest ih =>
    apply ih
    · cases e <;> simp only [step] <;> split <;> simp [spent]
    · cases e with
      | issue id consulted =>
        by_cases eq : k = id
        · subst id
          simp [step, spent, closed]
        · simp only [step]; split <;> simp [eq, closed]
      | redeem id =>
        simp only [step]
        split
        · exact fun h => closed (List.mem_of_mem_erase h)
        · exact closed

end Law.History
