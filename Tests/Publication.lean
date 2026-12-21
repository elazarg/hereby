import Tests.Support
import Law.LibraryProse
import Law.Prose
import Law.Examples.Quorum
import Law.Examples.Survivorship

/-! Bilingual wording, inspection, round trips and edits. -/
namespace Tests.Publication

open Law
open Tests.Support

private def languages (terms : String) : IO (Prose.Vocabulary × Prose.Vocabulary) := do
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let words ← IO.FS.readFile ("views/" ++ terms)
  return (← get (Prose.vocabulary "en" grammar words),← get (Prose.vocabulary "he" grammar words))

def agreement : IO Unit := do
  let b ← get (Text.read (← IO.FS.readFile "examples/typed/delivery.law"))
  let (en,he) ← languages "typed"
  for (v,correct,wrong,features) in [(en,"owes","owe","singular"),(he,"חייבת","חייב","feminine singular")] do
    let (page,blocks) ← get (v.inspect b)
    let pieces := blocks.flatMap (·.parts)
    expect (pieces.any fun p => p.text == correct && p.typing == "Obligation" &&
      p.grammar.contains "Verb owe" && p.grammar.contains features) "missing inflection"
    expect (pieces.any fun p => p.code == "s:Sender" && p.grammar.contains "Noun phrase" &&
      p.typing == "role Sender = Person") "missing role type"
    expect (pieces.any fun p => p.kind == "mul" && p.typing == "crown") "untyped multiplication"
    expect (pieces.any fun p => p.kind == "sub" && p.typing == "day") "untyped difference"
    expect (v.read (page.replace correct wrong)).toOption.isNone "accepted disagreement"
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let table ← IO.FS.readFile "views/typed"
  let parseTerms := fun s => Prose.vocabulary "en" grammar s
  for slot in ["$(other)", "1$(sender)", "$(sender)1", "$(sender)$(parcel)"] do
    bad (parseTerms (table.replace "deliver $(sender)]" ("deliver " ++ slot ++ "]"))) "unknown agreement slot"
  let delivered := "delivered(sender:Sender, recipient:Recipient, parcel:Parcel, on:Date)"
  let reordered := "delivered(recipient:Recipient, sender:Sender, parcel:Parcel, on:Date)"
  let moved ← get (parseTerms (table.replace delivered reordered))
  expect (moved.predicates.lookup "delivered" == some "$2 [verb deliver 2] $3 to $1 on $4")
    "the agreement controller must follow its field"
  for marker in ["[verb owe 0]","[verb owe 5]","[adjective owe 1]","[verb owe 1","[verb 1]"] do
    expect (parseTerms (table.replace "[verb owe 1]" marker)).toOption.isNone "bad agreement slot"
  let missing ← get (parseTerms (table.replace "singular=owes" "other=owes"))
  expect (missing.publish b).toOption.isNone "silently chose a default form"
  let unmarked ← get (parseTerms (table.replace "noun role s | singular | feminine singular" ""))
  expect (unmarked.publish b).toOption.isNone "accepted an unmarked subject"
  let plural ← get (parseTerms (table.replace "noun role s | singular" "noun role s | plural"
    |>.replace "the sender" "the senders"))
  expect ((← get (plural.publish b)).contains "‹the senders› owe ‹the recipient›") "plural agreement"
  let edited ← get (en.publish b)
  let swapped := edited.replace "‹the sender› delivered ‹the parcel› to ‹the recipient›"
    "‹the recipient› delivered ‹the parcel› to ‹the sender›"
  expect (en.read swapped).toOption.isNone "accepted reversed role types from prose"
  let (ledger,_) ← languages "ledger"
  let page ← get (ledger.publish (← get (Text.read (← IO.FS.readFile "books/ledger.law"))))
  expect ((ledger.read (page.replace "is payable" "are payable")).toOption.isNone) "accepted amount A are payable"
  IO.println "agreement · bilingual inflection, role order, missing forms and invalid edits"

