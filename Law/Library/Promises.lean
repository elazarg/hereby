import Law.Interfaces

/-! A promise to deliver and access under a rule are independent.
The client supplies the force of a statement and the evidence for access. -/
namespace Law.Book.Library.Promises
open Law.Rel

private def parties := [("provider","people"), ("recipient","people"), ("item","items"), ("due","times")]
private def delivery := parties.map Prod.fst
private def utterance := delivery ++ ["said"]
private def input (name : String) (args : Names) : Fact := ⟨⟨name,args⟩,true,none⟩

/-- One unconditional performance per provider, recipient, item and due time.
    A statement about yesterday cannot create a prospective commitment. -/
def promise : Interface where
  key := "Promises — dated delivery"
  roles := parties ++ [("said","times")]
  parameters := ["people","items","times"]
  exports := [input "assurance" utterance, input "undertaking" utterance,
    ⟨(Action.mk .did "provider" "deliver" (some "recipient") "item" (some "due")).atom,true,none⟩]
  rules := r#"  "promised" for "provider", "recipient", "item", "due", "said"
    under "Prospective undertaking" if "assurance" and "undertaking" and "said" precedes "due"
  "provider" must "deliver" towards "recipient" concerning "item" at "due"
    under "Performance owed" for some "said" if "promised"
    fulfilled as "promise kept"
    under "Matching delivery" if "provider" did "deliver" towards "recipient" concerning "item" at "due""#

/-- Availability to this recipient from this provider on this date.
    Both silence and contradictory evidence leave the question unsettled. -/
def access : Interface where
  key := "Access — availability"
  roles := parties
  parameters := ["people","items","times"]
  exports := [input "access granted" delivery, input "access denied" delivery]
  rules := r#"  "conflicting access" for "provider", "recipient", "item", "due"
    under "Opposed findings" if "access granted" and "access denied"
  "access settled" for "provider", "recipient", "item", "due"
    under "Unopposed grant" if "access granted" and not "access denied"
    under "Unopposed refusal" if "access denied" and not "access granted"
  "available" for "provider", "recipient", "item", "due"
    only when "access settled"
    under "Access established" if "access granted"
  "unavailable" for "provider", "recipient", "item", "due"
    only when "access settled"
    under "Exclusion established" if "access denied""#

end Law.Book.Library.Promises
