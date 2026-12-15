import Law.Projection

/-! A second surface for the existing book language. A quoted identifier
    is data in either surface, even if it contains a keyword. -/
namespace Law.Book
namespace Hebrew

/-- Choose the longest complete phrase in the input language. -/
def phrases : List (String × String) := [
  ("Roles","תפקידים"), ("Findings","ממצאים"),
  ("import","ייבוא"), ("providing","עם הגדרה מקומית של"), ("fixed","ממצא קבוע"), ("varying","ממצא משתנה"),
  ("with one","עם ערך יחיד עבור"),
  ("In each reading","בכל גרסה בנפרד"), ("Across readings","הכרעה על סמך הגרסאות"),
  ("After the register","לאחר בדיקת המרשם"), ("Register","מרשם"),
  ("for some","עבור ערך כלשהו של"), ("for that same record","באותה רשומה"),
  ("for","לגבי"), ("under","לפי"), ("using","בהצבת"), ("as","בתפקיד"),
  ("not every reading supports","לא כל הגרסאות תומכות בקביעה"),
  ("every reading supports","כל הגרסאות תומכות בקביעה"),
  ("some reading supports","לפחות גרסה אחת תומכת בקביעה"),
  ("no reading supports","אף גרסה אינה תומכת בקביעה"),
  ("more than half of the listed readings support","רוב הגרסאות הרשומות תומכות בקביעה"),
  ("if absent at expiry","אם לא נמצא עד תום התקופה"),
  ("if absent so far","אם לא נמצא עד כה"),
  ("if","אם"), ("and","וגם"), ("not","לא מתקיים"),
  ("equals","זהה עם"), ("differs from","שונה מן"),
  ("has value","ערכו"), ("is less than","קטן מן"),
  ("is within","חל בתוך"), ("periods from","יחידות זמן החל מן"),
  ("is no later than","אינו מאוחר מן"), ("precedes","קודם למועד"),
  ("In","ביחס לממצא"), ("keep earliest","נבחר המועד המוקדם ביותר של"),
  ("per","לכל צירוף של"), ("from","מתוך"),
  ("Keep each trigger separate","יש לבדוק כל רשומה בנפרד"),
  ("Derive for the group if any trigger qualifies","די ברשומה אחת בקבוצה שמקיימת את התנאי"),
  ("For each","לכל רשומה של"), ("through","ועד בכלל"),
  ("look for","יש לחפש"), ("dated by","לפי המועד של"), ("derive","יש להסיק"),
  ("Under","תקציב לפי"), ("deduct","יש לנכות"),
  ("once if","פעם אחת אם"), ("return the balance","יש להחזיר את היתרה"),
  ("Evidence","נתונים"), ("Reading","גרסה"), ("Domain","תחום"),
  ("contains","כולל"), ("At","בזמן"), ("in","בתחום"), ("place","מציבים את"),
  ("Complete","רשימה מלאה עבור"), ("Yes","מתקיים"), ("No","אינו מתקיים"),
  ("Field","שדה"), ("fills","קובע את"), ("fixing","כאשר שאר הערכים הם"),
  ("choose","יש לבחור"), ("at most one","לכל היותר אחד"),
  ("one","אחד"), ("exactly","בדיוק"), ("any subset","כל תת־קבוצה"),
  ("of","מבין")]

private def lexicon (toHebrew : Bool) :=
  let dict := phrases.map fun (en,he) =>
    if toHebrew then (en.splitOn " ",he) else (he.splitOn " ",en)
  dict.mergeSort fun x y => x.1.length >= y.1.length

/-- Scan only the gaps between names, retaining indentation and canonical
    spacing. The only unquoted data are counts, dates and separators. -/
private def gap (dict : List (List String × String)) (s : String) : Except String String := do
  let mut rest := s.splitOn " "
  let mut out := #[]
  for _ in [:rest.length] do
    let x :: tail := rest | break
    if x.isEmpty || x == "," || x.toNat?.isSome then
      out := out.push x
      rest := tail
    else
      let some (key,value) := dict.find? (fun p => p.1.isPrefixOf rest)
        | throw ("מילת מבנה לא מוכרת — " ++ x)
      out := out.push value
      rest := rest.drop key.length
  return String.intercalate " " out.toList

def convert (toHebrew : Bool) (text : String) : Except String String := do
  let dict := lexicon toHebrew
  let lines ← (text.splitOn "\n").zipIdx.mapM fun (line,n) => do
    let parts := line.splitOn "\""
    unless parts.length % 2 == 1 do throw s!"מרכאות לא סגורות בשורה {n+1}"
    let mapped ← parts.zipIdx.mapM fun (part,i) => do
      if i%2 == 1 then return part
      match gap dict part with
      | .ok x => return x
      | .error e => throw s!"שורה {n+1} — {e}"
    return String.intercalate "\"" mapped
  return String.intercalate "\n" lines

def words : ReportWords := {
  reading := "גרסה", across := "הכרעה על סמך הגרסאות", under := "לפי",
  regarding := "לגבי", withWitness := "כאשר", empty := "אין מסקנות",
  waiting := "ממתינים להשלמת הבדיקה במרשם", pending := "אין הכרעה",
  status := fun
    | .beforeStart => "התקופה טרם החלה"
    | .waiting => "התקופה טרם הסתיימה"
    | .observed => "נרשם אירוע מתאים"
    | .gap => "הכיסוי אינו מספיק"
    | .applies => "היעדר האירוע הוכח",
  fund := "תקציב לפי", fromAmount := "מתוך", refund := "יתרה להחזרה", noSelection := "ללא בחירה"
}

end Hebrew

namespace Surface

inductive Language where | en | he
  deriving DecidableEq

def detect (s : String) := if s.startsWith "תפקידים\n" then Language.he else .en

/-- There is one decoder and one checker. The Hebrew front end does not
    have its own accounts, scope policy or interpreter. -/
def decode (src : String) : Except String Source := do
  match detect src with
  | .en => decodePage src
  | .he =>
    let en ← Hebrew.convert false src
    unless (← Hebrew.convert true en) == src do throw "נדרש ניסוח עברי אחיד"
    decodePage en

def read (src : String) : Except String Checked := do (← decode src).check

structure Printed where
  doc : Checked
  text : String
  recovery : decode text = .ok doc.source

def print (d : Checked) (lang : Language) (verbose := false) : Except String Printed := do
  let en := (← page d verbose).text
  let text ← match lang with
    | .en => pure en
    | .he => Hebrew.convert true en
  match h : decode text with
  | .error e => throw e
  | .ok s =>
    if eq : s = d.source then return ⟨d,text,by rw [eq] at h; exact h⟩
    else throw "הטקסט המודפס שינה את הכללים"

theorem injective {a b : Printed} (same : a.text = b.text) : a.doc.source = b.doc.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

def explain (lang : Language) (t : Trace) (d : Checked) :=
  t.render d (match lang with | .en => {} | .he => Hebrew.words)

end Surface
end Law.Book
