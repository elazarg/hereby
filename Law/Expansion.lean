import Law.Alternatives

/-! Work after grounding. Charge the selected strata before emitting a
    recursive component, then each private replay before making any copies.
    These counts describe the reference representation, including repeated
    expressions even when a previous stage happened to share their storage. -/
namespace Law

def Expr.nodeCount : Expr X → Nat
  | .neg q => 1 + q.nodeCount
  | .group _ _ q => 1 + (List.ofFn fun i => (q i).nodeCount).sum
  | _ => 1

def Circuit.nodes (code : Circuit) : Nat :=
  code.foldl (fun total step => total + step.value.nodeCount) 0

namespace Expansion

structure Limits where
  writes : Nat := 262_144
  nodes : Nat := 4_194_304
  references : Nat := 2_097_152
  scans : Nat := 16_777_216
  settings : Nat := 131_072
  copies : Nat := 524_288
  replayNodes : Nat := 4_194_304
  deriving Repr, DecidableEq

def check (phase : Phase) (resource : String) (requested bound : Nat) : Evaluation Unit :=
  if requested > bound then throw (.limit phase resource requested bound) else pure ()

/-- One conjunction, switch, body and optional coverage port. -/
def applicationNodes (d : Definition) (r : Rule) :=
  r.body.nodeCount + 2 + d.coverage.toList.length

structure Ordinary where
  writes : Nat := 0
  nodes : Nat := 0
  deriving Repr, DecidableEq

def Ordinary.inputs (facts : List (Atom × Expr Parameter)) : Ordinary :=
  ⟨facts.length,facts.foldl (fun n row => n + row.2.nodeCount) 0⟩

/-- Each pass writes every application and head. In a recursive component
    there are also the initial false heads and a last pass over the grounds. -/
def Ordinary.add (cost : Ordinary) (ds : List Definition) (recursive : Bool) : Ordinary := Id.run do
  let mut applications := 0
  let mut bodies := 0
  let mut heads := 0
  for d in ds do
    applications := applications + d.rules.length
    for r in d.rules do bodies := bodies + applicationNodes d r
    -- The publication disjunction reads all hits. A missing provider
    -- contributes a four-node alternative when coverage is conditional.
    heads := heads + 1 + d.rules.length + 4 * d.coverage.toList.length
  let n := ds.length
  let passes := if recursive then n else 1
  let extra := fun initial last => if recursive then initial + last else 0
  return ⟨cost.writes + passes * (applications + n) + extra n applications,
    cost.nodes + passes * (bodies + heads) + extra n bodies⟩

def Ordinary.check (cost : Ordinary) (limits : Limits) : Evaluation Unit := do
  Expansion.check .linking "ordinary writes" cost.writes limits.writes
  Expansion.check .linking "ordinary expression nodes" cost.nodes limits.nodes

/-- Cumulative costs across all selected questions. A direct question has
    a result expression but needs no private settings or copy registers. -/
structure Replay where
  scans : Nat := 0
  settings : Nat := 0
  copies : Nat := 0
  nodes : Nat := 0
  deriving Repr, DecidableEq

def Replay.scan (cost : Replay) (length : Nat) (limits : Limits) : Evaluation Replay := do
  let scanned := cost.scans + length
  check .scope "prefix writes scanned" scanned limits.scans
  return {cost with scans := scanned}

def Replay.add (cost : Replay) (settings copies nodes : Nat) (limits : Limits) :
    Evaluation Replay := do
  let total := {cost with
    settings := cost.settings + settings, copies := cost.copies + copies,
    nodes := cost.nodes + nodes}
  check .scope "alternative settings" total.settings limits.settings
  check .scope "replay copies" total.copies limits.copies
  check .scope "scope expression nodes" total.nodes limits.replayNodes
  return total

end Expansion
end Law
