import Law.Library.Evidence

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
def access : Interface := Evidence.unopposed "Access — availability" parties {
  yes := "access granted", no := "access denied", conflict := "conflicting access"
  settled := "access settled", positive := "available", negative := "unavailable"
  clash := "Opposed findings", yesOnly := "Unopposed grant", noOnly := "Unopposed refusal"
  accept := "Access established", reject := "Exclusion established" }

end Law.Book.Library.Promises
