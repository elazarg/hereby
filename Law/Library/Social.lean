import Law.Interfaces

namespace Law.Book.Library.Social

/-- Membership in the family of a specified person under the applicable
    standard in this reading. No universal definition or symmetry assumed. -/
def family : Interface where
  key := "קשרים חברתיים — משפחה"
  roles := [("אדם","אנשים"),("קרוב","אנשים")]
  exports := [⟨⟨"האדם האחר נמנה עם בני המשפחה",["אדם","קרוב"]⟩,true,none⟩]

end Law.Book.Library.Social
