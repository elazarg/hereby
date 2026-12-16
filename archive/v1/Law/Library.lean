import Law.Library.Evidence
import Law.Library.Commitments
import Law.Library.Grants
import Law.Library.Promises
import Law.Library.Events
import Law.Library.Paths
import Law.Library.Priority
import Law.Library.Occurrences
import Law.Library.Orders
import Law.Library.Shares
import Law.Library.History
import Law.Library.Property
import Law.Library.Social

namespace Law.Book.Library
open Law.Rel

abbrev Evaluator := Record → Lookup → Except String (List Hit)

/-- Register each calculation alongside its public contract. -/
def calculations : List (Interface × Evaluator) := [(Shares.contract, Shares.run)]

/-- The catalog is fixed for a reader edition, like its grammar. -/
def catalog : List Interface :=
  Events.interfaces [] ++ Orders.interfaces {} ++ calculations.map Prod.fst ++
  [Evidence.reports, Evidence.assessment, Commitments.claims, Commitments.exclusive, Commitments.settlement, Grants.issuance,
   Promises.promise, Promises.access, Paths.lineage, Paths.control, Occurrences.classification, Priority.highest, History.persistence, Social.family, Property.ownership, Property.proposal]

end Law.Book.Library
