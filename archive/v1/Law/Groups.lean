import Law.Transfer

/-! A view over checked result tuples. Count a declared role with all other
    roles fixed. A missing grouping key is an error, never implicit pooling. -/
namespace Law.Groups
open Law.Draft Law.Rel Law.Office Law.Continuations

structure Query where
  lower : Option Nat
  role : String
  relation : String
  fixed : Env
  deriving Repr, DecidableEq

def Query.text (q : Query) : String :=
  let prep := match q.lower with | none => "Count" | some n => s!"At least {n}"
  prep ++ " distinct " ++ quote q.role ++ " in " ++ quote q.relation ++
    String.join (q.fixed.map fun (k,v) => " with " ++ quote k ++ " set to " ++ quote v)

def parseLine (line : String) : Except String Query := do
  let bad := "expected a count or threshold with named bindings"
  let head :: role :: " in " :: name :: rest := line.splitOn "\"" | throw bad
  let lower ← if head == "Count distinct " then pure none else do
    let ["At","least",raw,"distinct",""] := head.splitOn " " | throw bad
    pure (some (← needSome bad raw.toNat?))
  let mut fixed := []
  let mut xs := rest
  for _ in [:rest.length / 4] do
    let " with " :: k :: " set to " :: v :: more := xs | throw bad
    fixed := fixed ++ [(k,v)]
    xs := more
  let q := Query.mk lower role name fixed
  unless q.text == line && xs == [""] do throw bad
  return q

abbrev Requests := List Query
def render (qs : Requests) := String.intercalate "\n" (qs.map Query.text)
def parse (src : String) := (src.splitOn "\n").mapM parseLine

structure Plan where
  query : Query
  columns : Names
  domain : Names
  deriving Repr, DecidableEq

def prepare (p : Program) (f : Frame) (q : Query) : Except String Plan := do
  let a ← needSome "unknown result" (p.outputs.find? (·.name == q.relation))
  unless unique a.args && a.args.contains q.role &&
    q.fixed.map Prod.fst == a.args.filter (· != q.role) do
    throw "fix every other role once, in signature order"
  for (role,x) in q.fixed do
    let d ← p.domain role
    unless ((f.domains.lookup d).getD []).contains x do throw s!"value outside {d}"
  let d ← p.domain q.role
  let values ← needSome "missing domain" (f.domains.lookup d)
  unless unique values do throw "duplicate group member"
  return ⟨q,a.args,values⟩

def Plan.target (g : Plan) (x : String) : Atom :=
  ⟨g.query.relation,g.columns.map fun k =>
    if k == g.query.role then x else (g.query.fixed.lookup k).getD ""⟩

def Plan.members (g : Plan) (hits : List Hit) :=
  g.domain.filter fun x => hits.any (fun h => h.conclusion == g.target x)

theorem member_iff {g : Plan} {hits : List Hit} {x : String} :
    x ∈ g.members hits ↔ x ∈ g.domain ∧ ∃ h ∈ hits, h.conclusion = g.target x := by
  simp [Plan.members]

theorem no_double_count (g : Plan) (h : g.domain.Nodup) (hits : List Hit) :
    (g.members hits).Nodup := h.filter _

def Plan.report (g : Plan) (hits : List Hit) : String :=
  let n := (g.members hits).length
  g.query.text ++ " — " ++ match g.query.lower with
    | none => toString n
    | some k => sign (decide (k ≤ n))

structure Study where
  office : Law.Office.Study
  requests : Requests
  recovers : parse (render requests) = .ok requests
  plans : List Plan
  machine : Machine

theorem injective {a b : Study} (h : render a.requests = render b.requests) :
    a.requests = b.requests := by
  have e := a.recovers
  rw [h,b.recovers] at e
  exact (Except.ok.inj e).symm

/-- Replace only the visible report. All edges, including refusal, remain. -/
def load (rules record office view : String) : Except String Study := do
  let d ← Law.Office.load rules record office
  let p ← Law.Rel.load rules
  let r ← readRecord record
  let qs ← parse (view.dropSuffix "\n").toString
  unless !qs.isEmpty && unique (qs.map Query.text) do throw "missing or repeated query"
  let gs ← qs.mapM (prepare p.body r.frame)
  let nodes := (d.machine.nodes.zip d.rows).map fun (n,row) =>
    {n with report := gs.map (·.report row.hits)}
  match h : parse (render qs) with
  | .error msg => throw msg
  | .ok back =>
    if e : back = qs then return ⟨d,qs,by rw [e] at h; exact h,gs,{d.machine with nodes}⟩
    else throw "view recovery failed"

end Law.Groups
