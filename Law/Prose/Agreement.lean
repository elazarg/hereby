import Law.Syntax

/-! Inflection belongs to a language column. A table selects a form by
    the grammatical features of a particular logical argument. The slot
    is independent of where the noun occurs in the sentence. -/
namespace Law.Prose

abbrev Words := List (String × String)

structure Agreement where
  nouns : List (Term × String) := []
  forms : List ((String × String) × Words) := []

namespace Agreement

def paradigm (s : String) : Except String Words := do
  let mut forms : Words := []
  for pair in s.splitOn "," do
    let [k,f] := (pair.splitOn "=").map (·.trimAscii.toString)
      | throw s!"expected feature=form in {pair}"
    if k.isEmpty || f.isEmpty || f.toList.any ("[]$".toList.contains ·) then
      throw s!"invalid inflection {pair}"
    if (forms.lookup k).isSome then throw s!"repeated form for {k}"
    forms := (k,f) :: forms
  return forms

def noun (g : Agreement) (t : Term) : String :=
  (g.nouns.lookup t).map (fun f => "Noun phrase · " ++ f) |>.getD ""

structure Wording where
  pieces : List (String × String)

def Wording.text (w : Wording) := String.join (w.pieces.map Prod.fst)

private def marker (part pattern : String) : Except String (String × String × String × String) := do
  let [spec,rest] := part.splitOn "]" | throw s!"expected a closing ] in {pattern}"
  let [kind,name,index] := spec.splitOn " " | throw s!"expected word class, name and slot in [{spec}]"
  return (kind,name,index,rest)

/-- The controller of an inflection is a whole slot, never a second
    mention. Resolve it before substituting references in the text. -/
def bindFields (pattern : String) (fields : List String) : Except String String := do
  if !pattern.contains '[' then return pattern
  let first :: parts := pattern.splitOn "[" | throw "missing phrase"
  let refs := fields.map fun field => "$(" ++ field ++ ")"
  let mut out := first
  for part in parts do
    let (kind,name,index,rest) ← marker part pattern
    if kind.contains '$' || name.contains '$' then throw s!"unexpected field in [{kind} {name} {index}]"
    let slot := if refs.contains index then toString (refs.idxOf index + 1) else index
    unless slot.toNat?.isSome do throw s!"unknown agreement slot {index} in {pattern}"
    out := out ++ s!"[{kind} {name} {slot}]" ++ rest
  return out

/-- At vocabulary loading, check the category, name and slot. At use,
    resolve the noun features and require a matching inflection. -/
def render (g : Agreement) (pattern : String) (arity : Nat)
    (args : Option (List Term) := none) (originalSlots : List Nat := []) : Except String Wording := do
  let first :: parts := pattern.splitOn "[" | throw "missing phrase"
  if first.contains ']' then throw s!"unexpected ] in {pattern}"
  let mut pieces := #[(first,"")]
  for part in parts do
    let (kind,name,index,rest) ← marker part pattern
    let some (i+1) := index.toNat? | throw s!"invalid slot in [{kind} {name} {index}]"
    unless i < arity do throw s!"no argument {index} in {pattern}"
    let some table := g.forms.lookup (kind,name) | throw s!"unknown {kind} {name}"
    if let some ts := args then
      let some t := ts[i]? | throw s!"missing argument {index}"
      let some features := g.nouns.lookup t | throw s!"missing noun features for slot {index} of {pattern}"
      let some form := table.lookup features | throw s!"missing {features} form of {kind} {name}"
      let slot := originalSlots[i]?.getD (i+1)
      let note := s!"{kind.capitalize} {name} · {features} · agrees with argument {slot}"
      pieces := (pieces.push (form,note)).push (rest,"")
  return ⟨pieces.toList⟩

end Agreement
end Law.Prose
