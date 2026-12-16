import Law.Book.Articles

/-! Bilingual surface API with checked round trips for both print formats. -/
namespace Law.Book

namespace Surface

inductive Language where | en | he
  deriving DecidableEq

def detect (s : String) := if s.startsWith "תפקידים\n" then Language.he else .en

/-- There is one decoder and one checker. The Hebrew front end does not
    have its own accounts, scope policy or interpreter. -/
def decode (src : String) : Except String Source := do
  let he := detect src == .he
  let src ← if src.contains ("\n\n" ++ Articles.title he ++ "\n") then Articles.restore he src else pure src
  match detect src with
  | .en => decodePage src
  | .he =>
    let en ← Hebrew.convert false src
    unless (← Hebrew.convert true en) == src do throw "נדרש ניסוח עברי אחיד"
    decodePage en

def read (src : String) : Except String Checked := do (← decode src).check

structure Printed where
  doc : Checked
  text : String
  recovery : decode text = .ok doc.source

def print (d : Checked) (lang : Language) (verbose := false) : Except String Printed := do
  let en := (← page d verbose).text
  let text ← match lang with
    | .en => pure en
    | .he => Hebrew.convert true en
  match h : decode text with
  | .error e => throw e
  | .ok s =>
    if eq : s = d.source then return ⟨d,text,by rw [eq] at h; exact h⟩
    else throw "הטקסט המודפס שינה את הכללים"

def articles (d : Checked) (lang : Language) : Except String Printed := do
  let text ← Articles.render (lang == .he) d.source
  match h : decode text with
  | .error e => throw e
  | .ok s =>
    if eq : s = d.source then return ⟨d,text,by rw [eq] at h; exact h⟩
    else throw "article rendering changed the source"

theorem injective {a b : Printed} (same : a.text = b.text) : a.doc.source = b.doc.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

def explain (lang : Language) (t : Trace) (d : Checked) :=
  t.render d (match lang with | .en => {} | .he => Hebrew.words)

end Surface
end Law.Book
