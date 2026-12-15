import Law.Routes

/-! One finite stock of named units. No replenishment, no substitution.
    An accepted action may leave the stock unchanged. A refusal must. -/
namespace Law.Units
open Law.Continuations Law.Routes

structure Account where
  stock : Nat → List String
  charge : Nat → String → Option String

def valid (m : Machine) (book : Account) :=
  m.states.all fun s => m.menu.all fun a =>
    let e := m.act s a
    m.states.contains e.next &&
      match book.charge s a with
      | none => book.stock e.next == book.stock s
      | some k => e.reply.isSome && (book.stock s).contains k &&
          book.stock e.next == (book.stock s).erase k

def spent (m : Machine) (book : Account) (s : Nat) : Script → List String
  | [] => []
  | a :: as => (book.charge s a).toList ++ spent m book (m.act s a).next as

/-- Preserve the identity of every unit. A numeric invariant alone
    would admit paying for one person's A by consuming someone else's B. -/
theorem partition {m : Machine} {book : Account} (ok : valid m book = true)
    (s : Nat) (hs : s ∈ m.states) (q : Script) (legal : q ⊆ m.menu) :
    (book.stock s).Perm (spent m book s q ++ book.stock (finish m s q)) := by
  simp only [valid,List.all_eq_true,Bool.and_eq_true,List.contains_iff_mem] at ok
  induction q generalizing s with
  | nil => simp [spent,finish]
  | cons a more ih =>
    obtain ⟨mem,change⟩ := ok s hs a (legal (by simp))
    have rest := ih _ mem (fun _ t => legal (List.mem_cons_of_mem _ t))
    cases e : book.charge s a with
    | none =>
      simp only [e,beq_iff_eq] at change
      simp only [spent,e,Option.toList_none,List.nil_append,finish]
      rwa [change] at rest
    | some k =>
      simp only [e,Bool.and_eq_true,List.contains_iff_mem,beq_iff_eq] at change
      rw [change.2] at rest
      simp only [spent,e,Option.toList_some,List.cons_append,List.nil_append,finish]
      exact (List.perm_cons_erase change.1.2).trans (rest.cons k)

theorem once {m : Machine} {book : Account} (ok : valid m book = true)
    (s : Nat) (hs : s ∈ m.states) (unique : (book.stock s).Nodup)
    (q : Script) (legal : q ⊆ m.menu) :
    (spent m book s q ++ book.stock (finish m s q)).Nodup ∧
    (spent m book s q).length + (book.stock (finish m s q)).length = (book.stock s).length := by
  have p := partition ok s hs q legal
  exact ⟨p.nodup unique, by simpa using p.length_eq.symm⟩

end Law.Units
