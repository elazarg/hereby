import Law.Book

/-! A source book written in Lean. Compare cases/survivorship/rules.law. -/
namespace Law.Examples.Survivorship

private def established (a b : Term) : Formula := .call ⟨"established",[a,b]⟩

def book : Book :=
  let x := Term.role "x"
  let y := Term.role "y"
  let distinct := Formula.neg (.equal x y)
  let unknown := Formula.and (.and distinct (.neg (established x y))) (.neg (established y x))
  let younger := Formula.call ⟨"elder",[y,x]⟩
  let proof := Clause.mk "Proof of the order" [] (established x y)
  let fallback := Clause.mk "184 Younger deemed to survive" []
    (.and unknown younger)
  { domains := [("Person",["husband","wife"])]
    inputs := [.ofRoles "established" [("survivor","Person"),("other","Person")] true,
      .ofRoles "elder" [("older","Person"),("younger","Person")] true]
    relations := [⟨"survived",[("x","Person"),("y","Person")],[proof,fallback],none⟩] }

def disputed : Book :=
  let wife := Term.value "wife"
  let husband := Term.value "husband"
  { book with
    evidence := [(⟨"elder",["husband","wife"]⟩,.lit true),
      (⟨"established",["wife","husband"]⟩,.var (.finding "hers")),
      (⟨"established",["husband","wife"]⟩,.var (.finding "his"))]
    assumptions := [.neg (.and (established wife husband) (established husband wife))] }

end Law.Examples.Survivorship
