import Law.Book

/-! Optional deterministic, fully visible transitions over a checked book.
    All names and ordered roles come from the contract. The engine never
    infers admission, persistence or an update from a predicate's spelling. -/
namespace Law.Book.Steps
open Law.Rel

inductive Admission where
  /-- A result enumerates actor/choice pairs. Each update has the choice
      role first. A terminal declares one outcome when the menu is empty. -/
  | choose (controller menu terminal : Atom)
  /-- Submit a typed event to the rules. They decide its institutional
      effects, independently of any permission or prohibition they derive. -/
  | record (event : Atom)
  deriving Repr, DecidableEq

structure Replacement where
  state : Atom
  source : Atom
  deriving Repr, DecidableEq

structure Contract where
  admission : Admission
  writes : List Replacement
  deriving Repr, DecidableEq

/-- A separate contract can give the same book several interpretations.
    Use the book grammar for both ordinary names and structured actions. -/
def Contract.text (c : Contract) : String :=
  let header := match c.admission with
    | .record event => ["Record " ++ signatureText event]
    | .choose actor menu terminal => ["Controller " ++ signatureText actor,
      "Choices " ++ signatureText menu,"Terminal " ++ signatureText terminal]
  String.intercalate "\n" (header ++ c.writes.map fun w =>
    "Replace " ++ signatureText w.state ++ " with " ++ signatureText w.source)

def Contract.parse (s : String) : Except String Contract := do
  let s := (s.dropSuffix "\n").toString
  let parseSig := fun x => needSome ("invalid signature " ++ x) (signature? x)
  let read := fun (pre line : String) => do
    unless line.startsWith pre do throw ("expected " ++ pre)
    parseSig (line.dropPrefix pre).toString
  let (admission,lines) ← match s.splitOn "\n" with
    | r :: rest =>
      if r.startsWith "Record " then pure (Admission.record (← read "Record " r),rest)
      else do
        let menu :: terminal :: more := rest | throw "expected controller, choices and terminal"
        pure (Admission.choose (← read "Controller " r) (← read "Choices " menu)
          (← read "Terminal " terminal),more)
    | _ => throw "missing event contract"
  let writes ← lines.mapM fun line => do
    let [state,source] := split line " with " | throw "expected one replacement"
    return Replacement.mk (← read "Replace " state) (← parseSig source)
  let c := Contract.mk admission writes
  unless c.text == s do throw "noncanonical transition contract"
  return c

private def require (ok : Bool) (msg : String) : Except String Unit :=
  unless ok do throw msg

private def validate (d : Checked) (c : Contract) : Except String Unit := do
  let p := d.plan
  require (p.middle.isNone && p.last.isNone)
    "execution requires a single per-reading stage"
  let varying := (d.source.facts.filter Fact.varies).map Fact.sig
  require (d.source.inputs.all fun a => p.base.closed.contains a.name) "open execution input"
  require (p.base.fixed.all fun (a,_) => !varying.any (·.name == a.name)) "varying input in static evidence"
  let state := c.writes.map Replacement.state
  let updates := c.writes.map (·.source.name)
  let outputs := p.program.outputs ++ d.source.computed
  let output := fun (a : Atom) => do
    require (outputs.contains a) ("missing or incompatible result " ++ a.text)
    Coverage.requireTotal p.coverage a.name "execution output"
  let (inputs,selector) ← match c.admission with
    | .record event => pure (event :: state,[])
    | .choose controller menu terminal => do
      let [actor,choice] := menu.args | throw "expected actor and choice roles"
      require (state.contains controller && controller.args == [actor]) "controller must supply the actor"
      require (terminal.args.length == 1) "expected a unary terminal outcome"
      output menu
      output terminal
      -- Check transitive dependencies. The current menu and terminal
      -- cannot depend on the effects of a future selection.
      let mut future := updates
      for (name,reads) in p.dependencies do
        if reads.any future.contains then future := future.insert name
      require (!future.contains menu.name && !future.contains terminal.name) "decision reads a future update"
      pure (state,[choice])
  require (unique (inputs.map Atom.name) && inputs.length == varying.length && inputs.all varying.contains)
    "classify each varying input exactly once with its declared roles"
  for w in c.writes do
    output w.source
    require (w.source.args == selector ++ w.state.args) ("wrong replacement roles for " ++ w.state.name)

