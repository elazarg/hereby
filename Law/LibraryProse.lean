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
  match key.splitOn " " with
  | ["role",x,t] => ("role " ++ x ++ " " ++ m.sort t,form)
  | ["type",t] => ("type " ++ m.sort t,form)
  | "claim" :: name :: types =>
    (String.intercalate " " ("claim" :: m.predicate name :: types.map m.sort),form)
  | "short" :: name :: args =>
    (String.intercalate " " ("short" :: pred name :: args),template form)
  | [name] => (pred name,template form)
  | _ => entry

/-- Deliberately read the dictionaries only for a publication request.
    Missing wording in one language cannot disable evaluation. -/
def Compose.Assembly.vocabulary (a : Assembly) (lang grammar : String) : IO Prose.Vocabulary := do
  let read := fun (path : System.FilePath) => do
    IO.ofExcept ((Prose.column lang (← IO.FS.readFile path)).mapError fun e => s!"{path} — {e}")
  let mut entries := (← a.terms.mapM read).flatten
  for i in a.instances do
    let library := (← i.template.terms.mapM read).flatten
    entries := entries ++ library.map i.mapping.wording
  IO.ofExcept (Prose.vocabularyEntries lang grammar entries)

end Law