-- Both editions answer the same questions. A positional dictionary and
-- its inverse can nevertheless agree on a reversed statement of kinship.
def fieldBindings : IO Unit := do
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let before := "parentOf(parent:Person, child:Person)"
  let after := "parentOf(child:Person, parent:Person)"
  let rules := "type Person = Ava, Bea
input parentOf(parent:Person, child:Person) closed
yes parentOf(Ava,Bea)
define eligible(x:Person,y:Person)
  under Care if parentOf(x,y)"
  let a ← get (Text.read rules)
  let b ← get (Text.read (rules.replace before after |>.replace "(Ava,Bea)" "(Bea,Ava)"
    |>.replace "parentOf(x,y)" "parentOf(y,x)"))
  for book in [a,b] do
    let m ← get book.build
    check m "eligible(Ava,Bea)" "always"
    check m "eligible(Bea,Ava)" "never"
  let terms := "language | en | he
role x Person | person A | אדם א
role y Person | person B | אדם ב
eligible(x:Person,y:Person) | $(x) may apply for $(y) | $(x) רשאי להגיש בקשה עבור $(y)
parentOf(parent:Person, child:Person) | $(parent) is a parent of $(child) | $(child) הוא ילדו של $(parent)"
  for (lang,phrase) in [("en","‹person A› is a parent of ‹person B›"),("he","‹אדם ב› הוא ילדו של ‹אדם א›")] do
    let rows ← get (Prose.locatedColumn lang "family.terms" terms)
    let v ← get (Prose.fromColumns lang grammar rows)
    expect ((v.sources.lookup "parentOf").map (·.key) == some before) "lost the original signature"
    expect ((← get (v.publish a)).contains phrase) "wrong parent"
    bad (v.publish b) "family.terms:5"
    let corrected ← get (Prose.vocabulary lang grammar (terms.replace before after))
    let page ← get (corrected.publish b)
    expect (page.contains phrase) "changing the order changed the participants"
    bad (v.read page) after
    let stale ← get (Prose.vocabulary lang grammar (terms.replace before "parentOf"
      |>.replace "$(parent)" "$1" |>.replace "$(child)" "$2"))
    expect (!(← get (stale.publish b)).contains phrase) "positional control no longer distinguishes the editions"
  let parseTerms := fun s => Prose.vocabulary "en" grammar ("language | en\n" ++ s)
  bad (parseTerms (before ++ " | $(other) raised $(child)")) "unknown"
  bad (parseTerms (before ++ " | $(parent) raised $(child")) "unclosed"
  bad (parseTerms (before ++ " | $(parent)0 raised $(child)")) "digit"
  bad (parseTerms (before ++ " | $(parent) raised $(parent)")) "once"
  bad (parseTerms (before ++ " | $(parent) raised")) "2 fields"
  bad (parseTerms (before ++ " | $1 raised $2\nparentOf | $1 has $2")) "duplicate wording"
  bad (parseTerms (before ++ " | $1 raised $2\n!" ++ after ++ " | $2 did not raise $1")) "conflicting"
  bad (parseTerms "p(x:T,x:T) | $1 met $2") "duplicate field"
  let guarded ← get (parseTerms ("!" ++ before ++ " | $(parent) did not raise $(child)"))
  bad (guarded.publish b) "wording expects"
  let named ← get (parseTerms "p(נותן:אדם,מקבל:אדם) | $(מקבל) received from $(נותן)")
  expect (named.predicates.lookup "p" == some "$2 received from $1") "non-Latin fields"
  for (key,wrong) in [(before,"parentOf(parent:Other, child:Person)"),
      ("eligible(x:Person,y:Person)","eligible(y:Person,x:Person)")] do
    let v ← get (Prose.vocabulary "en" grammar (terms.replace key wrong))
    bad (v.publish a) "wording expects"
  IO.println "fields · declarations, inverse, source line and same-sort argument order across languages"

