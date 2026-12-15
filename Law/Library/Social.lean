import Law.Interfaces

namespace Law.Book.Library.Social

/-- Directed membership under a supplied standard. No automatic symmetry. -/
def familyWith (key := "Social — family") (person := "person") (relative := "relative")
    (domain := "people") (predicate := "relative is a member of the family") : Interface where
  key := key
  roles := [(person,domain),(relative,domain)]
  exports := [⟨⟨predicate,[person,relative]⟩,true,none⟩]

def family : Interface := familyWith (key := "Social — family")

end Law.Book.Library.Social
