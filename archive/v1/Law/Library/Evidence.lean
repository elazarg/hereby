import Law.Interfaces

/-! Reporting and deciding are separate policies. A client can import either,
    supply admissibility by rule, or bring its own opposing grounds. -/
namespace Law.Book.Library.Evidence
open Law.Rel Law.Draft

private def input (name : String) (args : Names) : Fact := ⟨⟨name,args⟩,true,none⟩

/-- Each ID identifies a filing by one source about one question. A filing
    may carry either, both or neither sign. Withdrawal is by that source
    and ID. Only the client knows which sources to admit on which topics. -/
def reports : Interface where
  key := "Evidence — attributed reports"
  roles := [("report","reports"),("source","sources"),("question","questions")]
  parameters := ["reports","sources","questions"]
  exports := [input "filed" ["report","source","question"],input "withdrawn" ["report","source"],
    input "admitted" ["source","question"],input "affirms" ["report"],input "denies" ["report"]]
  keys := [⟨"filed",["report"]⟩]
  rules := r#"  "active report" for "report", "source", "question"
    under "Admitted and still on file" if "filed" and "admitted" and not "withdrawn"
  "affirmation" for "question"
    under "Active affirmation" for some "report", "source" if "active report" and "affirms"
  "denial" for "question"
    under "Active denial" for some "report", "source" if "active report" and "denies""#

/-- Vocabulary for the same policy over different signatures. -/
structure Opposition where
  yes : String := "affirmation"
  no : String := "denial"
  conflict : String := "conflicting evidence"
  settled : String := "settled"
  positive : String := "accepted"
  negative : String := "rejected"
  clash : String := "Opposed reports"
  yesOnly : String := "Unopposed affirmation"
  noOnly : String := "Unopposed denial"
  accept : String := "Affirmation prevails"
  reject : String := "Denial prevails"

def unopposed (name : String) (roles : Env) (t : Opposition) : Interface :=
  let args := roles.map Prod.fst
  let head := fun x => "  " ++ Atom.text ⟨x,args⟩
  let clause := fun label body => "    under " ++ quote label ++ " if " ++ body
  let gate := "    only when " ++ quote t.settled
  let yes := quote t.yes
  let no := quote t.no
  { key := name, roles, parameters := (roles.map Prod.snd).eraseDups
    exports := [input t.yes args, input t.no args]
    rules := String.intercalate "\n" [
      head t.conflict, clause t.clash (yes ++ " and " ++ no),
      head t.settled, clause t.yesOnly (yes ++ " and not " ++ no),
      clause t.noOnly (no ++ " and not " ++ yes),
      head t.positive, gate, clause t.accept yes,
      head t.negative, gate, clause t.reject no] }

def assessment := unopposed "Evidence — unopposed" [("question","questions")] {}

end Law.Book.Library.Evidence