def inspection : IO Unit := do
  let (en,he) ← languages "survivorship"
  let b := Examples.Survivorship.disputed
  let (_,english) ← get (en.inspect b)
  let (_,hebrew) ← get (he.inspect b)
  let age := fun (blocks : List Prose.Block) =>
    (blocks.flatMap (·.parts)).find? (·.code == "elder(y, x)")
  let some a := age english | throw (IO.userError "missing age comparison")
  let some z := age hebrew | throw (IO.userError "missing translated comparison")
  expect (a.node == z.node && a.kind == "input" && z.target == "input.elder")
    "age phrase lost its definition"
  let args := fun (blocks : List Prose.Block) =>
    (blocks.flatMap (·.parts)).filter (fun x => x.node.startsWith (a.node ++ "."))
  expect ((args english).map (·.slot) == [1,2] && (args hebrew).map (·.slot) == [2,1])
    "slots followed the printed order"
  expect ((args english).map (·.target) == (args hebrew).reverse.map (·.target))
    "binding changed in the translation"
  let (v,_) ← languages "quorum"
  let (_,qs) ← get (v.inspect Examples.Quorum.book)
  let uses := (qs.flatMap (·.parts)).filter (·.kind == "role")
  let binds := uses.filter (fun p => p.node == p.target)
  expect (binds.length == 3 && (binds.map (·.node)).eraseDups.length == 3)
    "the three independent seat counts must each have a binder"
  for p in binds do
    expect ((uses.filter (·.target == p.node)).length == 2) "seat role escaped its count"
  let (charges,_) ← languages "charges"
  let (_,cs) ← get (charges.inspect (← get (Text.read (← IO.FS.readFile "cases/uk-land-charges/rules.law"))))
  let phrases := cs.flatMap (·.parts)
  expect (phrases.any fun p => p.kind == "input" && p.text.contains "money or money’s worth")
    "a quoted connective split a predicate"
  expect (!phrases.any (·.kind == "or")) "a word inside an input became a logical alternative"
  let (permit,_) ← languages "inquiry"
  let book ← get (Text.read (← IO.FS.readFile "books/inquiry.law"))
  let (_,blocks) ← get (permit.inspect book)
  let pieces := blocks.flatMap (·.parts)
  let some view := pieces.find? (·.kind == "matching") | throw (IO.userError "missing report list")
  expect (view.code == "matching (district(), extract(d))") "report list included the decision"
  let reports := pieces.filter fun p => p.kind == "report" && p.node.startsWith (view.node ++ ".")
  expect (reports.map (·.code) == ["district()","extract(d)"]) "report scopes conflated"
  IO.println "inspector · paired predicates, argument permutations, lexical scope and quoted connectives"

