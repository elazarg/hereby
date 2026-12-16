import Law.Audit
import Law.Hebrew
import Law.Evidence
import Law.Impact

namespace Law.Book
open Law.Rel Law.Draft

private def choicesText (w : ReportWords) (choices : List (String × Names)) :=
  String.intercalate " / " (choices.map fun (k,vs) =>
    quote k ++ " = " ++ if vs.isEmpty then w.noSelection else namesText vs)

private def labels (hs : List Hit) := namesText (hs.map Hit.label).eraseDups

private def readingTitle (w : ReportWords) (d : Checked) (n : Nat) : String :=
  let xs := (d.plan.rows[n-1]?.map Fields.Reading.selected).getD []
  let which := match d.source.readings[n-1]? with
    | some r => quote r.name
    | none => if xs.isEmpty then toString n else choicesText w xs
  w.reading ++ " " ++ which

private def describeKey (he : Bool) (links : List Law.Across.Link) : Option Atom → String
  | none => if he then "חסר מפתח כיסוי" else "missing coverage key"
  | some a =>
    let s := Coverage.describe links a
    if he then (Hebrew.convert true s).toOption.getD s else s

private def answerText (he : Bool) (w : ReportWords) (links : List Law.Across.Link) : Answer → String
  | .supported grounds => (if he then "נתמך לפי " else "Supported under ") ++ labels grounds
  | .absent => if he then "לא נגזר בתחום התחולה" else "Absent within scope"
  | .pending => w.waiting
  | .uncovered missing =>
    (if he then "מחוץ לתחום התחולה — נדרש " else "Outside scope — needs ") ++
      String.intercalate ", " (missing.map (describeKey he links))

def Location.describe (he : Bool) : Location → String
  | .shared => if he then "נתונים משותפים" else "Shared record"
  | .reading => if he then "בגרסה זו" else "Listed reading"
  | .field name => (if he then "חלופה שנוצרה משדה " else "Generated choice in ") ++ quote name

def Entry.describe (he : Bool) : Entry → String
  | .recorded loc b => loc.describe he ++ " · " ++
    (if he then (if b then "כן" else "לא") else (if b then "Yes" else "No"))
  | .omitted => if he then "אין רשומה ברשימה מלאה" else "Omitted from a complete table"
  | .missing => if he then "אין רשומה והרשימה פתוחה" else "Unknown in an open table"
  | .filtered loc => loc.describe he ++ (if he then " · כן, סונן בבחירת המועד המוקדם" else
      " · Yes, excluded by earliest selection")
  | .unresolved loc reason => loc.describe he ++
    (if he then " · כן, הבחירה לא הוכרעה — " else " · Yes, selection unresolved — ") ++ reason

def Surface.inspectionReport (lang : Language) (d : Checked)
    (rows : List (Option Nat × Origin)) : String × UInt32 := Id.run do
  let he := lang == .he
  let w := if he then Hebrew.words else ({} : ReportWords)
  let mut lines := #[]
  let mut incomplete := false
  for (index,origin) in rows do
    let title := (index.map (readingTitle w d)).getD w.across
    let links := if index.isNone then d.plan.last.toList.flatMap Final.links else []
    let describe := answerText he w links
    let (text,openQuestion) := match origin with
      | .input e => (e.describe he,e.value?.isNone)
      | .derived a => ((if he then "כלל" else "Rule") ++ " · " ++ describe a,
                        a matches .pending | .uncovered _)
      | .calculated key a => ((if he then "חישוב " else "Calculation ") ++ quote key ++
          " · " ++ describe a,a matches .pending | .uncovered _)
    if openQuestion then incomplete := true
    lines := lines.push (title ++ " — " ++ text)
  return (String.intercalate "\n" lines.toList, if incomplete then 2 else 0)

def Verdict.text (he : Bool) : Verdict → String
  | .yes => if he then "כן" else "Yes"
  | .no => if he then "לא" else "No"
  | .unresolved => if he then "אין די כיסוי" else "Unresolved"
  | .pending => if he then "ממתינים להשלמת הבדיקה במרשם" else "Pending"

def Verdict.incomplete (v : Verdict) := v == .pending || v == .unresolved

