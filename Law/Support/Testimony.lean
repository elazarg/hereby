import Law.Support
import Law.Testimony

/-! An opt-in bridge from dated testimony to ground rules. The choice of
    admissible accounts is separate from the rules and from the query. -/
namespace Law.Support.Testimony
open Law.Testimony

inductive Claim (A : Type) where
  | finding (name : String) (value : Bool)
  | effect (value : A)
  deriving DecidableEq, Repr

inductive Origin (S : Type) where
  | evidence (statement : Statement)
  | clause (source : S)
  deriving DecidableEq, Repr

abbrev Entry (A S : Type) := Ground (Claim A) (Origin S)
abbrev Clause (A S : Type) := Ground (Claim A) S

structure Account where
  row : Option Law.Rel.Row
  statements : List Statement
  deriving Repr

/-- A pool asks what the active sources jointly support, regardless of
    admissible rows. It makes no claim that they describe a possible world. -/
def pool (f : File) (day known : Nat) : Account :=
  ⟨none,active f day known⟩

/-- Rows constrain combinations of sources. Only accepted testimony enters
    the derivation. A row's unreported assumptions are never added as facts. -/
def accounts (f : File) (day known : Nat) (rows : List Law.Rel.Row) : List Account :=
  let live := active f day known
  (resolve f.policy live rows).map fun row =>
    ⟨some row, Law.Testimony.support (units f.policy live) row⟩

variable {A S : Type}

def inputs (rules : List (Clause A S)) (account : Account) : List (Entry A S) :=
  let facts := account.statements.flatMap fun s => s.claims.map fun (key,b) =>
    Ground.mk (Origin.evidence s) [] (Claim.finding key b)
  facts ++ rules.map fun r => ⟨.clause r.source,r.needs,r.head⟩

variable [DecidableEq A] [DecidableEq S]

def run (rules : List (Clause A S)) (account : Account) :=
  derive (inputs rules account)

inductive Status where
  | missing | affirmed | denied | disputed
  deriving Repr, DecidableEq

def status (trace : List (Entry A S)) (name : String) : Status :=
  let heads := trace.map Ground.head
  match heads.contains (.finding name true), heads.contains (.finding name false) with
  | false, false => .missing
  | true, false => .affirmed
  | false, true => .denied
  | true, true => .disputed

inductive Agreement where
  | noAccounts | nowhere | sometimes | everywhere
  deriving Repr, DecidableEq

/-- An empty set of accounts establishes no universal conclusion. -/
def agreement (traces : List (List (Entry A S))) (claim : Claim A) : Agreement :=
  let yes := fun (t : List (Entry A S)) => (t.map Ground.head).contains claim
  if traces.isEmpty then .noAccounts
  else if traces.all yes then .everywhere
  else if traces.any yes then .sometimes
  else .nowhere

end Law.Support.Testimony
