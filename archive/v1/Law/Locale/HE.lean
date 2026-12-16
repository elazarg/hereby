import Law.Library.Events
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

private def events : Law.Rel.Env := [
  ("Events — by review","אירועים — עד מועד הבדיקה"),
  ("subject","נושא"),("event time","מועד האירוע"),("review","מועד"),("limit","גבול"),
  ("occurs","אירע"),("inspect","בדיקה"),("certified through","רישום מלא עד"),
  ("covered","כיסוי"),("occurred by review","כבר אירע"),("not yet","טרם אירע"),
  ("witnessed","נמצא תיעוד"),("Witness suffices","די בתיעוד חיובי"),("Positive answer","ממצא חיובי"),
  ("Certified interval","תחום הרישום"),("Observed event","אירוע מתועד"),("Certified absence","היעדר ברישום מלא"),
  ("Messages — delivery","הודעות — מסירה"),("message","הודעה"),("sender","שולח"),
  ("recipient","נמען"),("matter","עניין"),("dispatch","משלוח"),("receipt","קבלה"),
  ("about","תוכן ההודעה"),("send","לשלוח"),("arrived","הגיעה"),("sent","נשלחה"),
  ("delivered","נמסרה"),("Dispatch","משלוח הודעה"),("Same message and addressee","אותה הודעה ואותו נמען"),
  ("Evidence — written declaration","ראיות — הצהרה בכתב"),("document","מסמך"),
  ("declarant","מצהיר"),("declaration","הצהרה"),("written","בכתב"),("records","מתעד"),
  ("attributed to","מיוחס"),("declared in writing","הצהיר בכתב"),("Same document","אותו מסמך")]

def interfaces := Library.Events.interfaces events ++ Library.Orders.interfaces orders ++
  [Library.Social.familyWith "קשרים חברתיים — משפחה" "אדם" "קרוב" "אנשים" "האדם האחר נמנה עם בני המשפחה",
  directed "להושיט עזרה" "הושיט עזרה",
  directed "להודיע" "הודיע",directed "למסור את האבידה" "מסר את האבידה",withdrawal]

end Law.Book.Locale.HE