def Quantifier.report (he : Bool) (q : Quantifier) (t : Option Tally) : String := Id.run do
  let status := (q.evaluate t).text he
  let some counts := t | return status
  let bounds := if counts.lower == counts.upper then toString counts.lower
    else s!"{counts.lower}–{counts.upper}"
  return status ++ (if he then " · מספר התומכים " else " · Support count ") ++ bounds ++
    (if he then " מתוך " else " of ") ++ toString counts.total

def Surface.responseReport (lang : Language) (d : Checked) (r : Response) : String × UInt32 := Id.run do
  let he := lang == .he
  let w := if he then Hebrew.words else ({} : ReportWords)
  let mut lines := #[]
  let mut incomplete := false
  let title := fun (index : Option Nat) => (index.map (readingTitle w d)).getD w.across
  let links := fun (index : Option Nat) => if index.isNone then d.plan.last.toList.flatMap Final.links else []
  match r.answers with
  | .ground rows =>
    for (index,answer) in rows do
      if answer.verdict.incomplete then incomplete := true
      lines := lines.push (title index ++ " — " ++ answerText he w (links index) answer)
  | .roster q rows =>
    for result in rows do
      let index := result.index
      let links := links index
      let t := result.tally
      if (q.evaluate t).incomplete then incomplete := true
      let detail := if q == .any then answerText he w links result.answer else q.report he t
      lines := lines.push (title index ++ " — " ++ detail)
      let some members := result.members | continue
      let fixed := result.question.fixed.map fun (k,x) => quote k ++ " = " ++ quote x
      lines := lines.push ("  " ++ (if he then "רשימה מלאה " else "Complete roster ") ++
        quote result.question.roster ++ " · " ++ String.intercalate " · " (fixed ++ [toString members.length]))
      for m in members do
        lines := lines.push ("    " ++ describeKey he [] (some m.target) ++ " — " ++ answerText he w links m.answer)
        lines := lines.push ("      " ++ (if he then "ברשימה לפי " else "Listed under ") ++ labels m.membership)
        if m.answer == .absent && !m.required.isEmpty then
          lines := lines.push ("      " ++ (if he then "כיסוי לפי " else "Covered by ") ++
            String.intercalate ", " (m.required.map (describeKey he links)))
  if let some (scope,t) := r.across then
    let q := Quantifier.ofScope scope
    lines := lines.push (w.across ++ " — " ++ q.report he t)
    incomplete := (q.evaluate t).incomplete
  return (String.intercalate "\n" lines.toList, if incomplete then 2 else 0)

def Surface.queryReport (lang : Language) (d : Checked) (rows : List (Option Nat × Answer)) :=
  responseReport lang d ⟨.ground rows,none⟩

def Surface.searchReport (lang : Language) (d : Checked) (rows : List SearchResult) :=
  responseReport lang d ⟨.roster .any rows,none⟩

def Surface.conflictReport (lang : Language) (d : Checked) (rows : List AuditRow) :
    String × UInt32 := Id.run do
  let he := lang == .he
  let w := if he then Hebrew.words else ({} : ReportWords)
  let mut out := #[]
  let mut count := 0
  let mut waiting := false
  for row in rows do
    let mut title := w.across
    if let some n := row.reading then
      title := readingTitle w d n
      if d.plan.middle.isSome then
        title := title ++ (if row.beforeRegister then (if he then " · לפני המרשם" else " · before register")
          else (if he then " · אחרי המרשם" else " · after register"))
    let some pairs := row.clashes | do
      waiting := true
      out := out.push (title ++ " — " ++ w.pending)
      continue
    for pair in pairs do
      let a := pair.positive
      let kind := if a.status == .must then (if he then "חובה ואיסור" else "duty vs prohibition")
        else (if he then "רשות ואיסור" else "permission vs prohibition")
      out := out.push (title ++ " — " ++ kind)
      for line in hitLines w (pair.grounds ++ pair.contrary) d.source.signatures do
        out := out.push line
      count := count + 1
  out := out.push ((if he then "סתירות ישירות בין מסקנות" else "Direct clashes among derived norms") ++
    s!" = {count}")
  return (String.intercalate "\n" out.toList, if waiting then 2 else if count > 0 then 1 else 0)

