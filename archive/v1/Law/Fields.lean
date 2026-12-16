import Law.Alternatives

/-! Alternative records with named, independently variable fields. A field
    selects values for a specified argument of a finding. The other
    arguments are held fixed. Never invent a fact from a missing field. -/
namespace Law.Fields
open Law.Rel Law.Draft

/-- Generate just the combinations of the requested size. -/
def pick : List α → Nat → List (List α)
  | _, 0 => [[]]
  | [], _+1 => []
  | x :: xs, k+1 => (pick xs k).map (x :: ·) ++ pick xs (k+1)

theorem pick_iff {xs ys : List α} {k : Nat} :
    ys ∈ pick xs k ↔ ys.Sublist xs ∧ ys.length = k := by
  induction xs generalizing ys k with
  | nil => cases k <;> cases ys <;> simp [pick]
  | cons x xs ih =>
    cases k with
    | zero => cases ys <;> simp [pick]
    | succ k =>
      rw [pick, List.mem_append, List.mem_map, List.sublist_cons_iff]
      constructor
      · rintro (⟨ts,ht,rfl⟩ | h)
        · obtain ⟨sub,len⟩ := ih.mp ht
          exact ⟨.inr ⟨_,rfl,sub⟩,by simp [len]⟩
        · exact ⟨.inl (ih.mp h).1,(ih.mp h).2⟩
      · rintro ⟨h,e⟩
        rcases h with sub | ⟨ts,rfl,sub⟩
        · exact .inr (ih.mpr ⟨sub,e⟩)
        · exact .inl ⟨_,ih.mpr ⟨sub,by simpa using e⟩,rfl⟩

/-- Read an ordered subset back from its membership answers. -/
theorem recover [DecidableEq α] {xs ys : List α}
    (unique : xs.Nodup) (sub : ys.Sublist xs) :
    xs.filter (fun x => decide (x ∈ ys)) = ys := by
  induction xs generalizing ys with
  | nil => simp_all
  | cons x xs ih =>
    obtain ⟨fresh,tail⟩ := List.nodup_cons.mp unique
    rcases List.sublist_cons_iff.mp sub with less | ⟨ts,rfl,less⟩
    · have absent : x ∉ ys := fun m => fresh (less.subset m)
      simp [absent,ih tail less]
    · have eq : xs.filter (fun a => decide (a ∈ x :: ts)) =
          xs.filter (fun a => decide (a ∈ ts)) := by
        apply List.filter_congr
        intro a ha
        have ne : a ≠ x := by rintro rfl; contradiction
        simp [ne]
      rw [List.filter_cons,eq,ih tail less]
      simp

inductive Shape where
  | one | optional | exactly (n : Nat) | any
  deriving Repr, DecidableEq

def Shape.sizes (s : Shape) (n : Nat) : List Nat :=
  match s with
  | .one => [1]
  | .optional => [0,1]
  | .exactly k => [k]
  | .any => List.range (n+1)

def choices (s : Shape) (xs : List α) :=
  (s.sizes xs.length).flatMap (pick xs)

/-- The same alternatives as filtering a candidate list by arbitrary
    membership answers and requiring the allowed number of positive answers. -/
theorem choices_iff [DecidableEq α] {s : Shape} {xs ys : List α} (h : xs.Nodup) :
    ys ∈ choices s xs ↔
      ∃ answers : α → Bool, ys = xs.filter answers ∧
         (xs.filter answers).length ∈ s.sizes xs.length := by
  rw [choices, List.mem_flatMap]
  constructor
  · rintro ⟨n,hn,m⟩
    obtain ⟨sub,rfl⟩ := pick_iff.mp m
    exact ⟨_,(recover h sub).symm,by rw [recover h sub]; exact hn⟩
  · rintro ⟨f,rfl,count⟩
    exact ⟨_,count,pick_iff.mpr ⟨List.filter_sublist,rfl⟩⟩

structure Field where
  name : String
  role : String
  relation : String
  fixed : Names
  shape : Shape
  people : Names
  deriving Repr, DecidableEq

def Shape.text : Shape → String
  | .one => "one"
  | .optional => "at most one"
  | .exactly n => "exactly " ++ toString n
  | .any => "any subset"

def Field.text (f : Field) :=
  "Field " ++ quote f.name ++ " fills " ++ quote f.role ++ " in " ++ quote f.relation ++
    (if f.fixed.isEmpty then "" else " fixing " ++ namesText f.fixed) ++
    "\n  choose " ++ f.shape.text ++ " of " ++ namesText f.people

private def shape? (s : String) : Option Shape := do
  match s with
  | "one" => return .one
  | "at most one" => return .optional
  | "any subset" => return .any
  | _ => return .exactly (← (s.dropPrefix "exactly ").toString.toNat?)