def inspectClaims : IO Unit := do
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let terms ← IO.FS.readFile "views/survivorship"
  let short := Examples.Survivorship.disputed
  let expanded ← Compose.load "examples/parts/survival.parts"
  let piece := fun (ps : List Prose.Piece) (node : String) => do
    let some p := ps.find? (·.node == node) | throw (IO.userError s!"missing {node}")
    pure p
  for lang in ["en","he"] do
    for (book,v,brief) in [(short,← get (Prose.vocabulary lang grammar terms),true),
        (expanded.book,← expanded.vocabulary lang grammar,false)] do
      let (_,blocks) ← get (v.inspect book)
      let ps := blocks.flatMap (·.parts)
      let fact ← piece ps "r0.c0.body.claim"
      let test ← piece ps "r0.c0.body"
      expect (fact.kind == "claim" && fact.code == "actually_survived(x, y)" &&
        test.code == "established(x, y)" && fact.target != test.target) "claim collapsed into test"
      let some info := fact.mention | throw (IO.userError "missing claim wording")
      expect (info.slots == [1,2] && info.meaning.contains (if lang == "en" then "died after" else "מת אחרי"))
        "missing meaning of survival"
      let some rev := ps.find? (·.code == "not established(y, x)") | throw (IO.userError "missing reversal")
      let reverse ← piece ps (rev.node ++ ".claim")
      expect (reverse.code == "actually_survived(y, x)" && reverse.target == fact.target)
        "negation or argument reversal escaped the surrounding test"
      if brief then
        expect (fact.target.isEmpty && test.target == "input.established") "invented a truth test"
      else
        let dest ← piece ps fact.target
        expect (dest.kind == "rule" && dest.code == fact.code) "claim did not lead to its truth rule"
        let some claim := ps.find? (·.code == "order_claim(i, x, y)") | throw (IO.userError "missing issue")
        let inner ← piece ps (claim.node ++ ".claim")
        expect (inner.code == fact.code && (inner.mention.map (·.slots)) == some [2,3])
          "issue name was included in the proposition"
  let wrong := terms.replace "claim actually_survived Person Person" "claim actually_survived Person Time"
  let v ← get (Prose.vocabulary "en" grammar wrong)
  expect (v.inspect short).toOption.isNone "claim accepted the wrong argument type"
  for bad in ["unknown $(x) $(y)","actually_survived $(x)","actually_survived $(x) $(x)"] do
    let changed := terms.replace "{actually_survived $(x) $(y)}" ("{" ++ bad ++ "}")
    expect (changed != terms) "malformed claim test did not change a row"
    expect (Prose.vocabulary "en" grammar changed).toOption.isNone "malformed claim"
  IO.println "claims · separate truth and finding, both languages, negation, slots and signatures"

