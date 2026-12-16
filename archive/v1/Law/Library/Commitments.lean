import Law.Interfaces

/-! Statements, obligations and acts have separate identities. Timing and
    allocation are client policy, independent of the duty projection. -/
namespace Law.Book.Library.Commitments
open Law.Rel

private def parties := [("provider","people"), ("recipient","people"), ("item","items")]
private def terms := ("order","orders") :: parties ++ [("due","times")]
private def input (name : String) (args : Names) : Fact := ⟨⟨name,args⟩,true,none⟩

def claims : Interface where
  key := "Commitments — identified orders"
  roles := terms ++ [("statement ID","statements"),("said","times")]
  parameters := ["orders","people","items","times","statements"]
  exports := [input "statement" ["statement ID","provider","recipient","item","due","said"],
              input "undertakes" ["statement ID","order"]]
  keys := [⟨"statement",["statement ID"]⟩,⟨"claim",["order"]⟩]
  rules := r#"  "claim" for "order", "provider", "recipient", "item", "due"
    under "Prospective undertaking for this order" for some "statement ID", "said"
      if "statement" and "undertakes" and "said" precedes "due"
  "provider" must "deliver" towards "recipient" concerning "item" at "due"
    under "Performance owed on an order" for some "order" if "claim""#

/-- Reject competing assignments for a unit, leaving unrelated units usable.
    A contested assignment is data for review, not a malformed record. -/
def exclusive : Interface where
  key := "Allocation — exclusive"
  roles := [("unit","units"),("account","accounts"),("other account","accounts")]
  parameters := ["units","accounts"]
  exports := [input "assigned" ["unit","account"]]
  rules := r#"  "contested" for "unit"
    under "Competing assignments" for some "account", "other account"
      if "assigned" and "assigned" using "other account" as "account"
      and "account" differs from "other account"
  "credited" for "unit", "account"
    under "Uncontested assignment" if "assigned" and not "contested""#

def settlement : Interface where
  key := "Commitments — matching delivery"
  roles := terms ++ [("receipt","receipts"),("actual","times")]
  parameters := ["orders","people","items","times","receipts"]
  exports := [input "claim" (terms.map Prod.fst),
              input "delivery" ["receipt","provider","recipient","item","actual"],
              input "credited" ["receipt","order"], input "timely" ["actual","due"]]
  keys := [⟨"claim",["order"]⟩,⟨"delivery",["receipt"]⟩]
  rules := r#"  "discharged" for "order"
    under "Credited performance on the agreed terms" for some "provider", "recipient", "item", "due", "receipt", "actual"
      if "claim" and "delivery" and "timely" and "credited""#

end Law.Book.Library.Commitments
