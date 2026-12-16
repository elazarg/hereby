import Law.Relations
import Law.Support

/-! One positive inductive definition at a time. Check a recursive call as an
    ordinary typed input, but discharge it by finite support, never by evidence.
    A later layer sees only the completed relation. -/
namespace Law.Induction
open Law.Rel Law.Support

abbrev Instance := Ground Atom Hit

/-- Fire each supported ground once, premises before dependants. Different
    witnesses for the same tuple remain visible, even around cycles. -/
def close (rules : List Instance) := (derive rules).reverse.map Ground.source

theorem hit_iff (rules : List Instance) (h : Hit) :
    h ∈ close rules ↔ ∃ r ∈ rules, r.source = h ∧ ∀ x ∈ r.needs, Supported rules x := by
  simp only [close, List.mem_map, List.mem_reverse, exact_ground]
  grind

/-- A private name lets the normal document checker verify roles and binding
    scope. The program's output retains its original name throughout. -/
structure Step (policy : Policy) where
  doc : Document policy
  premise : String
  result : String

def calls (name : String) (r : Rel.Rule) : List (Bool × Atom) :=
  r.tests.filterMap fun
    | .ask sign a => if a.name == name then some (sign,a) else none
    | _ => none

def premiseName (p : Program) (out : Atom) : Except String String := do
  let needs := p.rules.map (calls out.name)
  unless needs.any List.isEmpty do throw ("need a nonrecursive base clause for " ++ out.name)
  for (r,cs) in p.rules.zip needs do
    if cs.any (!·.1) then throw ("negative self-reference under " ++ r.label)
    if cs.length > 1 then throw ("multiple recursive calls under " ++ r.label)
  let used := (p.inputs ++ p.outputs).map Atom.name ++ p.rules.flatMap fun r =>
    r.tests.filterMap fun g => g.read?.map (·.2.name)
  let some key := (List.range (used.length+1)).map (fun i => s!"induction {i}") |>.find? (!used.contains ·)
    | throw "cannot allocate an induction premise"
  return key

def check (policy : Policy) (p : Program) (out : Atom) : Except String (Step policy) := do
  let key ← premiseName p out
  let rename := fun (r : Rel.Rule) => {r with tests := r.tests.map fun
    | .ask b a => .ask b (if a.name == out.name then {a with name := key} else a)
    | g => g}
  let doc ← publish policy {p with inputs := p.inputs ++ [{out with name := key}],
                                    rules := p.rules.map rename}
  return ⟨doc,key,out.name⟩

/-- Enumerate candidates with all external guards checked eagerly, including
    missing evidence in unreachable branches. The recursive test is deferred
    as a ground premise with the *actual* arguments of this very binding. -/
def Step.instancesWith (s : Step policy) (assign : Assignments) (frame : Frame) (base : Lookup) :
    Except String (List Instance) := do
  let candidates ← Rel.runDeferring (some s.premise) assign s.doc frame base
  let premises := s.doc.body.rules.map fun r => (r.label, calls s.premise r)
  candidates.mapM fun h => do
    let some cs := premises.lookup h.label | throw ("missing rule " ++ h.label)
    let needs ← cs.mapM fun (_,a) => ground h.binding {a with name := s.result}
    return ⟨h,needs,h.conclusion⟩

def Step.instances (s : Step policy) (frame : Frame) (base : Lookup) :=
  s.instancesWith Rel.bind frame base

end Law.Induction
