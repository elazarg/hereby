import First
import Schemas

/-! Comparisons on now-familiar examples. These cannot improve the first score. -/
open Schemas

namespace Second

def saleMatch (c : Sale.Condition) (o : First.Offer) (m : First.Message) : Bool :=
  match c with
  | .reference => o.key == m.key
  | .rejection => m.rejection
  | .arrival => m.reached == some o.offeror

theorem sale_agrees (o : First.Offer) (ms : List First.Message) :
    trigger saleMatch Sale.terms o ms = First.direct o ms := by
  simp [trigger, Body.items, Sale.terms, saleMatch, First.direct,
    First.qualifies, Bool.and_assoc]

def mentions (rights : Body Declaration.Freedom) (p : Person) : First.Activity → Bool
  | .assembly true => protects rights ⟨p, .peacefulAssembly⟩
  | .association => protects rights ⟨p, .association⟩
  | _ => false

theorem rights_agree (p : Person) (a : First.Activity) :
    mentions Declaration.rights p a = First.rightUnder20 p a := by
  cases a with
  | assembly peaceful => cases peaceful <;> rfl
  | association | other => rfl

/-- Verify that editing the clause changes the result, even when the heading
    and the other clauses are unchanged. -/
example : trigger saleMatch ⟨.reference, [.rejection]⟩ First.target [First.sent] = some 0 ∧
    trigger saleMatch Sale.terms First.target [First.sent] = none := by decide +kernel

example : mentions ⟨.association, []⟩ 23 (.assembly true) = false ∧
    mentions Declaration.rights 23 (.assembly true) = true := by decide +kernel

def run : IO Unit := do
  let mut count := 0
  for d in [9:34] do
    for e in [d:34] do
      let s := [d,e].foldl (Law.History.file 10) {}
      let whereUsed := ((s.attempts.reverse.zipIdx).find? (fun r => r.1.2)).map Prod.snd
      First.check (trigger Pleading.test Pleading.terms 10 [d,e] == whereUsed)
      count := count+1
  IO.println s!"The same first-event operation matched the {count} amendment histories."
  IO.println (render Sale.words Sale.terms)
  IO.println (render Pleading.words Pleading.terms)
  IO.println (render Declaration.words Declaration.rights)

#eval run
#print axioms Law.History.conservedAll
#print axioms Law.History.used_stays_used
#print axioms Law.History.spent_stays_spent
#print axioms Law.English.injective
#print axioms Schemas.read_render
#print axioms Schemas.injective
#print axioms Second.sale_agrees
#print axioms Second.rights_agree
end Second
