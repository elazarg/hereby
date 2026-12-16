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

/-- Each body can be imported independently. Statutes define their own classes. -/
def institution (body : String) :=
  Interface.identity ("ישראל — " ++ body) "הגוף" "גופים" ("הגוף הוא " ++ body) body

def interfaces := attorneyGeneral ::
  ["משטרת ישראל", "מגן דוד אדום", "שירות הכבאות"].map institution

end Law.Book.Library.IL
