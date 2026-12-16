import Law.Groups

/-! Converting an already issued state for a different reader.
    The readers can show different reports but must share the actions
    and receipts. Check both the initial map and all subsequent steps. -/
namespace Law.Routes
open Law.Continuations Law.Rel

abbrev Map := List Nat

def send (r : Map) (i : Nat) := r[i]?.getD 0

def follows (m n : Machine) (r : Map) :=
  m.menu == n.menu && r.length == m.nodes.length && m.states.all fun i =>
    n.states.contains (send r i) && m.menu.all fun a =>
      let x := m.act i a
      let y := n.act (send r i) a
      m.states.contains x.next && x.reply == y.reply && send r x.next == y.next

def finish (m : Machine) (s : Nat) : Script → Nat
  | [] => s
  | a :: more => finish m (m.act s a).next more

theorem commute {m n : Machine} {r : Map} (ok : follows m n r = true)
    (i : Nat) (start : i ∈ m.states) (q : Script) (legal : q ⊆ m.menu) :
    send r (finish m i q) = finish n (send r i) q := by
  simp only [follows,Bool.and_eq_true,List.all_eq_true,List.contains_iff_mem,beq_iff_eq] at ok
  induction q generalizing i with
  | nil => rfl
  | cons a more ih =>
    obtain ⟨⟨mem,_⟩,step⟩ := (ok.2 i start).2 a (legal (by simp))
    simp only [finish,ih _ mem (fun _ t => legal (List.mem_cons_of_mem _ t)),step]

/-- Match the variable facts themselves, not just display labels.
    Fixed rules and evidence are parameters of each edition. A route does
    not endorse changing them or establish equivalence of legal readings. -/
structure Release where
  bindings : List (Atom × String)
  domains : List (String × Names)
  rows : List Answers
  codes : List Nat
  table : Machine

def release (record : Record) (m : Machine) (rows : List Row) : Except String Release := do
  let some c := m.certify | throw "could not certify"
  unless rows.length == m.nodes.length do throw "file count mismatch"
  let publicDoc ← Law.Transfer.publish (m.shrink c.tests)
  unless rows.all (fun row => row.answers.map Prod.fst == record.labels) do
    throw "slots differ from record"
  return ⟨record.disputed,record.frame.domains,rows.map Row.answers,m.states.map (m.code c.tests),publicDoc.table⟩

def route (a b : Release) : Except String Map := do
  unless a.bindings == b.bindings && a.domains == b.domains do
    throw "different variable facts or domains"
  unless a.rows == b.rows && a.codes.length == a.rows.length && b.codes.length == b.rows.length do
    throw "require the same ordered private files"
  let r ← a.table.states.mapM fun s => do
    let i := a.codes.idxOf s
    needSome "unrepresented source state" b.codes[i]?
  unless a.codes.all (· < r.length) && a.codes.map (send r) == b.codes do
    throw "one existing code would have to select two different states"
  unless follows a.table b.table r do throw "incompatible steps"
  return r

end Law.Routes
