import Exchange
import Law

/-! Reconstruct typed, ungrounded roles and clauses. Build one model
    per book. Only after building it, compare each recorded world. -/
open Law

private def sortOf (x : Exchange.Example) (role : String) : Except String String := do
  let some s := x.roles.lookup role | throw s!"unknown role {role}"
  return s

private def roles (x : Exchange.Example) (ks : List String) : Except String Binding :=
  ks.mapM fun k => do pure (k,← sortOf x k)

private def cmp : String → Except String Comparison
  | "<" => pure .lt
  | ">" => pure .gt
  | "<=" => pure .le
  | ">=" => pure .ge
  | "=" => pure .eq
  | op => throw s!"unknown operator {op}"

private def call (a : Exchange.Cell) := Formula.call ⟨a.1,a.2.map Term.role⟩

private def reverseCmp : Comparison → Comparison
  | .lt => .gt
  | .gt => .lt
  | .le => .ge
  | .ge => .le
  | .eq => .eq

-- Aggregate columns in v1 shadow surrounding roles. Use fresh binders.
private def col (k : String) := "$column-" ++ k

private def rename (a : Exchange.Cell) (ks : List String) : Exchange.Cell :=
  (a.1,a.2.map fun r => if ks.contains r then col r else r)

private def test (x : Exchange.Example) : Exchange.Test → Except String Formula
  | .ask pos a => pure (if pos then call a else .neg (call a))
  | .count op n k a => return .count (← cmp op) (.value (toString n)) (col k) (← sortOf x k) (call (rename a [k]))
  | .total op targets w k a => do
    -- The old surface puts the threshold on the left of the comparison.
    let comparison := reverseCmp (← cmp op)
    let cases ← targets.mapM fun (env,n) => do
      let body := Formula.sum comparison (.value (toString n)) (col k) (← sortOf x k) (col w) (← sortOf x w) (call (rename a [k,w]))
      return env.foldr (fun (r,v) t => .and (.equal (.role r) (.value v)) t) body
    let h :: t := cases | throw "empty target list"
    return t.foldl Formula.or h

private def book (x : Exchange.Example) : Except String Book := do
  let inputs ← x.inputs.mapM fun (name,ks) => do
    return Input.mk name (← ks.mapM (sortOf x)) true
  let relations ← x.outputs.mapM fun head => do
    let clauses ← (x.rules.filter (·.head.1 == head.1)).mapM fun c => do
      unless c.head == head do throw s!"renamed head in {c.label}"
      let ws := c.roles.filter (!head.2.contains ·)
      let h :: t ← c.tests.mapM (test x) | throw s!"empty rule {c.label}"
      return Clause.mk c.label (← roles x ws) (t.foldl Formula.and h)
    return Relation.mk head.1 (← roles x head.2) clauses none
  -- Shared facts are constants. Each varying cell receives one parameter.
  let rows := x.rows.map (fun r => Std.HashSet.ofList r.facts)
  let evidence := (Std.HashSet.ofList (x.rows.flatMap (·.facts))).toList.map fun a =>
    let v := if rows.all (·.contains a) then Expr.lit true
             else Expr.var (Parameter.finding (Lean.toJson a).compress)
    (Atom.mk a.1 a.2,v)
  return ⟨x.domains,inputs,relations,evidence⟩

private def expected (hit : Exchange.Hit) (x : Exchange.Example) : Except String Ground := do
  let (label,(name,args),env) := hit
  let some head := x.outputs.lookup name | throw s!"unknown output {name}"
  let ws := env.filter fun (k,_) => !head.contains k
  return ⟨label,⟨name,args⟩,ws⟩

private def check (x : Exchange.Example) : Except String (Nat × Nat × Nat) := do
  let m ← (← book x).build
  let mut hits := 0
  for (row,i) in x.rows.zipIdx do
    let facts := Std.HashSet.ofList (row.facts.map fun a => (Lean.toJson a).compress)
    let w := fun (p : Parameter) => match p with
      | .finding n => facts.contains n
      | .provision _ => true
      | .provider .. => false
    let actual := m.run w
    let want ← row.expected.mapM (expected · x)
    let set := Std.HashSet.ofList want
    let heads := Std.HashSet.ofList (want.map (·.head))
    for a in m.outputs do
      unless actual (.cell a) == heads.contains a do throw s!"reading {i+1}, tuple {a}"
    for g in m.grounds do
      unless actual (.ground g) == set.contains g do throw s!"reading {i+1}, ground {repr g}"
    unless want.length == (m.grounds.filter (fun g => set.contains g)).length do
      throw s!"reading {i+1}, missing or duplicate application"
    hits := hits + want.length
  return (m.outputs.length * x.rows.length, m.grounds.length * x.rows.length, hits)

