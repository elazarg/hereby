import Law.Interfaces

namespace Law.Book.Library.Paths
open Law.Rel Law.Draft

/-- Nonempty directed paths. Only a cycle establishes a path to oneself.
    A client supplies links directly or defines them with ordinary clauses. -/
def relation (key domain link path first last via : String) : Interface where
  key := key
  roles := [(first,domain),(last,domain),(via,domain)]
  exports := [⟨⟨link,[first,last]⟩,true,none⟩]
  rules := "  " ++ Atom.text ⟨path,[first,last]⟩ ++
    "\n    under " ++ quote (key ++ " — direct") ++ " if " ++ quote link ++
    "\n    under " ++ quote (key ++ " — indirect") ++ " for some " ++ quote via ++
    "\n      if " ++ quote link ++ " using " ++ quote via ++ " as " ++ quote last ++
    " and " ++ quote path ++ " using " ++ quote via ++ " as " ++ quote first

def lineage := relation "Kinship — lineal descent" "people" "parent of" "ancestor of"
  "parent" "child" "intermediate"

def control := relation "Companies — chain of control" "companies" "direct control" "controls"
  "holding company" "subsidiary" "intermediate"

end Law.Book.Library.Paths
