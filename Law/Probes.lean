import Law.Questions
import Law.Earliest

/-! Query a reader about small records to distinguish possible translations.
    Every draft is printed, loaded and evaluated through the earlier language. -/
namespace Law.Probes
open Law.Rel Law.Questions

structure Example where
  tal : Bool
  noa : Bool
  times : List Nat
  deriving Repr

def examples := [ (true,false),(false,true),(true,true) ].flatMap (fun (t,n) =>
  [[4],[3],[2,4]].map (Example.mk t n)) ++ [Example.mk false false [4]]

def Example.record (x : Example) : String :=
  let ids := x.times.zipIdx.map (fun (_,i) => "receipt " ++ toString (i+1))
  String.intercalate "\n" <|
    ["Domain \"notices\" contains \"W\"","Domain \"receipts\" contains " ++ namesText ids,
     "At 3 in \"notices\" place \"W\""] ++
    (ids.zip x.times).map (fun (r,t) => s!"At {t} in \"receipts\" place \"{r}\"") ++
    ["Complete \"Tal received the withdrawal\"","Complete \"Noa received the withdrawal\"",
     "Complete \"receipt of the separate letter\""] ++
    (if x.tal then ["Yes \"Tal received the withdrawal\" for \"W\""] else []) ++
    (if x.noa then ["Yes \"Noa received the withdrawal\" for \"W\""] else []) ++
    ids.map fun r => "Yes \"receipt of the separate letter\" for \"W\", \"" ++ r ++ "\""

structure Draft where
  who : String
  strict : Bool
  every : Bool
  deriving Repr, DecidableEq

def Draft.key (m : Draft) : String :=
  String.intercalate " " [m.who,if m.strict then "strict" else "inclusive",
    if m.every then "all" else "some"]

def variations (who : String) :=
  [true,false].flatMap fun s => [true,false].map (Draft.mk who s)

def initial := ["Tal","Noa"].flatMap variations

def subject := "withdrawal"
def event := "receipt"
def placed : Atom := ⟨"receipt of the separate letter",[subject,event]⟩
def succeeds : Atom := ⟨"withdrawal succeeds",[subject]⟩
def receives (x : String) : Atom := ⟨x ++ " received the withdrawal",[subject]⟩

def spec (m : Draft) (clauses : List Names) : Law.Earliest.Spec :=
  let filters := if m.every then [Law.Rel.Selection.mk placed.name event [subject]] else []
  let rules := clauses.zipIdx.map fun (group,i) =>
    Law.Rel.Rule.mk ("Condition " ++ toString (i+1))
      (group.map (fun x => Guard.ask true (receives x)) ++
        [.ask true placed,.before m.strict subject event]) succeeds
  ⟨filters,⟨[(subject,"notices"),(event,"receipts")],
    [receives "Tal",receives "Noa",placed],[succeeds],rules,[],none⟩⟩

structure Translation where
  draft : Draft
  body : String
  answers : List Bool

def evaluate (m : Draft) (clauses : List Names) : Except String Translation := do
  let text := (spec m clauses).render
  let d ← Law.Earliest.load text
  let ans ← examples.mapM fun x => do
    let [r] ← Law.Earliest.evaluate d (← readRecord x.record) | throw "ambiguous probe"
    return anyFor succeeds.name r
  return ⟨m,text,ans⟩

def table (ts : List Translation) (qs : List Nat) :=
  (ts.map fun t => qs.map (fun i => t.answers[i]?.getD false)).eraseDups.length

def choose : List Nat → List (List Nat)
  | [] => [[]]
  | x :: xs => let v := choose xs; v ++ v.map (x :: ·)

def static (ts : List Translation) (qs : List Nat) (k : Nat) : Nat :=
  (((choose qs).filter (·.length == k)).map (table ts)).foldl max 0

def problem (qs : List Nat) : Problem Translation Nat Bool :=
  ⟨qs,fun i t => t.answers[i]?.getD false,fun a b => a.draft == b.draft⟩

def vector (answers : List Bool) := String.join (answers.map fun b => if b then "Y" else "N")

def publish (x : Translation) := x.draft.key ++ "\t" ++ vector x.answers ++ "\n" ++ x.body
end Law.Probes
