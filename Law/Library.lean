import Law.Library.Shares
import Law.Library.History
import Law.Library.IL
import Law.Library.Property
import Law.Library.Social

namespace Law.Book.Library

/-- The catalog is fixed for a reader edition, like its grammar. -/
def catalog : List Interface := IL.interfaces ++ [Shares.contract, History.persistence, Social.family, Property.ownership, Property.proposal]

end Law.Book.Library
