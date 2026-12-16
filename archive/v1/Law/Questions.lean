import Law.Fields

/-! Which observations suffice to resolve a question? A strategy has to give
    the right answer on every remaining record. The next query may depend on
    previous answers. Queries are deterministic and have unit cost. -/
namespace Law.Questions

structure Problem (W Q A : Type) where
  menu : List Q
  ask : Q → W → A
  agree : W → W → Bool

variable {W Q A : Type} [DecidableEq A]
namespace Problem

def replies (p : Problem W Q A) (rs : List W) (q : Q) :=
  (rs.map (p.ask q)).eraseDups

def branch (p : Problem W Q A) (rs : List W) (q : Q) (a : A) :=
  rs.filter (fun x => decide (p.ask q x = a))

def settled (p : Problem W Q A) (rs : List W) :=
  rs.all fun x => rs.all (p.agree x)

/-- Strategy specification. At any node one may stop with a common answer,
    or ask a permitted question and solve every reachable child. -/
inductive Solvable (p : Problem W Q A) : Nat → List W → Prop
  | stop {fuel rs} (common : ∀ x ∈ rs, ∀ y ∈ rs, p.agree x y = true) :
      Solvable p fuel rs
  | ask {fuel rs} (q : Q) (permitted : q ∈ p.menu)
      (next : ∀ a ∈ p.replies rs q, Solvable p fuel (p.branch rs q a)) :
      Solvable p (fuel+1) rs

def within (p : Problem W Q A) : Nat → List W → Bool
  | 0, rs => p.settled rs
  | n+1, rs =>
    p.settled rs || p.menu.any fun q =>
      let replies := p.replies rs q
      replies.all (fun a => within p n (p.branch rs q a))

theorem exact (p : Problem W Q A) (n : Nat) (rs : List W) :
    p.within n rs = true ↔ p.Solvable n rs := by
  induction n generalizing rs with
  | zero =>
    simp only [within,settled,List.all_eq_true]
    exact ⟨Solvable.stop, fun h => by cases h with | stop e => exact e⟩
  | succ n ih =>
    simp only [within,settled,Bool.or_eq_true,List.all_eq_true,List.any_eq_true,ih]
    constructor
    · rintro (h | ⟨q,mem,h⟩)
      · exact .stop h
      · exact .ask q mem h
    · intro h
      cases h with
      | stop common => exact .inl common
      | ask q mem next => exact .inr ⟨q,mem,next⟩

structure Optimum (p : Problem W Q A) (rs : List W) where
  cost : Nat
  possible : p.Solvable cost rs
  lower : ∀ k < cost, ¬p.Solvable k rs

def certify (p : Problem W Q A) (rs : List W) (n : Nat) : Option (Optimum p rs) :=
  if h : p.within n rs = true ∧
      (List.range n).all (fun k => !p.within k rs) = true then
    some ⟨n,(p.exact n _).mp h.1,by
      intro k small sol
      have fails := List.all_eq_true.mp h.2 k (List.mem_range.mpr small)
      simp [(p.exact k _).mpr sol] at fails⟩
  else none

/-- We never need to ask the same deterministic question twice on a path. -/
def minimum (p : Problem W Q A) (rs : List W) : Option (Optimum p rs) := do
  let n ← (List.range (p.menu.length+1)).find? (fun k => p.within k rs)
  p.certify rs n

def starts (p : Problem W Q A) (rs : List W) (cost : Nat) : List Q :=
  if cost == 0 then [] else
  p.menu.filter fun q => (p.replies rs q).all fun a => p.within (cost-1) (p.branch rs q a)

end Problem

open Law.Rel Law.Fields Law.Draft

inductive Question where
  | field (key : String)
  | member (key candidate : String)
  deriving DecidableEq, Repr

def Question.text : Question → String
  | .field k => "read " ++ quote k
  | .member k x => "is " ++ quote x ++ " in " ++ quote k ++ "?"

def query (q : Question) (c : Case) : Names :=
  match q with
  | .field k => (c.evidence.selected.lookup k).getD []
  | .member k x => if ((c.evidence.selected.lookup k).getD []).contains x then [x] else []

def menu (fs : List Field) (individual : Bool) :=
  if individual then fs.flatMap fun f => f.people.map (Question.member f.name)
  else fs.map (fun f => Question.field f.name)

def sameSet [DecidableEq α] (xs ys : List α) :=
  xs.all (ys.contains ·) && ys.all (xs.contains ·)

/-- Compare the projection onto one result relation. The third projection
    retains the provision attached to each tuple but forgets bindings. -/
inductive Target where
  | existsResult | tuples | grounds
  deriving Repr, DecidableEq

def Target.text : Target → String
  | .existsResult => "Some result"
  | .tuples => "Exact result set"
  | .grounds => "Results with rule names"

def agree (relation : String) (t : Target) (a b : Case) :=
  let proj := fun c : Case => c.hits.filter (·.conclusion.name == relation)
  let x := proj a
  let y := proj b
  match t with
  | .existsResult => x.isEmpty == y.isEmpty
  | .tuples => sameSet (x.map Hit.conclusion) (y.map Hit.conclusion)
  | .grounds =>
    sameSet (x.map fun (h : Hit) => (h.conclusion,h.label)) (y.map fun (h : Hit) => (h.conclusion,h.label))

def problem (fs : List Field) (individual : Bool) (relation : String) (t : Target) :
    Problem Case Question Names :=
  ⟨menu fs individual,query,agree relation t⟩

def costReport (p : Problem Case Question Names) (rs : List Case) : Except String String := do
  if rs.isEmpty then throw "no admissible records"
  if p.menu.length > 5 || rs.length > 32 then
    return "outside planner limit (5 questions, 32 records)"
  let some opt := p.minimum rs | throw "no certified strategy found"
  let qs := p.starts rs opt.cost
  if opt.cost == 0 then return "0"
  return s!"{opt.cost} — first ask " ++ String.intercalate " or " (qs.map Question.text)

def describe (d : Document pol) (f : File) (rs : List Case) : Except String String := do
  let mut lines := [s!"{rs.length} admissible records"]
  for out in d.body.outputs do
    let num := (rs.filter fun c => c.outcomes.any (·.name == out.name)).length
    lines := lines ++ ["",s!"{quote out.name} in {num}/{rs.length}"]
    for t in [Target.existsResult,.tuples,.grounds] do
      lines := lines ++ ["  " ++ t.text]
      for fine in [false,true] do
        let p := problem f.fields fine out.name t
        lines := lines ++ [(if fine then "    Membership " else "    Whole field ") ++
          (← costReport p rs)]
  return String.intercalate "\n" lines

end Law.Questions
