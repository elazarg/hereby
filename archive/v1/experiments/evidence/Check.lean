import Law.AuditReport

open Law.Book Law.Rel

private def get (x : Except String α) : IO α := do
  match x with
  | .ok a => return a
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (why : String) : IO Unit :=
  unless b do throw (IO.userError why)

private def rejects (x : Except String α) (why : String) : IO Unit := do
  let .error msg := x | throw (IO.userError ("accepted " ++ why))
  expect (msg.contains why) msg

private def checkBook (file : String) : IO Checked := do
  let d ← get (Surface.read (← IO.FS.readFile s!"experiments/evidence/{file}.book"))
  let trace ← get d.run
  for lang in [Surface.Language.en, .he] do
    for page in [← get (Surface.print d lang), ← get (Surface.print d lang true),
                 ← get (Surface.articles d lang)] do
      let copy ← get (Surface.read page.text)
      expect (d.source == copy.source && (← get copy.run) == trace) ("round trip " ++ file)
  return d

private def outcomes (d : Checked) (a : Atom) (expected : String) : IO Unit := do
  let answers ← get (d.query a)
  let actual := String.join (answers.map fun (_,answer) => match answer with
    | .supported _ => "+"
    | .absent => "-"
    | .uncovered [some _] => "?"
    | _ => "!")
  expect (actual == expected) s!"{a.text} got {actual}, expected {expected}"

private def gift : IO Unit := do
  let promise ← checkBook "undertaking"
  let withdrawal := Action.mk .may "דן" "לחזור בו" none "פסנתר" (some "שני")
  outcomes promise withdrawal.atom "+-?-++-++-"
  outcomes promise ⟨"חזרה שנעשתה ברשות",["דן","פסנתר","שני"]⟩ "--?-----+-"
  outcomes promise ⟨"התחייבות בכתב",["פסנתר","דן","עידו","שני"]⟩ "+-++++++++"
  let notice ← checkBook "notice"
  outcomes notice ⟨"הודעה ללא עיכוב מחמת תנאי",["שעון","דן","רון","שני"]⟩ "+-----+?"
  outcomes notice ⟨"מתנה על תנאי",["שעון","שני"]⟩ "++++++-?"
  outcomes notice ⟨"מסלול ההודעה",["שעון","דן","רון","שני"]⟩ "+--+++++"
  let authority ← checkBook "authority"
  let demand := Action.mk .may "דן" "לדרוש קיום" (some "רון") "הופעה" (some "שני")
  outcomes authority demand.atom "+---+-?+-"
  outcomes authority ⟨"בא כוח לעניין החיוב",["דן","הופעה","שני"]⟩ "+---++?+-"
  IO.println "Gift · 27 readings, 8 questions, six projections per book"

private def clock := r#"Roles
  "subject" from "claims"
  "event time" from "days"
  "review" from "days"
  "limit" from "days"

Findings
  import "Events — by review"

In each reading
  "open" for "subject", "review"
    under "Not discharged" if "not yet"

Evidence
Domain "claims" contains "A", "B"
Domain "days" contains "past", "now", "tie", "later"
At 1 in "days" place "past"
At 2 in "days" place "now"
At 2 in "days" place "tie"
At 3 in "days" place "later"
Complete "inspect"
Complete "occurs"
Complete "certified through""#

private def dates : IO Unit := do
  let mut rows := #[]
  let mut pending := ""
  let mut occurred := ""
  for subject in ["A","B"] do
    for time in ["past","now","tie","later"] do
      for limit in ["past","now","tie","later"] do
        let known := subject == "A" && time != "later"
        let covered := limit != "past"
        pending := pending ++ (if known then "-" else if covered then "+" else "?")
        occurred := occurred ++ (if known then "+" else if covered then "-" else "?")
        rows := rows.push <| String.intercalate "\n" [
          "Reading \"" ++ toString rows.size ++ "\"",
          "Yes \"inspect\" for \"A\", \"now\"",
          "Yes \"certified through\" for \"A\", \"" ++ limit ++ "\"",
          "Yes \"occurs\" for \"" ++ subject ++ "\", \"" ++ time ++ "\""]
  let src := String.intercalate "\n\n" (clock :: rows.toList)
  let d ← get (Surface.read src)
  outcomes d ⟨"open",["A","now"]⟩ pending
  outcomes d ⟨"occurred by review",["A","now"]⟩ occurred
  rejects (Surface.read (src.replace "if \"not yet\"" "if not \"occurred by review\"")) "requires positive coverage"
  rejects (Surface.read (src.replace "\"limit\" from \"days\"" "\"limit\" from \"weeks\"")) "requires limit from days"
  rejects (Surface.read (src.replace "from \"claims\"" "from \"days\"")) "aliases distinct domains"
  IO.println "Observation · 32 subject, event and certificate combinations including simultaneous instants"

private def parameters : IO Unit := do
  let provider : Interface := {
    key := "Cutoff"
    roles := [("value","units")]
    parameters := ["units"]
    exports := [⟨⟨"submitted",["value"]⟩,false,none⟩]
    rules := r#"  "within limit" for "value"
    under "Threshold" if "submitted" and "value" is at most 9 "units""# }
  let client := r#"Roles
  "duration" from "months"

Findings
  import "Cutoff" using "duration" as "value"

In each reading
  "eligible" for "duration"
    under "Check" if "within limit"

Evidence
Domain "months" contains "9", "10"
Complete "submitted"
Yes "submitted" for "9"
Yes "submitted" for "10""#
  let d ← get (loadWith [provider] client)
  let [(_, .supported _)] ← get (d.query ⟨"eligible",["9"]⟩) | throw (IO.userError "bound rejected")
  let [(_, .absent)] ← get (d.query ⟨"eligible",["10"]⟩) | throw (IO.userError "bound ignored")
  for params in [["units","units"],["unused"]] do
    rejects (loadWith [{provider with parameters := params}] client) "invalid domain parameters"
  rejects (loadWith [{provider with parameters := []}] client) "requires duration from units"

def main : IO Unit := do
  parameters
  dates
  gift
