import Law.Interfaces

namespace Law.Book.Library.Property

/-- A snapshot of title. Multiple owners may coexist. Possession, acquisition
    and continued ownership require their own evidence or rules. -/
def ownership : Interface where
  key := "Property — ownership"
  roles := [("owner","people"),("asset","assets"),("time","times")]
  exports := [⟨⟨"owns",["owner","asset","time"]⟩,true,none⟩]

/-- A proposed transfer with explicit parties, asset and time. Its legal effect is left to the client. -/
def proposal : Interface where
  key := "Transactions — proposed transfer"
  roles := [("transaction","transactions"),("transferor","people"),
            ("transferee","people"),("asset","assets"),("time","times")]
  exports := [⟨⟨"proposes transfer",["transaction","transferor","transferee","asset","time"]⟩,
               false,none⟩]

end Law.Book.Library.Property
