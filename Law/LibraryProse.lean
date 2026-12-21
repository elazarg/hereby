import Law.Compose
import Law.Prose.Vocabulary

/-! Reuse the instance mapping for a library's vocabulary. Only grammar
    positions contain references. Role names, noun features, values and
    all ordinary words in either language keep their spelling. -/
namespace Law

private def Library.Mapping.wording (m : Mapping) (entry : String × String) : String × String :=
  let (key,form) := entry
  let pred := fun (s : String) =>
    if s.startsWith "!" then "!" ++ m.predicate (s.drop 1).toString else m.predicate s
  let template := fun (s : String) =>
    match s.splitOn "{" with
    | [before,after] =>
      let name := (after.takeWhile (· != ' ')).toString
      before ++ "{" ++ m.predicate name ++ (after.drop name.length).toString
    | _ => s
  if let .ok (name,some fields) := Prose.fieldKey key then
    let bound := fields.map fun (x,t) => (x,m.sort t)
    (pred name ++ "(" ++ Text.rolesText bound ++ ")",template form)
  else
    match key.splitOn " " with
    | ["role",x,t] => ("role " ++ x ++ " " ++ m.sort t,form)
    | ["type",t] => ("type " ++ m.sort t,form)
    | ["subject",name] => ("subject " ++ pred name,form)
    | "claim" :: name :: types =>
      (String.intercalate " " ("claim" :: m.predicate name :: types.map m.sort),form)
    | "short" :: name :: args =>
      (String.intercalate " " ("short" :: pred name :: args),template form)
    | [name] => (pred name,template form)
    | _ => entry

/-- Deliberately read the dictionaries only for a publication request.
    Missing wording in one language cannot disable evaluation. -/
def Compose.Assembly.vocabulary (a : Assembly) (lang grammar : String) : IO Prose.Vocabulary := do
  let read := fun rename (path : System.FilePath) => do
    IO.ofExcept ((Prose.locatedColumn lang path.toString (← IO.FS.readFile path) rename).mapError fun e => s!"{path} — {e}")
  let mut entries := (← a.terms.mapM (read id)).flatten
  -- Wording for adapted signatures belongs to the client. A template's
  -- argument slots can refer to different roles after adding context or
  -- mapping fields, including inside a nested phrase or an abbreviation.
  for i in a.instances do
    unless i.context.isEmpty && i.mapping.fields.isEmpty do continue
    entries := entries ++ (← i.template.terms.mapM (read i.mapping.wording)).flatten
  IO.ofExcept (Prose.fromColumns lang grammar entries)

end Law