def Surface.planReport (lang : Language) (result : Planning.Search) : String × UInt32 := Id.run do
  let he := lang == .he
  let w := if he then Hebrew.words else ({} : ReportWords)
  let count := result.candidates.length
  let good := result.candidates.filter (·.failed.isEmpty)
  let mut out := #[(if he then "תכניות שמקיימות את הדרישות" else "Compliant plans") ++
    s!" = {good.length}/{count}"]
  match result.answer with
  | .witness _ =>
    for c in good.take 1 do
      out := out.push ((if he then "דוגמה" else "Witness") ++ " — " ++ choicesText w c.choices)
    return (String.intercalate "\n" out.toList,0)
  | .blocked core _ =>
    out := out.push (if he then "קבוצה מינימלית של דרישות סותרות בתחום שנבדק"
      else "Inclusion-minimal conflict within the declared choices")
    -- A core witness may fail unrelated requirements. Prefer one that
    -- preserves as much of the surrounding framework as possible.
    let ranked := result.candidates.mergeSort (fun x y => x.failed.length <= y.failed.length)
    for n in core do
      let hs := result.candidates.flatMap fun c => c.grounds.filter (·.conclusion == n.atom)
      out := out.push ("  " ++ w.action n ++ " " ++ w.under ++ " " ++ labels hs)
      let others := core.erase n
      if let some c := ranked.find? (fun c => Compatibility.meets others c.failed) then
        out := out.push ("    " ++ (if he then "לשאר הדרישות בקבוצה" else "Meets the rest of this group") ++
          " — " ++ choicesText w c.choices)
        for extra in c.failed.filter (· != n) do
          out := out.push ("      " ++ (if he then "דרישה נוספת שלא קוימה" else "Also fails") ++
            " — " ++ w.action extra)
    return (String.intercalate "\n" out.toList,1)

namespace Surface
open Impact

def premiseText (he : Bool) (x : Premise) : String :=
  let whereFrom := match x.reading with
    | none => if he then "משותף" else "Shared"
    | some i => (if he then "גרסה " else "Reading ") ++ toString i
  let raw := (if x.positive then "Yes " else "No ") ++ signatureText x.atom
  whereFrom ++ " · " ++ (if he then (Hebrew.convert true raw).toOption.getD raw else raw)

private def transitions (he : Bool) (before after : Response) : String := Id.run do
  let votes := fun (r : Response) => r.answers.votes
  let change := fun (a b : Verdict) => a.text he ++ " → " ++ b.text he
  let mut parts := #[]
  if before.across.isSome then
    for (a,b) in (decision before).zip (decision after) do
      parts := parts.push ((if he then "בכלל הגרסאות " else "Across readings ") ++ change a b)
  for ((i,a),(_,b)) in (votes before).zip (votes after) do
    if a != b then
      let row := i.map (fun n => "#" ++ toString n ++ " ") |>.getD ""
      parts := parts.push (row ++ change a b)
  if (votes before) == (votes after) && !sameEvidence before after then
    parts := parts.push (if he then "אותה תשובה, בסיס ישיר שונה" else "Same verdict, direct evidence changed")
  if parts.isEmpty then return (if he then "ללא שינוי בתשובה" else "Same answer")
  return String.intercalate " · " parts.toList

def impactReport (lang : Language) (d : Checked) (s : Study Response) : String × UInt32 := Id.run do
  let he := lang == .he
  let (base,status) := responseReport lang d s.before
  let mut lines := #[base,if he then "לאחר הסרת ממצאים" else "After withdrawing findings"]
  let mut skipped := 0
  for t in s.trials do
    let note ← match t.after with
      | .rejected msg => pure ((if he then "המקור נדחה" else "Source rejected") ++ " — " ++ msg)
      | .failed msg => pure ((if he then "שגיאה בבדיקה" else "Evaluation failed") ++ " — " ++ msg)
      | .evaluated result => do
        if t.removed.length > 1 then
          unless s.joint decision t do
            skipped := skipped + 1
            continue
          pure ((if he then "שינוי משותף · " else "Joint change · ") ++ transitions he s.before result)
        else pure (transitions he s.before result)
    let label := String.intercalate " + " (t.removed.map (premiseText he))
    lines := lines.push ("  " ++ label ++ " — " ++ note)
  if skipped > 0 then lines := lines.push (toString skipped ++
    (if he then " צירופים נוספים ללא שינוי משותף" else " other combinations without a verified joint change"))
  if s.trials.isEmpty then lines := lines.push (if he then "אין ממצאים מפורשים" else "No explicit findings")
  return (String.intercalate "\n" lines.toList,status)

end Surface
end Law.Book
