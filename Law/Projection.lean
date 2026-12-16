import Law.Book

/-! The review copy repeats the actual arguments at every reference.
    The inverse recomputes those annotations, so a stale or edited list
    cannot silently become an instruction to bind another role. -/
namespace Law.Book
open Law.Rel Law.Draft

def Source.signatures (s : Source) :=
  s.inputs ++ s.computed ++ s.register.toList.map (·.spec.window.effect) ++ (s.definitions ++ s.register.toList.flatMap Register.after ++
    s.final.toList.flatten).map Definition.head

private def annotate (s : Source) (test : String) : Except String String := do
  let c ← match ← condition test with
    | .test _ c | .aggregate _ c => pure c
    | .compare _ => return test
  let some a := s.signatures.find? (·.name == c.relation) | throw "missing signature"
  return test ++ " for " ++ namesText (← c.bind a).args

private def rewriteCalls (f : String → Except String String) (input : String) :
    Except String String := do
  let lines ← (input.splitOn "\n").mapM fun line => do
    if line.startsWith "    only when " then
      return "    only when " ++ (← f (line.dropPrefix "    only when ").toString)
    unless line.startsWith "    under " do return line
    let [title,body] := split line " if " | throw "expected a clause"
    let terms ← (split body " and ").mapM f
    return title ++ " if " ++ String.intercalate " and " terms
  return String.intercalate "\n" lines

def expanded (s : Source) := rewriteCalls (annotate s) s.text

def eraseArgs (input : String) : Except String Source := do
  decode (← rewriteCalls (fun t => pure ((split t " for ").headD "")) input)

structure Review where
  doc : Checked
  text : String
  recovery : eraseArgs text = .ok doc.source
  exactArgs : expanded doc.source = .ok text

def review (doc : Checked) : Except String Review := do
  match e : expanded doc.source with
  | .error msg => throw msg
  | .ok text =>
    match h : eraseArgs text with
    | .error msg => throw msg
    | .ok s =>
      if eq : s = doc.source then return ⟨doc,text,by rw [eq] at h; exact h,e⟩
      else throw "review changed the rule"

def fromReview (src : String) : Except String Review := do
  let text ← unflow (src.dropSuffix "\n").toString
  let doc ← (← eraseArgs text).check
  let copy ← review doc
  unless copy.text == text do throw "argument lists disagree with their declarations or substitutions"
  return copy

theorem review_injective {x y : Review} (same : x.text = y.text) :
    x.doc.source = y.doc.source := by
  have h := x.recovery
  rw [same,y.recovery] at h
  exact (Except.ok.inj h).symm

/-- The same inverse for both presentations. Strip argument annotations
    to recover the candidate, then require one consistent rendering. -/
def decodePage (src : String) : Except String Source := do
  let text ← unflow (src.dropSuffix "\n").toString
  let s ← eraseArgs text
  if s.text == text then return s
  unless (← expanded s) == text do
    throw "argument lists disagree with their declarations or substitutions"
  return s

def readPage (src : String) : Except String Checked := do (← decodePage src).check

structure Page where
  doc : Checked
  text : String
  verbose : Bool
  recovery : decodePage text = .ok doc.source

def page (d : Checked) (verbose := false) : Except String Page := do
  let raw ← if verbose then Review.text <$> review d else pure d.source.text
  let text := flow raw
  match h : decodePage text with
  | .error msg => throw msg
  | .ok s =>
    if e : s = d.source then return ⟨d,text,verbose,by rw [e] at h; exact h⟩
    else throw "layout changed the source"

theorem page_injective {a b : Page} (same : a.text = b.text) : a.doc.source = b.doc.source := by
  have h := a.recovery
  rw [same,b.recovery] at h
  exact (Except.ok.inj h).symm

end Law.Book
