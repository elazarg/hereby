import Law.Interfaces

namespace Law.Book.Library.History

/-- One independent, initially inactive state per record. End wins ties.
    Coverage attests to all changes from inception through the indicated time. -/
def persistence : Interface where
  key := "History — effect until ended"
  roles := [("record","records"),("start","times"),("stop","times"),
            ("query","times"),("limit","times")]
  exports := [
    ⟨⟨"begins",["record","start"]⟩,true,none⟩,
    ⟨⟨"ends",["record","stop"]⟩,true,none⟩,
    ⟨⟨"inspect",["record","query"]⟩,false,none⟩,
    ⟨⟨"history certified through",["record","limit"]⟩,false,none⟩]
  rules := r#"  "covered" for "record", "query"
    under "History — coverage" for some "limit"
      if "inspect" and "history certified through" and "query" is no later than "limit"
  "cut short" for "record", "start", "query"
    only when "covered"
    under "History — intervening end" for some "stop"
      if "begins" and "ends"
      and "start" is no later than "stop" and "stop" is no later than "query"
  "effective" for "record", "query"
    only when "covered"
    under "History — surviving start" for some "start"
      if "begins" and "start" is no later than "query" and not "cut short"
  "inactive" for "record", "query"
    only when "covered"
    under "History — no surviving start" if not "effective""#

end Law.Book.Library.History
