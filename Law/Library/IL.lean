import Law.Interfaces

namespace Law.Book.Library.IL

/-- Placeholder for the office and its representatives at the time relevant
    to a case. No appointment or delegation rules have been encoded. -/
def attorneyGeneral : Interface where
  key := "ישראל — היועץ המשפטי לממשלה"
  roles := [("אדם","אנשים")]
  exports := [
    ⟨⟨"היועץ המשפטי לממשלה",["אדם"]⟩,false,none⟩,
    ⟨⟨"בא כוח היועץ המשפטי לממשלה",["אדם"]⟩,false,none⟩]

def interfaces := [attorneyGeneral]

end Law.Book.Library.IL
