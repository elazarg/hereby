import Law.Locale.EN
import Law.Library
import Law.Library.IL
import Law.Locale.HE

namespace Law.Book.Edition

/-- The installed edition can add vocabularies and jurisdictions independently.
    Only explicit imports contribute declarations to a book. -/
def catalog := Library.catalog ++ [Locale.EN.notice] ++ Locale.HE.interfaces ++ Library.IL.interfaces

end Law.Book.Edition
