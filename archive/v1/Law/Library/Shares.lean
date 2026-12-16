import Law.Interfaces

/-! A finite allocation policy, independent of the rule that admits an instruction.
    All movements at a timestamp draw on the same pre-transfer balances. -/
namespace Law.Book.Library.Shares
open Law.Rel Law.Draft

def contract : Interface where
  key := "Shares — reject competing overdrafts"
  roles := [("asset","assets"),("holder","people"),("sender","people"),("recipient","people"),
            ("instruction","instructions"),("amount","units"),("instant","times")]
  exports := [
    ⟨⟨"issued",["asset","amount"]⟩,false,none⟩,
    ⟨⟨"opening units",["asset","holder","amount"]⟩,false,none⟩,
    ⟨⟨"move",["instruction","asset","sender","recipient","amount","instant"]⟩,false,none⟩,
    ⟨⟨"eligible",["instruction"]⟩,true,none⟩]
  computed := [
    ⟨"executed",["instruction"]⟩, ⟨"overdrawn",["instruction"]⟩,
    ⟨"closing units",["asset","holder","instant","amount"]⟩]

structure Move where
  key : String
  asset : String
  sender : String
  recipient : String
  amount : Nat
  time : Nat

abbrev Holdings := List (String × Nat)

private def amountFor (xs : List Move) (p : Move → Bool) :=
  ((xs.filter p).map Move.amount).sum

/-- Check the entire sender batch before crediting anyone. -/
def settle (opening : Holdings) (xs : List Move) : Holdings × List Move × List Move :=
  let (paid,denied) := xs.partition fun m =>
    amountFor xs (·.sender == m.sender) ≤ (opening.lookup m.sender).getD 0
  let closing := opening.map fun (who,n) =>
    (who,n - amountFor paid (·.sender == who) + amountFor paid (·.recipient == who))
  (closing,paid,denied)

private def positive (r : Record) (key : String) : Except String (List Names) := do
  unless r.closed.contains key do throw ("need Complete for " ++ key)
  return r.fixed.filterMap fun (a,b) => if b && a.name == key then some a.args else none

private def total (xs : Holdings) := (xs.map Prod.snd).sum

private def amounts (names : Names) (ms : List Move) (key : Move → String) :=
  (names.map fun who => amountFor ms (fun m => key m == who)).sum

private theorem addOne (names : Names) (m : Move) (ms : List Move) (key : Move → String)
    (nd : names.Nodup) :
    amounts names (m :: ms) key =
      amounts names ms key + if key m ∈ names then m.amount else 0 := by
  induction names with
  | nil => simp [amounts]
  | cons a l ih =>
    obtain ⟨h,nd⟩ := List.nodup_cons.mp nd
    specialize ih nd
    unfold amounts at *
    simp only [List.map_cons,List.sum_cons]
    rw [ih]
    by_cases eq : key m = a
    · simp [amountFor,eq,h]; omega
    · simp [amountFor,eq]; omega

private theorem distributed (names : Names) (ms : List Move) (key : Move → String)
    (nd : names.Nodup) (valid : ∀ m ∈ ms, key m ∈ names) :
    amounts names ms key = (ms.map Move.amount).sum := by
  induction ms with
  | nil =>
    induction names with
    | nil => rfl
    | cons a l ih =>
      have e := ih (List.nodup_cons.mp nd).2 (by simp)
      unfold amounts at *
      simpa [amountFor] using e
  | cons m ms ih =>
    rw [addOne _ _ _ _ nd, ite_eq_left (valid m (by simp)),ih (by intro z hz; exact valid z (by simp [hz]))]
    simp [Nat.add_comm]

private theorem lookupHeld (h : Holdings) (nd : (h.map Prod.fst).Nodup)
    (a : String) (v : Nat) (mem : (a,v) ∈ h) : h.lookup a = some v := by
  induction h with
  | nil => simp at mem
  | cons x xs ih =>
    obtain ⟨away,rest⟩ := List.nodup_cons.mp nd
    rcases List.mem_cons.mp mem with e|m
    · subst x; simp
    · have ne : a ≠ x.1 := by
        intro eq
        exact away (List.mem_map.mpr ⟨(a,v),m,eq⟩)
      have neq : (a == x.1) = false := by simp [ne]
      cases x
      simp only [List.lookup,neq,ih rest m]

private theorem bounded (h : Holdings) (ms : List Move) (nd : (h.map Prod.fst).Nodup)
    (a : String) (v : Nat) (mem : (a,v) ∈ h) :
    amountFor (settle h ms).2.1 (·.sender == a) ≤ v := by
  rw [amountFor]
  simp only [settle,List.partition_eq_filter_filter,List.filter_filter]
  have e := lookupHeld h nd a v mem
  by_cases fits : amountFor ms (·.sender == a) ≤ v
  · have same : (fun m : Move => (m.sender == a) && decide (amountFor ms (·.sender == m.sender) ≤
        (h.lookup m.sender).getD 0)) = (fun m => m.sender == a) := by
      funext m
      by_cases q : m.sender = a <;> simp [q,e,fits]
    rw [same]
    exact fits
  · have none : (fun m : Move => (m.sender == a) && decide (amountFor ms (·.sender == m.sender) ≤
        (h.lookup m.sender).getD 0)) = (fun _ => false) := by
      funext m
      by_cases q : m.sender = a <;> simp [q,e,fits]
    rw [none, List.filter_eq_nil_iff.mpr (by simp)]
    simp

