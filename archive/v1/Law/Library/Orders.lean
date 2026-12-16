import Law.Interfaces

/-! Optional model of an exercise of power. An order is identified separately
    from its item. A client supplies the source of power and current force.
    No inference goes from permission to an order, or from issue to validity. -/
namespace Law.Book.Library.Orders
open Law.Rel Law.Draft

/-- Names are parameters. The argument positions, joins and rules stay fixed. -/
structure Terms where
  exercise : String := "Orders — exercise of power"
  consequence : String := "Orders — reimbursement"
  debtor : String := "debtor"
  creditor : String := "creditor"
  item : String := "item"
  order : String := "order"
  parties : String := "people"
  items : String := "items"
  orders : String := "orders"
  power : String := "power to impose obligation"
  issued : String := "order issued"
  operative : String := "order in force"
  imposed : String := "obligation imposed by operative order"
  reimburse : String := "reimburse"

def interfaces (t : Terms := {}) : List Interface :=
  let roles := [(t.debtor,t.parties),(t.creditor,t.parties),(t.item,t.items)]
  let args := roles.map Prod.fst
  let input := fun key xs => Fact.mk ⟨key,xs⟩ true none
  let effect : Action := ⟨.must,t.debtor,t.reimburse,some t.creditor,t.item,none⟩
  [ { key := t.exercise
      roles := (t.order,t.orders) :: roles
      exports := [input t.power args,input t.issued (t.order :: args),input t.operative [t.order]]
      rules := "  " ++ Atom.text ⟨t.imposed,args⟩ ++ "\n    under " ++ quote t.exercise ++
        " for some " ++ quote t.order ++ " if " ++
        String.intercalate " and " ([t.power,t.issued,t.operative].map quote) },
    { key := t.consequence
      roles := roles
      exports := [input t.imposed args]
      rules := "  " ++ effect.text ++ "\n    under " ++ quote t.consequence ++ " if " ++ quote t.imposed } ]

end Law.Book.Library.Orders
