import Law.Interfaces

/-! Identity and issuance only. A client supplies authority to issue a grant,
    and decides which history (including revocations) to use. -/
namespace Law.Book.Library.Grants

def issuance : Interface where
  key := "Grants — issuance"
  roles := [("grant","grants"),("issuer","people"),("delegate","people"),
            ("scope","scopes"),("issued","times")]
  parameters := ["grants","people","scopes","times"]
  exports := [⟨⟨"instrument",["grant","issuer","delegate","scope","issued"]⟩,true,none⟩,
              ⟨⟨"can confer",["issuer","scope","issued"]⟩,true,none⟩]
  keys := [⟨"instrument",["grant"]⟩]
  rules := r#"  "conferred" for "grant", "delegate", "scope", "issued"
    under "Issued within authority" for some "issuer" if "instrument" and "can confer""#

end Law.Book.Library.Grants
