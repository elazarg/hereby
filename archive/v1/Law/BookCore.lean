import Law.Book.Compile

/-! Certify source recovery and compilation against the same catalog. -/
namespace Law.Book

structure Certified (catalog : List Interface) where
  source : Source
  plan : Plan
  recovery : decodeWith catalog source.text = .ok source
  compiled : compile source = .ok plan

def Source.checkWith (s : Source) (catalog : List Interface) : Except String (Certified catalog) := do
  match h : decodeWith catalog s.text with
  | .error e => throw e
  | .ok other =>
    if eq : other = s then
      match c : compile s with
      | .error e => throw e
      | .ok plan => return ⟨s,plan,by rw [eq] at h; exact h,c⟩
    else throw "recovery failed"

def loadWith (catalog : List Interface) (input : String) : Except String (Certified catalog) := do
  (← decodeWith catalog (← unflow (input.dropSuffix "\n").toString)).checkWith catalog

theorem Certified.injective {catalog} {x y : Certified catalog} (h : x.source.text = y.source.text) : x.source = y.source := by
  have e := x.recovery
  rw [h,y.recovery] at e
  exact (Except.ok.inj e).symm

end Law.Book
