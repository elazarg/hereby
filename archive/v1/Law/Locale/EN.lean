import Law.Interfaces

namespace Law.Book.Locale.EN

def notice : Interface where
  key := "Actions — notice"
  roles := [("sender","people"),("recipient","people")]
  exports := []
  forms := [
    ⟨.must,"notify","sender",some "recipient","must notify","","en",""⟩,
    ⟨.did,"notify","sender",some "recipient","notified","","en",""⟩]

end Law.Book.Locale.EN