structure Machine where
  book : Checked
  contract : Contract
  checked : validate book contract = .ok ()

def compile (book : Checked) (contract : Contract) : Except String Machine :=
  match h : validate book contract with
  | .ok () => .ok ⟨book,contract,h⟩
  | .error msg => .error msg

abbrev State := List Atom

/-- Positions are sets. Witnesses keep their original multiplicity in hits. -/
private def normalize (xs : State) := xs.eraseDups.mergeSort (fun a b => a.text ≤ b.text)

private def evaluate (m : Machine) (state : State) (event : Option Atom := none) :
    Except String (List Hit) := do
  let p := m.book.plan
  let r := {p.base with fixed := p.base.fixed ++ (state ++ event.toList).map (·,true)}
  r.check p.program
  for f in m.book.source.facts do
    if let some role := f.single then
      Columns.Single.check ⟨role,f.sig.name,f.sig.args.erase role⟩ p.program r
  return (← p.initial r).1

structure Snapshot (m : Machine) where
  private mk ::
  state : State
  hits : List Hit
  choices : List Atom
  terminal : Option Atom

/-- Inspect a complete state without searching any future positions. -/
def Machine.inspect (m : Machine) (state : State) : Except String (Snapshot m) := do
  require (state.all fun a => m.contract.writes.any (·.state.name == a.name)) "unexpected state input"
  let state := normalize state
  let hits ← evaluate m state
  let .choose controller menu terminal := m.contract.admission
    | return ⟨state,hits,[],none⟩
  let [[actor]] := (state.filter (·.name == controller.name)).map Atom.args
    | throw "expected one controller"
  let facts := Layers.tuples hits
  let choices := facts.filter (·.name == menu.name)
  let ends := facts.filter (·.name == terminal.name)
  require (if choices.isEmpty then ends.length == 1 else ends.isEmpty) "dead end or premature terminal"
  require (choices.all (·.args.head? == some actor)) "out of turn"
  let keys := choices.filterMap (·.args[1]?)
  for w in m.contract.writes do
    for a in facts.filter (·.name == w.source.name) do
      require (a.args.head?.any keys.contains) "update for illegal choice"
  return ⟨state,hits,choices,ends.head?⟩

def Machine.start (m : Machine) (reading : Nat) : Except String (Snapshot m) := do
  if reading == 0 then throw "readings start at one"
  let some row := m.book.plan.rows[reading-1]? | throw "unknown initial reading"
  m.inspect ((row.facts.filter Prod.snd).map Prod.fst)

structure Entry (m : Machine) where
  before : Snapshot m
  event : Atom
  grounds : List Hit
  after : Snapshot m

/-- Select replacement sets simultaneously, then validate the complete
    successor. A rejected request or failed invariant returns no new state. -/
def step {m : Machine} (prior : Snapshot m) (event : Atom) : Except String (Entry m) := do
  let (selector,hits) ← match m.contract.admission with
    | .choose .. => do
      require (prior.choices.contains event) "choice unavailable"
      pure (event.args.drop 1,prior.hits)
    | .record sig => do
      require (event.name == sig.name) "unexpected event"
      pure ([],← evaluate m prior.state (some event))
  let facts := Layers.tuples hits
  let next := m.contract.writes.flatMap fun w =>
    facts.filterMap fun a =>
      if a.name == w.source.name && selector.isPrefixOf a.args then
        some (Atom.mk w.state.name (a.args.drop selector.length))
      else none
  return ⟨prior,event,hits,← m.inspect next⟩

/-- Replay re-evaluates every choice and event against the same certified
    source. Ledger order distinguishes even identical event payloads. -/
def replay (m : Machine) (reading : Nat) (events : List Atom) : Except String (List (Entry m)) := do
  let mut current ← m.start reading
  let mut log := #[]
  for (event,i) in events.zipIdx do
    match step current event with
    | .ok entry =>
      log := log.push entry
      current := entry.after
    | .error msg => throw s!"Event {i+1} — {msg}"
  return log.toList

end Law.Book.Steps