def field? (head choice : String) : Option Field := do
  let ["Field ",n," fills ",role," in ",rel] := (head.splitOn "\"").take 6 | none
  guard ([n,role,rel].all validName)
  let pre := "Field " ++ quote n ++ " fills " ++ quote role ++ " in " ++ quote rel
  let fixed ← if pre == head then some [] else names? (head.dropPrefix (pre ++ " fixing ")).toString
  let mode := (choice.splitOn "\"").headD ""
  let k ← shape? (((mode.dropPrefix "  choose ").dropSuffix " of ").toString)
  let xs ← names? (choice.dropPrefix mode).toString
  let f : Field := ⟨n,role,rel,fixed,k,xs⟩
  guard (f.text == head ++ "\n" ++ choice)
  return f

/-- Keep the original base as text so the document also preserves the
    framing of the ordinary, fixed record. -/
structure File where
  base : String
  fields : List Field
  deriving Repr, DecidableEq

def File.text (s : File) := String.intercalate "\n" (s.base :: s.fields.map Field.text)

def decode (s : String) : Except String File := do
  let lines := s.splitOn "\n"
  let pre := lines.takeWhile fun line => !line.startsWith "Field "
  let rest := lines.drop pre.length
  if pre.isEmpty || rest.length % 2 != 0 then throw "need a base and field pairs"
  discard <| readRecord (String.intercalate "\n" pre)
  let mut fs := #[]
  for i in [0:rest.length / 2] do
    let x ← needSome s!"bad field {i+1}" (field? (rest[2*i]?.getD "") (rest[2*i+1]?.getD ""))
    fs := fs.push x
  return ⟨String.intercalate "\n" pre,fs.toList⟩

structure Published where
  file : File
  recovery : decode file.text = .ok file

def load (s : String) : Except String Published := do
  let file ← decode (s.dropSuffix "\n").toString
  match h : decode file.text with
  | .error msg => throw msg
  | .ok other =>
    if e : other = file then return ⟨file,by rw [e] at h; exact h⟩
    else throw "field round trip failed"

theorem injective {x y : Published} (h : x.file.text = y.file.text) : x.file = y.file := by
  have eq := x.recovery
  rw [h, y.recovery] at eq
  exact (Except.ok.inj eq).symm

def column (p : Program) (f : Field) : Except String (List (String × Atom)) := do
  let some a := p.inputs.find? (·.name == f.relation) | throw s!"unknown relation {f.relation}"
  unless a.args.count f.role == 1 && a.args.length == f.fixed.length + 1 do
    throw s!"{f.name} needs a unique role and values for all remaining slots"
  let i := a.args.idxOf f.role
  unless !f.people.isEmpty && unique f.people do throw s!"invalid candidates for {f.name}"
  return f.people.map fun x => (x,⟨a.name,f.fixed.take i ++ [x] ++ f.fixed.drop i⟩)

structure Reading where
  selected : List (String × Names)
  facts : List (Atom × Bool)
  deriving Repr, DecidableEq

private def expand (f : Field) (col : List (String × Atom)) (xs : List Reading) :
    Except String (List Reading) := do
  if f.people.length > 16 then throw "demo limit of 16 candidates per field"
  let options := choices f.shape f.people
  if options.isEmpty then throw s!"no alternatives for {f.name}"
  if options.length * xs.length > 512 then throw "demo limit of 512 records"
  return xs.flatMap fun r => options.map fun vs =>
    ⟨r.selected ++ [(f.name,vs)],r.facts ++ col.map (fun (x,a) => (a,vs.contains x))⟩

def compile (p : Program) (file : File) : Except String (Record × List Reading) := do
  let r ← readRecord file.base
  unless r.disputed.isEmpty && r.limits.isEmpty do throw "only fixed entries before fields"
  unless unique (file.fields.map Field.name) do throw "duplicate field"
  let mut rs := [Reading.mk [] []]
  for f in file.fields do
    rs ← expand f (← column p f) rs
  let x :: _ := rs | throw "empty file"
  -- Every expansion writes the same atom keys. Check the entire key set
  -- against the domains and fixed facts before using any Boolean values.
  ({r with fixed := r.fixed ++ x.facts} : Record).check p
  return (r,rs)

structure Case where
  evidence : Reading
  hits : List Hit
  deriving Repr, DecidableEq

def Case.outcomes (x : Case) := (x.hits.map Hit.conclusion).eraseDups

def evaluate (doc : Document policy) (file : File) : Except String (List Case) := do
  let (r,options) ← compile doc.body file
  options.mapM fun x => do
    let concrete := {r with fixed := r.fixed ++ x.facts}
    return ⟨x,← run doc r.frame (concrete.lookup [])⟩

def selectedText (x : Reading) :=
  String.intercalate " / " (x.selected.map fun (key,vs) =>
    quote key ++ " = " ++ if vs.isEmpty then "none" else namesText vs)

end Law.Fields
