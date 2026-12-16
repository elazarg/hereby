import Law.Interfaces

namespace Law.Book.Library.Occurrences

/-- Each occurrence ID identifies one happening, independent of its date.
    A classification applies to that whole occurrence for one purpose.
    Use separate IDs for independently classified contributions to a joint act.
    Clients may supply either input by rule. Neither input implies the other. -/
def classification : Interface where
  key := "Occurrences — classification by purpose"
  roles := [("occurrence","occurrences"),("actor","people"),("kind","kinds"),
            ("purpose","purposes"),("category","categories")]
  exports := [
    ⟨⟨"act occurred",["occurrence","actor","kind"]⟩,true,none⟩,
    ⟨⟨"occurrence counts as",["occurrence","category","purpose"]⟩,true,none⟩]
  rules := r#"  "classified act" for "occurrence", "actor", "kind", "category", "purpose"
    under "Occurrences — qualification of the same act"
      if "act occurred" and "occurrence counts as""#

end Law.Book.Library.Occurrences
