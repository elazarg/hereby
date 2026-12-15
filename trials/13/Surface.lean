import Law.Hebrew
open Law.Book

private def get (x : Except String α) : IO α := match x with
  | .ok a => pure a
  | .error e => throw (IO.userError e)

private def expect (b : Bool) (message : String) : IO Unit :=
  unless b do throw (IO.userError message)

private def both (src : String) (cut : Option Cutoff := none) : IO Unit := do
  let d ← get (Surface.read src)
  let expected ← get (d.run cut)
  for lang in [Surface.Language.en,.he] do
    for verbose in [false,true] do
      let p ← get (Surface.print d lang verbose)
      let back ← get (Surface.read (p.text ++ "\n"))
      expect (back.source == d.source) "source changed"
      expect ((← get (back.run cut)) == expected) "calculation changed"
      if lang == .en then expect (p.text == (← get (page d verbose)).text) "English text changed"

private def combine (a b : String) : IO String := do
  return (← IO.FS.readFile a) ++ "\n" ++ (← IO.FS.readFile b)

private def reject (x : Except String α) (msg : String) : IO Unit := do
  if let .ok _ := x then throw (IO.userError msg)

#print axioms Law.Book.Surface.injective

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "supply control directory")
  for (en,he) in Hebrew.phrases do
    expect ((← get (Hebrew.convert true en)) == he && (← get (Hebrew.convert false he)) == en) en
  let transfer ← IO.FS.readFile "examples/transfer.book"
  both transfer
  let sales ← get (Surface.read transfer)
  let acquired := (← get sales.run).reports.map fun r =>
    (r.results.getD []).map (·.conclusion.args)
  expect (acquired == [[],[["sale","B","violin","start"]],[["sale","B","violin","end"]],[],[],[]])
    "wrong party, asset or time window"
  let zero ← get (Surface.read (transfer.replace "within 2" "within 0"))
  expect ((← get zero.run).reports.map (fun r => (r.results.getD []).length) == [0,1,0,0,0,0])
    "zero-length interval"
  let untimed ← get (Surface.read (transfer.replace "At 9 in \"times\" place \"before\"\n" ""))
  reject untimed.run "missing time treated as outside the interval"
  let acct ← IO.FS.readFile "trials/12/accounts.book"
  let withKeywords := acct.replace "Desk 1" "if and using for אם לגבי בכל גרסה בנפרד" |>.replace
    "has an account" "תפקידים אם וגם not under for"
  both withKeywords
  let market ← combine "trials/12/market.ruleset" "trials/12/market.evidence"
  both market
  both (market.replace "every reading supports \"named and incurred\"" "more than half of the listed readings support \"named and incurred\"")
  both (← combine "trials/12/desk.ruleset" (dir ++ "/desk.evidence")) (some ⟨2,2⟩)
  let quay ← combine "trials/12/quay.ruleset" (dir ++ "/extra.evidence")
  both quay (some ⟨9,9⟩)
  let q ← get (Surface.read quay)
  let pending ← get (q.run (some ⟨8,8⟩))
  let note := Surface.explain .he pending q
  expect (note.contains "התקופה טרם הסתיימה" && note.endsWith "אין הכרעה") "pending status"
  let path := "examples/il/gift/"
  let promise ← combine (path ++ "gift.ruleset") (path ++ "promise.evidence")
  both promise
  let imp := "  ייבוא \"ישראל — היועץ המשפטי לממשלה\" בהצבת \"דורש\" בתפקיד \"אדם\""
  reject (Surface.read (promise.replace (imp ++ "\n") "")) "unimported office"
  reject (Surface.read (promise.replace imp (imp ++ "\n" ++ imp))) "duplicate import"
  reject (Surface.read (promise.replace imp (imp.replace "ישראל" "missing"))) "unknown interface"
  reject (Surface.read (promise.replace imp (imp.replace "דורש" "פעולה"))) "non-person import"
  reject (Surface.read (promise.replace imp (imp.replace "אדם" "איש"))) "unknown formal role"
  reject (Surface.read (promise.replace imp (imp ++ "\n  ממצא קבוע \"היועץ המשפטי לממשלה\" לגבי \"דורש\"")))
    "shadowed import"
  -- Independent client with a different local role and no Gift Law definitions.
  let standalone := "Roles
  \"reviewer\" from \"אנשים\"

Findings
  import \"ישראל — היועץ המשפטי לממשלה\" using \"reviewer\" as \"אדם\"

In each reading
  \"matched\" for \"reviewer\"
    under \"test\" if \"היועץ המשפטי לממשלה\"

Evidence
Domain \"אנשים\" contains \"A\"
Yes \"היועץ המשפטי לממשלה\" for \"A\"
No \"בא כוח היועץ המשפטי לממשלה\" for \"A\""
  both standalone
  let client ← get (Surface.read standalone)
  expect (client.source.inputs.head?.map (·.args) == some ["reviewer"]) "import substitution"
  let missing ← get (Surface.read (standalone.replace "Yes \"היועץ המשפטי לממשלה\" for \"A\"\n" ""))
  reject missing.run "import supplied missing evidence"
  both (← combine (path ++ "gift.ruleset") (path ++ "violin.evidence"))
  let d ← get (Surface.read promise)
  let t ← get d.run
  let s := Surface.explain .he t d
  expect (s.contains "רשות החזרה תלויה בגרסה" && !s.toList.any (·.isAlpha)) "unexpected report"
  let reviewed := (← get (Surface.print d .he true)).text
  let altered := reviewed.replace "\"זהות הנותן\" בהצבת \"דורש\" בתפקיד \"נותן\" לגבי \"פעולה\", \"דורש\""
    "\"זהות הנותן\" בהצבת \"דורש\" בתפקיד \"נותן\" לגבי \"פעולה\", \"מקבל\""
  expect (reviewed != altered) "missing edit"
  reject (Surface.read altered) "stale annotation accepted"
  reject (Surface.read (promise.replace "תפקידים" "Roles")) "mixed keywords"
  reject (Surface.read (promise.replace "הפסנתר" ("הפס" ++ String.singleton (Char.ofNat 0x202e) ++ "נתר"))) "direction override"
  let miss := promise.replace "אינו מתקיים \"ההרעה מצדיקה את החזרה\" לגבי \"הפסנתר\"\n" ""
  let partialDoc ← get (Surface.read miss)
  reject partialDoc.run "missing finding counted as false"
  IO.println "תשעה מסמכים בשתי שפות ובשתי צורות דפוס שוחזרו במדויק. התוצאות זהות."
