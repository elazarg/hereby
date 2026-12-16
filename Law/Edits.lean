import Law.Relations

namespace Law.Rel

/-- Change one argument occurrence, leaving the declarations unchanged. -/
private def substitutions (roles args : Names) : List Names :=
  args.zipIdx.flatMap fun (x,i) =>
    (roles.filter (· != x)).map fun y => args.set i y

private def changeTerms (roles : Names) (ts : List Summand) : List (List Summand) :=
  ts.zipIdx.flatMap fun (t,i) =>
    match t with
    | .amount .. => []
    | .role n x => (roles.filter (· != x)).map fun y => ts.set i (.role n y)

private def changeGuard (roles : Names) (g : Guard) : List Guard :=
  match g with
  | .numeric c => (changeTerms roles c.terms).map fun ts =>
    .numeric ⟨ts.take c.left.length, c.op, ts.drop c.left.length⟩
  | .aggregate m a =>
    let keys := a.args.zipIdx.flatMap fun (x,i) =>
      if m.columns.contains x then [] else
        (roles.filter (· != x)).map fun y => Guard.aggregate m {a with args := a.args.set i y}
    match m with
    | .count .. => keys
    | .total lhs op w k =>
      keys ++ (changeTerms roles lhs).map fun ts => .aggregate (.total ts op w k) a
  | _ => (substitutions roles g.args).filterMap fun xs => match g, xs with
    | .ask sign a, _ => some (.ask sign {a with args := xs})
    | .same s _ _, [x,y] => some (.same s x y)
    | .literal _ v, [x] => some (.literal x v)
    | .within n _ _, [x,y] => some (.within n x y)
    | .before s _ _, [x,y] => some (.before s x y)
    | _, _ => none

def changes (p : Program) : List (Bool × Program) :=
  let roles := p.roles.map Prod.fst
  p.rules.zipIdx.flatMap fun (r,i) =>
    let swap := fun r' => {p with rules := p.rules.set i r'}
    let guards := r.tests.zipIdx.flatMap fun (g,j) =>
      (changeGuard roles g).map fun g' =>
        (g.read?.isSome,
         swap {r with tests := r.tests.set j g'})
    let results := (substitutions roles r.result.args).map fun xs =>
      (true, swap {r with result := {r.result with args := xs}})
    guards ++ results

def tally (p : Program) (relation : Bool) : String :=
  let variants := ((changes p).filter (·.1 == relation)).map Prod.snd
  let sorts := variants.filter (fun q => (q.validate .sorts).toOption.isSome)
  let strict := variants.filter (fun q => (q.validate .roles).toOption.isSome)
  let unbound := variants.filter fun q =>
    match q.validate .sorts with
    | .error msg => msg.startsWith "unbound"
    | .ok _ => false
  s!"{variants.length} edits, {variants.length-sorts.length} rejected by sorts and binding ({unbound.length} unbound), {variants.length-strict.length} by roles and binding."

def mutations (p : Program) :=
  "Relations — " ++ tally p true ++ "\nComparisons — " ++ tally p false

end Law.Rel
