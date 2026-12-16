import Law.Interfaces

/-! Reusable questions about dated evidence. A case supplies the kind of
    event, the identity of its subject, and the applicable time scale. -/
namespace Law.Book.Library.Events
open Law.Rel

/-- Templates below contain only identifiers in quoted positions. Translate
    their vocabulary before the ordinary interface parser checks each rule. -/
private def template (terms : Env) (text : String) :=
  String.intercalate "\"" <| (text.splitOn "\"").zipIdx.map fun (word,i) =>
    if i % 2 == 1 then (terms.lookup word).getD word else word

private def word (terms : Env) (k : String) := (terms.lookup k).getD k

private def input (terms : Env) (k : String) (args : Names) : Fact :=
  ⟨⟨word terms k,args.map (word terms)⟩,true,none⟩

private def roles (terms : Env) (xs : Env) := xs.map fun (k,d) => (word terms k,d)

/-- A witnessed occurrence is sufficient for a positive result. A negative
    result requires certification for this subject through the review date.
    Earlier occurrences are not cancelled by subsequent events. -/
def observation (terms : Env) : Interface where
  key := word terms "Events — by review"
  roles := roles terms [("subject","subjects"),("event time","times"),("review","times"),("limit","times")]
  parameters := ["subjects","times"]
  exports := [input terms "occurs" ["subject","event time"],
              input terms "inspect" ["subject","review"],
              input terms "certified through" ["subject","limit"]]
  rules := template terms r#"  "witnessed" for "subject", "review"
    under "Observed event" for some "event time"
      if "inspect" and "occurs" and "event time" is no later than "review"
  "covered" for "subject", "review"
    under "Witness suffices" if "witnessed"
    under "Certified interval" for some "limit"
      if "inspect" and "certified through" and "review" is no later than "limit"
  "occurred by review" for "subject", "review"
    only when "covered"
    under "Positive answer" if "witnessed"
  "not yet" for "subject", "review"
    only when "covered"
    under "Certified absence" if not "occurred by review""#

/-- One message ID per dispatch. Arrival is an observation at the addressee.
    Each client decides whether sending, arrival or knowledge matters. -/
def delivery (terms : Env) : Interface where
  key := word terms "Messages — delivery"
  roles := roles terms [("message","messages"),("sender","people"),("recipient","people"),
    ("matter","matters"),("dispatch","times"),("receipt","times")]
  parameters := ["messages","people","matters","times"]
  exports := [
    input terms "about" ["message","matter"],
    ⟨(Action.mk .did (word terms "sender") (word terms "send") (some (word terms "recipient"))
      (word terms "message") (some (word terms "dispatch"))).atom,true,none⟩,
    input terms "arrived" ["message","recipient","receipt"]]
  rules := template terms r#"  "sent" for "message", "sender", "recipient", "matter", "dispatch"
    under "Dispatch" if "about" and "sender" did "send" towards "recipient" concerning "message" at "dispatch"
  "delivered" for "message", "sender", "recipient", "matter", "receipt"
    under "Same message and addressee" for some "dispatch"
      if "sent" and "arrived" and "dispatch" is no later than "receipt""#

/-- The document must carry this declaration and be attributable to the
    declarant. The source of attribution and the legal effect stay external. -/
def writing (terms : Env) : Interface where
  key := word terms "Evidence — written declaration"
  roles := roles terms [("document","documents"),("declarant","people"),("declaration","declarations")]
  parameters := ["documents","people","declarations"]
  exports := [input terms "written" ["document"],input terms "records" ["document","declaration"],
              input terms "attributed to" ["document","declarant"]]
  rules := template terms r#"  "declared in writing" for "declaration", "declarant"
    under "Same document" for some "document"
      if "records" and "written" and "attributed to""#

def interfaces (terms : Env) := [observation terms,delivery terms,writing terms]

end Law.Book.Library.Events
