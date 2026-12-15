import Law.Projection

/-! A second surface for the existing book language. A quoted identifier
    is data in either surface, even if it contains a keyword. -/
namespace Law.Book
namespace Hebrew

/-- Choose the longest complete phrase in the input language. -/
def phrases : List (String × String) := [
  ("fulfilled as","קיום החובה"),
  ("only when","רק כאשר"), ("distinct","ערכים שונים של"),
  ("intends to","מתכוון"), ("may","רשאי"), ("must","חייב"), ("must not","אסור לו"),
  ("did","ביצע"), ("towards","כלפי"), ("concerning","בעניין"),
  ("at","במועד"), ("had already performed","כבר ביצע"), ("before","לפני"),
  ("Roles","תפקידים"), ("Findings","ממצאים"),
  ("import","ייבוא"), ("providing","עם הגדרה של"), ("fixed","ממצא קבוע"), ("varying","ממצא משתנה"),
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
  action := fun a => (convert true a.text).toOption.getD a.text,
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

namespace Articles
open Law.Draft Law.Rel

/- A line carries exactly one condition. Remove quotation marks only where
   the inverse can reconstruct the very same argument boundaries. -/
private def word (he : Bool) (en : String) :=
  if he then ((Hebrew.phrases.find? (·.1 == en)).map Prod.snd).getD en else en

private structure Context where
  roles : Names
  topic : Option String := none
  phrases : List (String × String) := []

private def Context.make (roles : Names) (topic : Option String) (he : Bool)
    (deps : List Dependency) : Except String Context := do
  let some matter := topic | return {roles}
  let forms := (deps.flatMap Dependency.forms).filter (·.language == (if he then "he" else "en"))
  let phrases ← forms.mapM fun f => do
    let full := (f.action matter).text
    return (f.sentence,← if he then Hebrew.convert true full else pure full)
  return {roles,topic,phrases}

private def delimit (ctx : Context) (he : Bool) (s : String) : String := Id.run do
  if s.contains '"' then return s
  let sep := fun op => " " ++ word he op ++ " "
  let neg := word he "not" ++ " "
  let pre := if s.startsWith neg then neg else ""
  let body := (s.dropPrefix pre).toString
  if let some full := ctx.phrases.lookup body then return pre ++ full
  if let [label,args] := body.splitOn "  [" then
    if args.endsWith "]" then
      let mut out := pre ++ quote label
      for arg in (args.dropEnd 1).toString.splitOn ", " do
        let [formal,actual] := arg.splitOn " := " | return s
        out := out ++ sep "using" ++ quote actual ++ sep "as" ++ quote formal
      return out
  for op in ["had already performed","intends to","must not","must","may","did"] do
    if let [actor,tail] := body.splitOn (sep op) then
      unless ctx.roles.contains actor do continue
      let tail := if tail.contains (sep "concerning") then tail else
        let pieces := tail.splitOn (sep "at")
        let act := pieces.headD "" ++ (ctx.topic.map (sep "concerning" ++ ·)).getD ""
        String.intercalate (sep "at") (act :: pieces.drop 1)
      if let [act,rest] := tail.splitOn (sep "concerning") then
        let mut result := pre ++ quote actor ++ sep op
        result := result ++ String.intercalate (sep "towards") ((act.splitOn (sep "towards")).map quote)
        result := result ++ sep "concerning"
        let parts := (rest.splitOn (sep "before")).map fun x =>
          String.intercalate (sep "at") ((x.splitOn (sep "at")).map quote)
        return result ++ String.intercalate (sep "before") parts
  if let [x,rest] := body.splitOn (sep "is within") then
    if let [n,y] := rest.splitOn (sep "periods from") then
      if ctx.roles.contains x && n.toNat?.isSome then
        return pre ++ quote x ++ sep "is within" ++ n ++ sep "periods from" ++ quote y
  for op in ["differs from","equals","precedes","is no later than","is less than","has value"] do
    if let [x,y] := body.splitOn (sep op) then
      if ctx.roles.contains x then return pre ++ quote x ++ sep op ++ quote y
  return pre ++ quote body

private def compact (ctx : Context) (he : Bool) (s : String) : String := Id.run do
  let bare := s.replace "\"" ""
  let sep := fun op => " " ++ word he op ++ " "
  for (sentence,full) in ctx.phrases do
    if full == s && delimit ctx he sentence == s then return sentence
  let mut short := bare
  if let some topic := ctx.topic then
    short := short.replace (sep "concerning" ++ topic) ""
  let label :: args := split s (sep "using") | return s
  if !args.isEmpty then
    let mut pairs := #[]
    for arg in args do
      let [actual,formal] := split arg (sep "as") | return s
      pairs := pairs.push (formal ++ " := " ++ actual)
    short := (label ++ "  [" ++ String.intercalate ", " pairs.toList ++ "]").replace "\"" ""
  if delimit ctx he short == s then return short
  return if delimit ctx he bare == s then bare else s

/-- The square brackets keep the result arguments or local witnesses
    visible without putting role declarations into the sentence. -/
private def heading (ctx : Context) (he clause : Bool) (text : String) : String := Id.run do
  if text.contains '"' then return text
  let pre := if clause then word he "under" ++ " " else ""
  let bare := (text.dropPrefix pre).toString
  if let [label,slots] := bare.splitOn "  [" then
    if slots.endsWith "]" then
      let op := word he (if clause then "for some" else "for")
      return pre ++ quote label ++ " " ++ op ++ " " ++
        namesText ((slots.dropEnd 1).toString.splitOn ", ")
  return if clause then pre ++ quote bare else delimit ctx he text

private def shortHeading (ctx : Context) (he clause : Bool) (label : String) (args : Names) (original : String) :=
  let pre := if clause then word he "under" ++ " " else ""
  let trial := pre ++ label ++ (if args.isEmpty then "" else "  [" ++ String.intercalate ", " args ++ "]")
  if heading ctx he clause trial == original then trial else original

def title (he : Bool) := if he then "סעיפים" else "Articles"

private def join (he : Bool) (first neg : Bool) :=
  if first then word he "if" else if neg then (if he then "אלא אם" else "unless") else word he "and"

def render (he : Bool) (s : Source) : Except String String := do
  let convert := fun x => if he then Hebrew.convert true x else .ok x
  let sections ← (s.text.splitOn "\n\n").mapM fun part => do
    unless part.startsWith "In each reading\n" do return ← convert part
    let mut lines := #[title he]
    let topics := (s.per.filterMap fun d => (Action.ofAtom? d.head).map (·.matter)).eraseDups
    let topic := if topics.length == 1 then topics.head? else none
    let ctx ← Context.make (s.roles.map Prod.fst) topic he s.dependencies
    if let some x := topic then lines := lines.push ("  " ++ word he "concerning" ++ " " ++ quote x)
    for d in s.per do
      let original ← convert (signatureText d.head)
      let title := if (Action.ofAtom? d.head).isSome then
        let t := compact ctx he original
        if heading ctx he false t == original then t else original
      else
        shortHeading ctx he false d.head.name d.head.args original
      lines := lines.push ("  " ++ title)
      if let some gate := d.gate then
        lines := lines.push ("    " ++ (← convert ("only when " ++ gate.text)))
      for (marker,clauses) in [(none,d.clauses)] ++ d.performance.toList.map (fun p => (some p.result,p.routes)) do
        if let some x := marker then lines := lines.push ("    " ++ word he "fulfilled as" ++ " " ++ quote x)
        for c in clauses do
          let heading := "under " ++ quote c.label ++
            (if c.witnesses.isEmpty then "" else " for some " ++ namesText c.witnesses)
          lines := lines.push ("    " ++ shortHeading ctx he true c.label c.witnesses (← convert heading))
          for (test,i) in c.tests.zipIdx do
            let neg := i != 0 && test.text.startsWith "not "
            let text := if neg then (test.text.dropPrefix "not ").toString else test.text
            let body ← convert text
            lines := lines.push ("      " ++ join he (i == 0) neg ++ " " ++ compact ctx he body)
    return String.intercalate "\n" lines.toList
  return String.intercalate "\n\n" sections

def restore (he : Bool) (src : String) : Except String String := do
  let sections ← (src.splitOn "\n\n").mapM fun part => do
    unless part.startsWith (title he ++ "\n") do return part
    let mut out := #[word he "In each reading"]
    let r :: f :: _ := src.splitOn "\n\n" | throw "missing article declarations"
    let en := fun x => if he then Hebrew.convert false x else .ok x
    let (env,deps,_) ← declarations (← en r) (← en f)
    let roles := env.map Prod.fst
    let mut ctx : Context := {roles}
    let topic := "  " ++ word he "concerning" ++ " "
    for line in (part.splitOn "\n").drop 1 do
      if line.startsWith topic then
        let x ← name (line.dropPrefix topic).toString
        unless out.size == 1 && ctx.topic.isNone && roles.contains x do throw "expected one declared article topic"
        ctx ← Context.make roles (some x) he deps
        continue
      if ["fulfilled as","only when"].any (fun marker => line.startsWith ("    " ++ word he marker ++ " ")) then
        out := out.push line
        continue
      if line.startsWith "      " then
        let rest := (line.drop 6).toString
        let unlessWord := join he false true ++ " "
        let neg := rest.startsWith unlessWord
        let intro := if neg then unlessWord else if rest.startsWith (word he "if" ++ " ") then
          word he "if" ++ " " else word he "and" ++ " "
        unless rest.startsWith intro do throw ("expected a connective in " ++ line)
        let prefixWord := if neg then word he "and" ++ " " ++ word he "not" ++ " " else intro
        out := out.push ("      " ++ prefixWord ++ delimit ctx he (rest.dropPrefix intro).toString)
      else if line.startsWith "    " then out := out.push ("    " ++ heading ctx he true (line.drop 4).toString)
      else if line.startsWith "  " then out := out.push ("  " ++ heading ctx he false (line.drop 2).toString)
      else throw ("expected an indented article in " ++ line)
    return String.intercalate "\n" out.toList
  return String.intercalate "\n\n" sections

end Articles

namespace Surface

inductive Language where | en | he
  deriving DecidableEq

def detect (s : String) := if s.startsWith "תפקידים\n" then Language.he else .en

/-- There is one decoder and one checker. The Hebrew front end does not
    have its own accounts, scope policy or interpreter. -/
def decode (src : String) : Except String Source := do
  let he := detect src == .he
  let src ← if src.contains ("\n\n" ++ Articles.title he ++ "\n") then Articles.restore he src else pure src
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

def articles (d : Checked) (lang : Language) : Except String Printed := do
  let text ← Articles.render (lang == .he) d.source
  match h : decode text with
  | .error e => throw e
  | .ok s =>
    if eq : s = d.source then return ⟨d,text,by rw [eq] at h; exact h⟩
    else throw "article rendering changed the source"

theorem injective {a b : Printed} (same : a.text = b.text) : a.doc.source = b.doc.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

def explain (lang : Language) (t : Trace) (d : Checked) :=
  t.render d (match lang with | .en => {} | .he => Hebrew.words)

end Surface
end Law.Book