private def load (src : String) := (Text.read src).bind Book.build

private def probe (market mandate : Model) (filing : String) : Exchange.Probe → Except String Unit
  | .market d s effective retainD retainS => do
    let w := fun p => match p with
      | .finding "d" => d
      | .finding "s" => s
      | _ => false
    let all := fun a => market.ask a {hide := ["pass"]}
    let covered := (← all ⟨"covered",[]⟩).eval w
    unless covered == effective do throw s!"market notice {d}, {s}"
    for (g,retained) in [("D",retainD),("S",retainS)] do
      let common := (← all ⟨"eligible",[g]⟩).eval w
      unless (covered && common) == retained do throw s!"retention {g}"
  | .mandate day restored labels missing => do
    let a : Atom := ⟨"review",[day]⟩
    let w := fun p => p == .finding "reinstated" && restored
    let q ← mandate.ask a
    -- The new book is specialized to the one mandate in this record.
    let keys := q.reads.filterMap fun p => match p with
      | .provider k _ => some (k.name,"order 31" :: k.args)
      | _ => none
    unless keys.eraseDups == missing do throw s!"{day} depends on {keys}, expected {missing}"
    let why ← mandate.why a
    let established := why.filterMap fun (g,cond) =>
      if cond.eval w && !cond.reads.any (fun p => p matches .provider ..) then some g.label else none
    unless established == labels do throw s!"{day} has grounds {established}, expected {labels}"
  | .filing day arrival due budget wins cases => do
    let change := fun (k v : String) (s : String) =>
      s.replace ("yes " ++ k ++ "(tomorrow)") ("yes " ++ k ++ "(" ++ v ++ ")")
    let m ← load (filing.replace "yes available(2)" s!"yes available({budget})"
      |> change "decision" day |> change "arrival" arrival |> change "deadline" due)
    let problem ← Choice.prepare m "feasible" ["visible"]
    unless problem.cases.length == 2 && cases.length == 2 do throw "expected two cases"
    for (holder,signal,choices) in cases do
      let some c := problem.cases.find? fun r =>
        r.facts.contains (.finding "CyReleased") == (holder == "Cy") | throw "no matching filing"
      unless c.reports.filterMap (·.args.head?) == signal do throw "filing observation"
      for (name,sent) in [("neither",[]),("Cy",["Cy"]),("Di",["Di"]),("both",["Cy","Di"])] do
        unless c.good.contains ⟨"feasible",[name]⟩ == choices.contains sent do
          throw s!"{day} {arrival} {due} {budget} — {holder}, {name}"
    unless (problem.plan.all (!·.actions.isEmpty)) == wins do throw "filing policy"

private def focused (line : String) : IO Unit := do
  let .ok probes := (Lean.Json.parse line).bind (Lean.fromJson? (α := List Exchange.Probe))
    | throw (IO.userError "invalid probe data")
  unless probes.length == 56 do throw (IO.userError "incomplete probes")
  let .ok market := load (← IO.FS.readFile "books/market.law") | throw (IO.userError "market")
  let .ok mandate := load (← IO.FS.readFile "books/mandate.law") | throw (IO.userError "mandate")
  let filing ← IO.FS.readFile "books/filing.law"
  for x in probes do
    if let .error e := probe market mandate filing x then throw (IO.userError e)
  IO.println "4 market notices · 4 mandate readings · 48 filing policies and 384 bundles"

def main : IO Unit := do
  let stdin ← IO.getStdin
  focused (← stdin.getLine)
  let mut counts := (0,0,0,0,0)
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    let .ok x := (Lean.Json.parse line).bind (Lean.fromJson? (α := Exchange.Example))
      | throw (IO.userError "invalid exchange record")
    match check x with
    | .error e => throw (IO.userError s!"{x.file} — {e}")
    | .ok (n,g,h) =>
      let (b,w,t,a,k) := counts
      counts := (b+1,w+x.rows.length,t+n,a+g,k+h)
  let (b,w,t,a,k) := counts
  unless b == 121 && w == 791 do throw (IO.userError "incomplete v1 corpus")
  IO.println s!"{b} books · {w} readings · {t} tuples · {a} applications · {k} positive grounds"