def readingStyles : IO Unit := do
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let terms := "language | en | he
role x Person | the sender | השולח
role y Person | the recipient | המקבל
first | $1 signed | $1 חתם
second | $2 addressed $1 | $1 קיבל פנייה מאת $2
!second | $2 did not address $1 | $1 לא קיבל פנייה מאת $2
subject first | 1 | 1
subject second | 2 | 1
out | $1 gave notice to $2 | $1 הודיע ל־$2"
  let b ← get (Text.read "type Person = Ada, Bo
input first(Person) closed
input second(Person,Person) closed
define out(x:Person,y:Person)
under Same if first(x) and second(y,x)
under Other if first(x) and second(x,y)
under Negative if first(x) and not second(y,x)
under Disjunction if first(x) or second(y,x)
under Reversed if first(x) or second(x,y)
under Mixed if first(y) and first(x) or second(y,x)
under Denial if not first(x) or second(y,x)")
  for lang in ["en","he"] do
    let rows ← get (Prose.locatedColumn lang "sample" terms)
    let v ← get (Prose.fromColumns lang grammar rows)
    let compact := {v with style := ← get (Prose.Style.select "compact")}
    let (page,blocks) ← get (compact.inspect b)
    expect ((← get (v.variants b blocks)).length == 8) "missing reading style"
    let pieces := blocks.flatMap (·.parts)
    let [omitted,alternative] := pieces.filter (·.kind == "implicit") | throw (IO.userError "incorrect subject elision")
    let (clause,slot) := if lang == "en" then ("c0",2) else ("c1",1)
    expect (omitted.slot == slot && omitted.antecedent == s!"r0.{clause}.body.l.1" &&
      omitted.target == "r0.head.1" && omitted.node == s!"r0.{clause}.body.r.{slot}") "lost subject"
    let branch := if lang == "en" then "c3" else "c4"
    expect (alternative.node == s!"r0.{branch}.body.r.{slot}" &&
      alternative.antecedent == s!"r0.{branch}.body.l.1" && alternative.target == "r0.head.1")
      "disjunction mixed subjects or crossed a compound branch"
    expect (pieces.any fun p => p.change.any fun e =>
      e.rules == ["coordination"] && e.keys.contains "subject second" && e.expanded.contains "‹")
      "missing wording source"
    let explicit := {v with style := ← get (Prose.Style.select "explicit")}
    let long ← get (explicit.publish b)
    expect (long != page && long.contains (v.word "neg")) "no explicit negative"
    discard <| get (Text.checkRecovery b (← get (explicit.read page)))
    discard <| get (Text.checkRecovery b (← get (compact.read long)))
    expect ((v.sources.lookup "subject second").map Prose.EntrySource.line == some 8) "lost dictionary line"
  let ambiguous ← get (Prose.vocabulary "en" grammar (terms ++ "\nother | addressed $1 | אחר $1"))
  let reading := {ambiguous with style := ← get (Prose.Style.select "compact")}
  let .error message := reading.publish b | throw (IO.userError "published ambiguous ellipsis")
  expect (message.contains "ambiguous phrase") message
  expect (Prose.Style.select "headings,unknown").toOption.isNone "unknown style accepted"
  expect (Prose.vocabulary "en" grammar (terms.replace "2 | 1" "1 | 1")).toOption.isNone
    "noninitial subject accepted"
  expect (Prose.vocabulary "en" grammar (terms ++ "\nshort second x | $1 spoke | $1 דיבר")).toOption.isSome
    "rejected a short form preserving the subject"
  expect (Prose.vocabulary "he" grammar (terms ++ "\nshort second x | $1 spoke | $1 דיבר")).toOption.isNone
    "a heading hid the licensed subject"
  IO.println "styles · per-language subjects, clause boundaries, all eight selections, sources and ambiguity"

/-- The object can be printed first even when fields on both sides of
    its declaration have been inherited from the heading. -/
def namedHeadings : IO Unit := do
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let terms := "language | en
role from Person | the sender
role to Person | the addressee
role other Person | the courier
role item Item | the letter
role site Site | the post office
value Bob | Bob
noun role item | singular
verb come | singular=came
subject sent | 3
subject marked | 1
short sent | $(item) [verb come $(item)] from $(from)
short !sent | $(from) did not send $(item)
sent(from:Person, to:Person, item:Item, site:Site) | $(item) was sent to $(to) by $(from) at $(site)
!sent(from:Person, to:Person, item:Item, site:Site) | $(from) did not send $(item) to $(to) at $(site)
marked | $1 was stamped
record | $1 sent $3 to $2 at $4"
  let b ← get (Text.read "type Person = Ana, Bob
type Item = letter
type Site = office
input sent(from:Person,to:Person,item:Item,site:Site) closed
input marked(Item) closed
define record(from:Person,to:Person,item:Item,site:Site)
under Exact if sent(from,to,item,site)
under Reverse if sent(to,from,item,site)
under Fixed if sent(from,@Bob,item,site)
under Other for other:Person if sent(from,other,item,site)
under Negative if not sent(from,to,item,site)
under Joined if marked(item) and sent(from,to,item,site)")
  let vocab := Prose.vocabulary "en" grammar
  let v ← get (vocab terms)
  let compact := {v with style := ← get (Prose.Style.select "compact")}
  let (page,blocks) ← get (compact.inspect b)
  discard <| get (Text.checkRecovery b (← get (v.read page)))
  expect ((← get (v.variants b blocks)).length == 8) "named short form lost a style"
  let slots := fun (i : Nat) => (blocks.flatMap (·.parts)).filter fun p =>
    p.node.startsWith s!"r0.c{i}.body" && p.kind == "implicit"
  expect ((slots 0).map (·.slot) == [2,4] && (slots 4).map (·.slot) == [2,4])
    "the address or site was not recovered"
  for i in [1,2,3] do
    expect (slots i).isEmpty "hid a different addressee"
  expect ((slots 5).any fun p => p.slot == 3 && p.antecedent == "r0.c5.body.l.1")
    "coordination lost the original subject slot"
  expect ((blocks.flatMap (·.parts)).any fun p => p.text == "came" &&
    p.grammar.endsWith "argument 3" && p.change.any (·.keys.contains "short sent"))
    "the inflection or the dictionary link used a renumbered slot"
  for bad in ["$(from) sent it", "$1 [verb come $(item)] from $(from)",
      "$(item) came from $(other)", "$(item) went to $(to) from $(from) at $(site)",
      "$(item) came from $(item)", "mailed"] do
    expect (vocab (terms.replace "$(item) [verb come $(item)] from $(from)" bad)).toOption.isNone
      s!"invalid named abbreviation {bad}"
  expect (vocab (terms.replace "role site Site" "role site Item")).toOption.isNone
    "inherited a heading role of the wrong sort"
  IO.println "named headings · arbitrary hidden positions, agreement, coordination and reversals"

def publication : IO Unit := do
  let gift ← get (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let samples := [("survivorship","survivorship"),("us-hearsay","hearsay"),
    ("me-overtime","overtime"),("us-preemption","preemption"),("uk-land-charges","charges"),
    ("il-gift","gift")]
  for dir in ← System.FilePath.readDir "cases" do
    unless ← dir.path.isDir do continue
    for f in ← dir.path.readDir do
      unless f.fileName.endsWith ".law" do continue
      let lex := if dir.fileName == "il-gift" then gift else {}
      let b ← get (Text.read (← IO.FS.readFile f.path) lex)
      discard <| get (Text.write b)
  for (path,terms) in (samples.map fun (dir,t) => ("cases/" ++ dir ++ "/rules.law",t)) ++
      [("books/quorum.law","quorum"),("books/ledger.law","ledger"),
       ("books/inquiry.law","inquiry"),("books/review.law","review")] do
    let lex := if terms == "gift" then gift else {}
    let b ← get (Text.read (← IO.FS.readFile path) lex)
    let (en,he) ← languages terms
    let text ← get (en.publish b)
    let hebrew ← get (he.publish (← get (en.read text)))
    let back ← get (he.read hebrew)
    get (Text.checkRecovery b back)
    expect ((← get (en.publish back)) == text) s!"unstable publication of {path}"
    discard <| get back.build
    if terms == "survivorship" then get (Text.checkRecovery Examples.Survivorship.book b)
    if terms == "quorum" then get (Text.checkRecovery Examples.Quorum.book b)
  let mixed ← get (Text.read "input eastern() open
define district()
  under Possible if across some record matching (eastern()) (eastern())
  under Local if across every (eastern()) matching (eastern()) (eastern())")
  let (en,he) ← languages "inquiry"
  for lang in [en,he] do
    get (Text.checkRecovery mixed (← get (lang.read (← get (lang.publish mixed)))))
  for (name,terms) in [("family","succession"),("grants","grants")] do
    let b := (← Compose.load ("examples/properties/" ++ name ++ ".parts")).book
    let (en,he) ← languages terms
    for lang in [en,he] do
      get (Text.checkRecovery b (← get (lang.read (← get (lang.publish b)))))
    let compact ← get (Text.write b)
    let (_,s) ← get (Text.transcribe compact {} gift)
    let (restored,_) ← get (Text.transcribe s gift {})
    get (Text.checkRecovery b restored)
  let quoted := "input x() closed\ndefine y()\nunder \"5(1)(c) for # if \"\"paid\"\"\" if x() # note"
  let (quotedBook,out) ← get (Text.transcribe quoted {} gift)
  let (back,src) ← get (Text.transcribe out gift {})
  get (Text.checkRecovery quotedBook back)
  expect (src == quoted) "quoted citation changed"
  let q ← get quotedBook.build
  expect (q.grounds.map Ground.label == ["5(1)(c) for # if \"paid\""]) "quoted label lost"
  reject (quoted ++ "\"\nunder \"unfinished if x()") "unterminated"
  let grammar ← IO.FS.readFile "lexicons/grammar"
  let terms := (← IO.FS.readFile "views/ledger") ++ "\nrole j Item | item J | פריט ב"
  let sums ← get (Text.read "type Item = rent, fuel
type Amount = 2, 5
input owed(Item,Amount) closed
yes owed(rent,5)
define over()
under Same if sum a:Amount (owed(@rent,a)) = sum i:Item, j:Item, a:Amount (i = j and owed(i,a))")
  discard <| get (Text.write sums)
  for lang in ["en","he"] do
    let v ← get (Prose.vocabulary lang grammar terms)
    let recovered ← get (v.read (← get (v.publish sums)))
    get (Text.checkRecovery sums recovered)
    check (← get recovered.build) "over()" "always"
  for bad in ["p | $1 x $1", "p | $2","p | phrase\nq | phrase"] do
    expect (Prose.vocabulary "en" grammar ("language | en\n" ++ bad)).toOption.isNone "invalid terms"
  let (quorum,_) ← languages "quorum"
  let nested ← get (Text.read "type Seat = A, B
input present(Seat) closed
define quorate()
under Vote if (present(@A) or present(@B)) and 2 * (1 + (2 + 3)) > 10")
  discard <| get (Text.write nested)
  let both := {quorum with values := [("A","seat A"),("B","seat B")]}
  discard <| get (both.publish nested)
  let alt ← get (Text.read "type Seat = A, B
input present(Seat) open
define quorate()
  under \"Vote for and against\" if (1 + count s:Seat (present(s))) * (count s:Seat (present(s)) + 1) >= 4
define accounted()
  under Possible if across some (present(@A),present(@B)) (applies \"Vote for and against\" quorate())")
  let (_,heVotes) ← languages "quorum"
  for v in [both,{heVotes with values := [("A","א"),("B","ב")]}] do
    let (page,blocks) ← get (v.inspect alt)
    let link := (blocks.flatMap (·.parts)).find? (·.kind == "application")
    expect (link.map (·.target) == some "r0.c0.label") "clause reference lost its definition"
    let back ← get (v.read page)
    get (Text.checkRecovery alt back)
    check (← get back.build) "accounted()" "always"
  let q := Examples.Quorum.book
  let words ← get (quorum.publish q)
  let strict ← get (quorum.read (words.replace "is at least" "exceeds"))
  expect (Text.checkRecovery q strict).toOption.isNone "strictness vanished in publication"
  let diff ← get ((← get q.build).distinguish (← get strict.build) ⟨"quorate",[]⟩)
  expect (diff == .result false) "three times a number of seats cannot equal ten"
  let (en,he) ← languages "survivorship"
  let b := Examples.Survivorship.disputed
  let page ← get (he.publish b)
  expect (he.read (page ++ "define hidden()")).toOption.isNone "concealed rule"
  expect (he.read (page ++ "assume elder(@wife,@husband)")).toOption.isNone "concealed constraint"
  expect (en.publish Examples.Quorum.book).toOption.isNone "missing vocabulary"
  let changed := page.replace "‹אדם א׳› צעיר יותר מ־‹אדם ב׳›" "‹אדם ב׳› צעיר יותר מ־‹אדם א׳›"
  let edited ← get (he.read changed)
  expect (Text.checkRecovery b edited).toOption.isNone "reversed arguments escaped detection"
  let english ← get (en.publish edited)
  expect (english.contains "‹person A› is older than ‹person B›") "role order in translation"
  let m ← get b.build
  let n ← get ((en.read english).bind Book.build)
  check m "survived(wife,husband)" "¬?his"
  check n "survived(wife,husband)" "?hers"
  check m "survived(wife,husband)" "?hers" {repeal := ["184 Younger deemed to survive"]}
  let diff ← get (m.distinguish n ⟨"survived",["wife","husband"]⟩)
  expect (diff.render == "(¬?hers ∧ ¬?his)") "amendment changed the wrong situations"
  IO.println "publication · source recovery, bilingual books, Lean authorship and a role reversal"

end Tests.Publication
