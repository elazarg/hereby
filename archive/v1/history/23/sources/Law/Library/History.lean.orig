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
  coverage := [("cut short","covered"), ("effective","covered"), ("inactive","covered")]
  rules := r#"  "covered" for "record", "query"
    under "History — coverage" for some "limit"
      if "inspect" and "history certified through" and "query" is no later than "limit"
  "cut short" for "record", "start", "query"
    under "History — intervening end" for some "stop"
      if "covered" and "begins" and "ends"
      and "start" is no later than "stop" and "stop" is no later than "query"
  "effective" for "record", "query"
    under "History — surviving start" for some "start"
      if "covered" and "begins" and "start" is no later than "query" and not "cut short"
  "inactive" for "record", "query"
    under "History — no surviving start" if "covered" and not "effective""#

end Law.Book.Library.History
