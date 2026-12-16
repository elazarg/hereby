import Law.Library.Orders
import Law.Library.Social

namespace Law.Book.Locale.HE

/-- A vocabulary contributes readable forms, never permissions or duties.
    The client binds the participant roles like any other import. -/
private def directed (verb past : String) : Interface where
  key := "פעולות — " ++ verb
  roles := [("פועל","אנשים"),("נמען","אנשים")]
  exports := []
  forms := [
    ⟨.must,verb,"פועל",some "נמען","חייב " ++ verb,"ל","he","ה"⟩,
    ⟨.may,verb,"פועל",some "נמען","רשאי " ++ verb,"ל","he","ה"⟩,
    ⟨.intends,verb,"פועל",some "נמען","מתכוון " ++ verb,"ל","he","ה"⟩,
    ⟨.did,verb,"פועל",some "נמען",past,"ל","he","ה"⟩]

def withdrawal : Interface where
  key := "פעולות — לחזור בו"
  roles := [("פועל","אנשים")]
  exports := []
  forms := [⟨.did,"לחזור בו","פועל",none,"חזר בו","","he",""⟩]

private def orders : Library.Orders.Terms where
  exercise := "צווים — הפעלת סמכות"
  consequence := "צווים — שיפוי"
  debtor := "החייב"
  creditor := "הזכאי"
  item := "הפריט"
  order := "הצו"
  parties := "אנשים"
  items := "פריטים"
  orders := "צווים"
  power := "בית המשפט מוסמך להטיל את החיוב"
  issued := "בית המשפט נתן את הצו"
  operative := "הצו בתוקף"
  imposed := "החיוב נקבע בצו תקף"
  reimburse := "לשפות"

def interfaces := Library.Orders.interfaces orders ++
  [Library.Social.familyWith "קשרים חברתיים — משפחה" "אדם" "קרוב" "אנשים" "האדם האחר נמנה עם בני המשפחה",
  directed "להושיט עזרה" "הושיט עזרה",
  directed "להודיע" "הודיע",directed "למסור את האבידה" "מסר את האבידה",withdrawal]

end Law.Book.Locale.HE
