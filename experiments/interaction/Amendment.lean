import Interaction

/-! An assembly votes on text supplied with a motion. The current text
    governs the vote. Its replacement can first operate at the next vote. -/
open Law Interaction
namespace Assembly

abbrev Ballot := List String

inductive Result where
  | adopted | rejected | impossible | ambiguous
  deriving DecidableEq, Repr

instance : ToString Result where
  toString
    | .adopted => "adopted"
    | .rejected => "rejected"
    | .impossible => "no consistent announcement"
    | .ambiguous => "two consistent announcements"

structure Rule where
  text : String
  decisions : List (Ballot × Result)

/-- Compile a submitted document against the standing procedure. The
    document can supply multiple definitions, but cannot cast votes. -/
def compile (procedure : Book) (text : String) : Except String Rule := do
  let doc ← Text.read text
  unless doc.inputs.isEmpty && doc.domains.isEmpty && doc.assumptions.isEmpty &&
      doc.evidence.isEmpty do throw "submit definitions only"
  let law ← Compose.assemble [⟨.book,"procedure",procedure⟩,⟨.book,"motion",doc⟩] ["endorsement"]
  let m ← law.book.build
  let some members := procedure.domains.lookup "Member" | throw "missing membership"
  let vote := fun name => Wire.cell ⟨"aye",[name]⟩
  let outcomes := [("adopted",Result.adopted),("rejected",.rejected),
    ("impossible",.impossible),("ambiguous",.ambiguous)]
  let flag := fun name => Wire.cell ⟨name,[]⟩
  let (_,rows) ← m.enumerate (members.map vote ++ outcomes.map (flag ·.1)) fun _ read =>
    (members.filter (read ∘ vote),outcomes.filterMap fun (name,r) =>
      if read (flag name) then some r else none)
  let decisions ← rows.mapM fun (votes,rs) => do
    let [r] := rs | throw "the procedure must classify every ballot exactly once"
    return (votes,r)
  unless (decisions.map Prod.fst).Nodup && decisions.length == 2 ^ members.length do
    throw "the roll call must determine the classification"
  return ⟨text,decisions⟩

inductive Role where
  | chair | publicObserver

structure Session where
  current : Rule
  ballot : Ballot := []
  lastVote : Option Result := none

abbrev Chamber := Layer Session Role Unit (Option Result)

/-- The chair privately records the result. Only a determinate adoption
    replaces the current text in this example. -/
def sit (l : Chamber) (motion : Rule) (possible : Ballot → Bool) : Chamber :=
  l.step fun h => h.state.current.decisions.filterMap fun (votes,r) => do
    guard (possible votes)
    let law := if r == .adopted then motion else h.state.current
    let sees := fun | Role.chair => some r | .publicObserver => none
    return ⟨⟨law,votes,some r⟩,fun _ => (),sees⟩

def trial (initial motion : Rule) : Chamber × Chamber :=
  let start : Chamber := .start [{current := initial}]
  -- The first roll call leaves Cy's vote open. The second is settled.
  let first := sit start motion fun votes => votes.contains "Ada" && votes.contains "Bo"
  (first,sit first initial (· == ["Ada","Bo"]))

def check (initial motion : Rule) (expected : Result) : Except String Unit := do
  let (first,second) := trial initial motion
  let changed := fun h : first.Point => h.state.current.text == motion.text
  unless first.histories.length == 2 && (first.histories.filter changed).length == 1 do
    throw "only the unanimous vote may replace the first rule"
  for h in first.histories do
    unless changed h == h.state.ballot.contains "Cy" &&
        changed h == (h.state.lastVote == some .adopted) &&
        first.knows .chair changed h == changed h &&
        !first.knows .publicObserver changed h do throw "unexpected knowledge of the amendment"
  let results := second.histories.map (·.state.lastVote)
  unless results.length == 2 && results.contains (some .rejected) &&
      results.contains (some expected) do throw s!"unexpected second vote {repr results}"
  let restored := fun h : second.Point => h.state.current.text == initial.text
  for h in second.histories do
    let .after prior _ := h.val | throw "missing the previous sitting"
    let result := if prior.state.lastVote == some .adopted then expected else .rejected
    let active := if result == .adopted then initial else prior.state.current
    unless h.state.lastVote == some result && h.state.current.text == active.text do
      throw "the wrong text governed the second vote"
    unless second.knows .publicObserver restored h == (expected == .adopted) do
      throw "unexpected knowledge of the restored rule"
    if second.knows .publicObserver (fun t => t.state.lastVote == h.state.lastVote) h then
      throw "the observer learned the private vote"
end Assembly

def main (args : List String) : IO Unit := do
  let read := fun file => IO.FS.readFile ("experiments/interaction/assembly/" ++ file ++ ".law")
  let frame ← IO.ofExcept (Text.read (← read "procedure"))
  let parse := Assembly.compile frame
  let original ← IO.ofExcept (parse (← read "unanimity"))
  if !args.isEmpty then
    for path in args do
      let law ← IO.ofExcept (parse (← IO.FS.readFile path))
      let (_,second) := Assembly.trial original law
      IO.println s!"{path} — possible results on the restoration vote"
      for h in second.histories do
        let .after prior _ := h.val | throw (IO.userError "missing vote")
        let some result := h.state.lastVote | throw (IO.userError "missing result")
        IO.println s!"  first vote {prior.state.ballot} → restoration {result}"
    return
  for (name,result) in [("majority",Assembly.Result.adopted),("reversal",.impossible),
      ("confirmation",.ambiguous)] do
    let motion ← IO.ofExcept (parse (← read name))
    IO.ofExcept (Assembly.check original motion result)
    IO.println s!"{name} — restoration after enactment → {result}"
  for invalid in ["define endorsement()\n  under Loop if not endorsement()",
      "define endorsement()\n  under Typo if missing()","yes aye(Ada)"] do
    if (parse invalid).isOk then throw (IO.userError "invalid motion passed validation")