private theorem account (h : Holdings) (ms : List Move)
    (safe : ∀ a v, (a,v) ∈ h → amountFor ms (·.sender == a) ≤ v) :
    total (h.map fun (who,n) => (who,n - amountFor ms (·.sender == who) +
      amountFor ms (·.recipient == who))) + amounts (h.map Prod.fst) ms Move.sender =
    total h + amounts (h.map Prod.fst) ms Move.recipient := by
  induction h with
  | nil => rfl
  | cons x xs ih =>
    obtain ⟨a,v⟩ := x
    specialize ih (fun a v m => safe a v (List.mem_cons_of_mem _ m))
    have b := safe a v (by simp)
    simp only [total,amounts,List.map_cons,List.sum_cons] at *
    omega

/-- Conservation for every batch, independent of enumeration and issue size. -/
theorem conserved (h : Holdings) (ms : List Move) (nd : (h.map Prod.fst).Nodup)
    (valid : ∀ m ∈ ms, m.sender ∈ h.map Prod.fst ∧ m.recipient ∈ h.map Prod.fst) :
    ((settle h ms).1.map Prod.snd).sum = (h.map Prod.snd).sum := by
  have included : ∀ m ∈ (settle h ms).2.1, m ∈ ms := by
    simp only [settle,List.partition_eq_filter_filter]
    exact fun _ hm => (List.mem_filter.mp hm).1
  have e := account h (settle h ms).2.1 (bounded h ms nd)
  rw [distributed _ _ _ nd (fun m hm => (valid m (included m hm)).1),
      distributed _ _ _ nd (fun m hm => (valid m (included m hm)).2)] at e
  exact Nat.add_right_cancel e

private def issued (rows : List Names) (asset : String) : Except String Nat := do
  let [[_,v]] := rows.filter (·.head? == some asset) | throw ("need one issue for " ++ asset)
  let n ← quantity v
  if n == 0 then throw "empty issue"
  return n

private def opening (rows : List Names) (asset : String) (people : Names) : Except String Holdings :=
  people.mapM fun who => do
    match rows.filter (fun row => row.take 2 == [asset,who]) with
    | [] => return (who,0)
    | [[_,_,v]] => return (who,← quantity v)
    | _ => throw ("multiple opening balances for " ++ who ++ " in " ++ asset)

def run (r : Record) (eligible : Lookup) : Except String (List Hit) := do
  let domain := fun k => (r.frame.domains.lookup k).getD []
  let time := fun t => needSome ("missing timestamp for " ++ t) (r.frame.times.lookup ("times",t))
  let clocks ← (domain "times").mapM fun t => do return (t,← time t)
  let units := domain "units"
  for u in units do discard <| quantity u
  let issues ← positive r "issued"
  let holdings ← positive r "opening units"
  let instructions ← positive r "move"
  let mut moves := []
  for key in domain "instructions" do
    let [[_,asset,sender,recipient,n,t]] := instructions.filter (·.head? == some key)
      | throw ("need exactly one movement for " ++ key)
    let amount ← quantity n
    if amount == 0 || sender == recipient then throw ("invalid movement " ++ key)
    if ← eligible ⟨"eligible",[key]⟩ then
      moves := Move.mk key asset sender recipient amount (← time t) :: moves
  let mut hits := #[]
  for asset in domain "assets" do
    let supply ← issued issues asset
    let mut held ← opening holdings asset (domain "people")
    unless total held == supply do throw ("opening total differs from issue for " ++ asset)
    for tick in (clocks.map Prod.snd).eraseDups.mergeSort do
      let batch := moves.filter fun m => m.asset == asset && m.time == tick
      let (after,paid,denied) := settle held batch
      unless total after == supply do throw ("conservation failure for " ++ asset)
      held := after
      for m in paid do
        hits := hits.push (Hit.mk "Shares — covered batch" [] ⟨"executed",[m.key]⟩)
      for m in denied do
        hits := hits.push (Hit.mk "Shares — insufficient opening balance" [] ⟨"overdrawn",[m.key]⟩)
      for (t,_) in clocks.filter (·.2 == tick) do
        for (who,n) in held do
          unless units.contains (toString n) do throw s!"missing closing amount {n} in units"
          hits := hits.push (Hit.mk "Shares — after settlement" []
            ⟨"closing units",[asset,who,t,toString n]⟩)
  return hits.toList

end Law.Book.Library.Shares
