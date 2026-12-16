import Law.Interfaces

namespace Law.Book.Library.Priority

/-- Opt in when one question has an explicit ranking of its candidates.
    The client determines each candidate's eligibility and natural rank.
    Preserve all maximal tuples, including ties, without declaring any
    positions incompatible. Rank zero can serve as a default. -/
def highest : Interface where
  key := "Priority — highest rank"
  roles := [("question","questions"),("position","positions"),("rank","ranks"),
            ("other position","positions"),("higher rank","ranks")]
  exports := [⟨⟨"candidate",["question","position","rank"]⟩,true,none⟩]
  rules := r#"  "outranked candidate" for "question", "position", "rank"
    under "Priority — stronger candidate" for some "other position", "higher rank"
      if "candidate"
      and "candidate" using "other position" as "position" using "higher rank" as "rank"
      and "rank" is less than "higher rank"
  "prevailing candidate" for "question", "position", "rank"
    under "Priority — no stronger candidate" if "candidate" and not "outranked candidate""#

end Law.Book.Library.Priority
