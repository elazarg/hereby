import Law.Continuations
import Law.Alternatives

/-! An action interface over previously checked relational records. All
    conditions see the old file. Updates in one clause are simultaneous. -/
namespace Law.Office
open Law.Rel Law.Draft Law.Continuations

inductive ShowMode where
  | present | count | tuples | grounds
  deriving DecidableEq, Repr

def ShowMode.word : ShowMode → String
  | .present => "presence"
  | .count => "count"
  | .tuples => "tuples"
  | .grounds => "grounds"

structure Output where
  mode : ShowMode
  name : String
  deriving DecidableEq, Repr

inductive Condition where
  | bit (key : String) (yes : Bool)
  | result (x : Atom) (yes : Bool)
  deriving DecidableEq, Repr

structure Clause where
  action : String
  tests : List Condition
  updates : Answers
  reply : String
  deriving DecidableEq, Repr

structure Office where
  outputs : List Output
  clauses : List Clause
  deriving DecidableEq, Repr

def Output.text (o : Output) := "Show " ++ o.mode.word ++ " of " ++ quote o.name
def sign (b : Bool) := if b then "yes" else "no"

def Condition.text : Condition → String
  | .bit k b => "  when " ++ quote k ++ " is " ++ sign b
  | .result a b => (if b then "  when supported " else "  when unsupported ") ++ a.text

def Clause.text (c : Clause) := String.intercalate "\n" <|
  ["On " ++ quote c.action] ++ c.tests.map Condition.text ++
  (c.updates.map fun (k,b) => "  set " ++ quote k ++ " to " ++ sign b) ++
  ["  reply " ++ quote c.reply]

def Office.text (p : Office) :=
  String.intercalate "\n" (p.outputs.map Output.text ++ p.clauses.map Clause.text)

def parse (s : String) : Except String Office := do
  let mut p : Office := ⟨[],[]⟩
  let mut cur : Option Clause := none
  for line in s.splitOn "\n" do
    let bad := "bad office line — " ++ line
    match cur with
    | none =>
      match line.splitOn "\"" with
      | ["On ",a,""] =>
        if !validName a then throw bad
        cur := some ⟨a,[],[],""⟩
      | [pre,name,""] =>
        let some kind := [ShowMode.present,.count,.tuples,.grounds].find?
          (fun x => pre == "Show " ++ x.word ++ " of ") | throw bad
        p := {p with outputs := p.outputs ++ [⟨kind,name⟩]}
      | _ => throw bad
    | some c =>
      match line.splitOn "\"" with
      | ["  when ",key,v] =>
        cur := some {c with tests := c.tests ++ [.bit key (v == " is yes")]}
      | ["  set ",key,v] =>
        cur := some {c with updates := c.updates ++ [(key,v == " to yes")]}
      | ["  reply ",r,""] =>
        if !validName r then throw bad
        p := {p with clauses := p.clauses ++ [{c with reply := r}]}
        cur := none
      | _ =>
        let ok := line.startsWith "  when supported "
        let pre := if ok then "  when supported " else "  when unsupported "
        let a ← needSome bad (atom? (line.dropPrefix pre).toString)
        cur := some {c with tests := c.tests ++ [.result a ok]}
  if cur.isSome || p.text != s then throw "expected complete clauses in canonical order"
  return p

def Office.validate (p : Office) (d : Document .roles) (r : Record) : Except String Unit := do
  if p.outputs.isEmpty || !unique (p.outputs.map Output.name) then throw "missing or duplicate output"
  for o in p.outputs do
    if !d.body.outputs.any (·.name == o.name) then throw s!"unknown output {o.name}"
  for c in p.clauses do
    unless unique (c.updates.map Prod.fst) do throw "duplicate assignment"
    for (k,_) in c.updates do unless r.labels.contains k do throw s!"unknown slot {k}"
    for t in c.tests do
      match t with
      | .bit k _ => unless r.labels.contains k do throw s!"unknown test {k}"
      | .result a _ =>
        let some sig := d.body.outputs.find? (·.name == a.name) | throw "unknown legal result"
        unless sig.args.length == a.args.length do throw "wrong arity"
        for (role,val) in sig.args.zip a.args do
          let dom ← d.body.domain role
          unless ((r.frame.domains.lookup dom).getD []).contains val do throw "value outside domain"

def Output.report (o : Output) (r : Row) : View :=
  let hs := r.hits.filter (·.conclusion.name == o.name)
  let tuples := (hs.map (·.conclusion.text)).eraseDups.mergeSort
  match o.mode with
  | .present => [quote o.name ++ " supported " ++ sign (!hs.isEmpty)]
  | .count => [quote o.name ++ " count " ++ toString tuples.length]
  | .tuples => tuples
  | .grounds => (hs.map fun h => h.conclusion.text ++ " under " ++ quote h.label).eraseDups.mergeSort

def Condition.holds (r : Row) : Condition → Bool
  | .bit k b => r.answers.lookup k == some b
  | .result a b => r.outcomes.contains a == b

def applyWrites (xs updates : Answers) :=
  xs.map fun (key,b) => (key,(updates.lookup key).getD b)

def display (xs : Answers) :=
  String.intercalate ", " (xs.map fun (k,b) => quote k ++ " " ++ sign b)

def Office.compile (p : Office) (rows : List Row) : Except String Machine := do
  let menu := (p.clauses.map Clause.action).eraseDups
  let variants := rows.map Row.answers
  let ns ← rows.zipIdx.mapM fun (r,i) => do
    let edges ← menu.mapM fun a => do
      let choices := p.clauses.filter fun c => c.action == a && c.tests.all (Condition.holds r)
      match choices with
      | [] => return Edge.mk none i
      | [c] =>
        let modified := applyWrites r.answers c.updates
        let j := variants.idxOf modified
        if j >= rows.length then throw s!"{a} breaks the file constraints at {display r.answers}"
        return Edge.mk (some c.reply) j
      | _ => throw s!"{a} has overlapping clauses at {display r.answers}"
    return Node.mk (p.outputs.flatMap (·.report r)) edges
  return ⟨menu,ns⟩

structure Study where
  doc : Office
  recovery : parse doc.text = .ok doc
  rows : List Row
  machine : Machine

theorem injective {a b : Study} (h : a.doc.text = b.doc.text) : a.doc = b.doc := by
  have e := a.recovery
  rw [h,b.recovery] at e
  exact (Except.ok.inj e).symm

def load (rules record text : String) : Except String Study := do
  let d ← Law.Rel.load rules
  let r ← readRecord record
  let rows ← evaluate d r
  let p ← parse (text.dropSuffix "\n").toString
  p.validate d r
  let m ← p.compile rows
  match h : parse p.text with
  | .error err => throw err
  | .ok q =>
    if eq : q = p then return ⟨p,by rw [eq] at h; exact h,rows,m⟩
    else throw "recovery failed"

end Law.Office
