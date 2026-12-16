/- A row is the set of moves that meet the objective in every world
   compatible with a particular observable reply. Index only reachable replies. -/
namespace Menus

variable {Move S T : Type}

def Wins (rows : S → Move → Prop) (menu : Move → Prop) :=
  ∃ plan : S → Move, ∀ s, menu (plan s) ∧ rows s (plan s)

theorem hits (rows : S → Move → Prop) (menu : Move → Prop) :
    Wins rows menu ↔ ∀ s, ∃ m, menu m ∧ rows s m := by
  constructor
  · rintro ⟨plan,h⟩ s
    exact ⟨plan s,h s⟩
  · intro h
    exact ⟨fun s => Classical.choose (h s),fun s => Classical.choose_spec (h s)⟩

/-- If a reply lacks a tighter counterpart, the menu excluding all its
    successful moves separates the two systems. -/
theorem allMenus (a : S → Move → Prop) (b : T → Move → Prop) :
    (∀ menu, Wins a menu → Wins b menu) ↔
    ∀ t, ∃ s, ∀ m, a s m → b t m := by
  constructor
  · intro transfer t
    apply Classical.byContradiction
    intro none
    have win : Wins a (fun m => ¬ b t m) := by
      apply (hits _ _).mpr
      intro s
      apply Classical.byContradiction
      intro absent
      exact none ⟨s,fun m ha => Classical.byContradiction fun hn => absent ⟨m,hn,ha⟩⟩
    obtain ⟨p,h⟩ := transfer _ win
    exact (h t).1 (h t).2
  · rintro cover menu ⟨p,h⟩
    apply (hits _ _).mpr
    intro t
    obtain ⟨s,sub⟩ := cover t
    exact ⟨p s,(h s).1,sub _ (h s).2⟩

#print axioms allMenus
end Menus
