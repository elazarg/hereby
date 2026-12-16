import Std.Data.HashMap.Basic
import Law.Alternatives

/-! Cardinality on complete input tables. A constraint fixes every other
    argument in signature order. Check the whole roster, including empty groups. -/
namespace Law.Columns
open Law.Rel Law.Draft

structure Single where
  role : String
  relation : String
  keys : Names
  deriving Repr, DecidableEq

def Single.text (q : Single) :=
  "Require exactly one " ++ quote q.role ++ " in " ++ quote q.relation ++
  if q.keys.isEmpty then "" else " per " ++ namesText q.keys

def parse (line : String) : Except String Single := do
  let [_,role," in ",rel] := (line.splitOn "\"").take 4 | throw "expected a single-valued column"
  let pre := "Require exactly one " ++ quote role ++ " in " ++ quote rel
  let keys ← if line == pre then pure [] else
    needSome "invalid key list" (names? (line.dropPrefix (pre ++ " per ")).toString)
  let q := Single.mk role rel keys
  unless validName role && validName rel && line == q.text do throw "invalid column"
  return q

def Single.check (q : Single) (p : Program) (record : Record) : Except String Unit := do
  let some a := p.inputs.find? (·.name == q.relation) | throw "require a raw input column"
  unless unique a.args && a.args.contains q.role && a.args.erase q.role == q.keys do
    throw "identify one role and all other roles in signature order"
  let mut ds := []
  let mut size := 1
  for role in q.keys ++ [q.role] do
    let domain ← p.domain role
    let xs ← needSome "missing column domain" (record.frame.domains.lookup domain)
    size := size * xs.length
    if size > 65536 then throw "too many assignments for a column"
    ds := ds ++ [(role,xs)]
  for env in product ds.dropLast do
    let n ← countColumn (record.lookup []) ((ds.lookup q.role).getD []) env q.role a
    if n != 1 then
      throw s!"{q.text}. Found {n} for {namesText (env.map Prod.snd)}"

end Law.Columns

namespace Law.Columns
open Law.Rel Law.Draft

/-- A functional dependency, scoped to the positive tuples of a single reading.
    Unlike Single, it makes no demand on keys that never occur. -/
structure Key where
  spec : Atom
  indices : List Nat
  deriving Repr, DecidableEq

def Key.resolve (signatures : List Atom) (spec : Atom) : Except String Key := do
  let [sig] := signatures.filter (·.name == spec.name)
    | throw ("unknown or ambiguous key relation " ++ quote spec.name)
  unless !spec.args.isEmpty && unique spec.args && spec.args.all sig.args.contains do
    throw ("expected distinct key roles from " ++ sig.text)
  return ⟨spec,spec.args.map sig.args.idxOf⟩

def Key.check (k : Key) (rows : List Atom) : Except String Unit := do
  let mut seen : Std.HashMap Names Atom := {}
  for a in rows do
    if a.name != k.spec.name then continue
    let some id := k.indices.mapM fun i => a.args[i]?
      | throw ("missing key column in " ++ a.text)
    if let some prior := seen[id]? then
      unless prior == a do
        throw ("conflicting payloads for " ++ k.spec.text ++ " = " ++ namesText id ++
          " — " ++ prior.text ++ " / " ++ a.text)
    else seen := seen.insert id a

end Law.Columns
