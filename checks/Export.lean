import Exchange
import Law.Hebrew
import Law.Strategy
import Law.Query

/-! Run inside archive/v1. Export the checked local rules *before*
    evaluation. Arithmetic and calendar tests become finite input tables.
    Only the comparison side of a row receives the reference hits. -/
open Law.Rel Law.Book

private def cell (a : Atom) : Exchange.Cell := (a.name,a.args)

private def op : Bound → String
  | .below => "<"
  | .atMost => "<="
  | .above => ">"
  | .atLeast => ">="
  | .equal => "="

private def cells (p : Program) (f : Frame) (a : Atom) : Except String (List Atom) := do
  (← bindRoles p f a.args.eraseDups a.name).mapM fun e => ground e a

private def translate (file : String) (d : Checked) : Except String Exchange.Example := do
  let p := d.plan.program
  let f := d.plan.base.frame
  let mut inputs := p.inputs.map cell
  let mut fixed := #[]
  let mut rules := #[]
  for r in p.rules do
    let mut tests := #[]
    for g in r.tests do
      match g with
      | .ask sign a => tests := tests.push (.ask sign (cell a) : Exchange.Test)
      | .aggregate (.count cmp n k) a =>
        tests := tests.push (.count (op cmp) n k (cell a))
      | .aggregate (.total lhs cmp w k) a =>
        let envs ← bindRoles p f (termRoles lhs).eraseDups r.label
        let targets ← envs.mapM fun e => do pure (e, ← sumTerms e lhs)
        tests := tests.push (.total (op cmp) targets w k (cell a))
      | _ =>
        let sig := Atom.mk ("$guard" ++ toString inputs.length) g.args.eraseDups
        for e in ← bindRoles p f sig.args r.label do
          if ← checkGuard p f (fun _ => throw "unexpected read") e g then
            fixed := fixed.push (cell (← ground e sig))
        inputs := cell sig :: inputs
        tests := tests.push (.ask true (cell sig))
    rules := rules.push (Exchange.Clause.mk r.label (cell r.result) r.vars tests.toList)
  let external := d.source.computed.map Atom.name
  let keys := (← d.source.inputs.mapM (cells p f)).flatten
  let rows ← d.plan.rows.mapM fun row => do
    let record := {d.plan.base with fixed := d.plan.base.fixed ++ row.facts}
    let (hits,_) ← d.plan.initial record
    let yes ← keys.filterM (viewed p f (record.lookup []))
    let (computed,localHits) := hits.partition fun h => external.contains h.conclusion.name
    let expected := localHits.map fun h => (h.label,cell h.conclusion,h.binding)
    let facts := yes ++ computed.map Hit.conclusion
    return Exchange.Row.mk (fixed.toList ++ facts.map cell) expected
  return ⟨file,f.domains,p.roles,inputs,p.outputs.map cell,rules.toList,rows⟩

private def answer (b : Checked) (name : String) (args : List String) : Except String Bool := do
  match ← b.query ⟨name,args⟩ with
  | [(_,.supported _)] => return true
  | [(_,.absent)] => return false
  | _ => throw s!"expected a settled answer to {name}"

private def probes (market evidence mandate filing : String) : Except String (List Exchange.Probe) := do
  let mut probes : Array Exchange.Probe := #[]
  for d in [false,true] do
    for s in [false,true] do
      let mut record := evidence
      for (keep,key) in [(d,"D"),(s,"S")] do
        unless keep do
          record := record.replace ("Yes \"notice names\" for \"stall\", \"" ++ key ++ "\"\n") ""
      let b ← Surface.read (market ++ "\n" ++ record)
      probes := probes.push (.market d s (← answer b "effective" ["stall"])
        (← answer b "retain" ["stall","D"]) (← answer b "retain" ["stall","S"]))
  let extra := r#"  "routine review" for "mandate", "decision"
    under "Route A" if "effective"
    under "Route B" if "inactive""#
  let b ← Surface.read (mandate.replace "\n\nEvidence" ("\n" ++ extra ++ "\n\nEvidence"))
  for day in ["Wed","Thu"] do
    let rows ← b.query ⟨"routine review",["order 31",day]⟩
    unless rows.length == 2 do throw "expected both readings"
    for ((_,ans),restored) in rows.zip [true,false] do
      match ans with
      | .supported hits => probes := probes.push (.mandate day restored (hits.map (·.label)) [])
      | .uncovered keys =>
        let missing ← keys.mapM fun key => do
          let some a := key | throw "uninstantiated key"
          return cell a
        probes := probes.push (.mandate day restored [] missing.eraseDups)
      | _ => throw "unexpected review status"
  for (day,fee) in ["today","tomorrow"].zipIdx do
    for arrival in ["today","tomorrow","later"] do
      for due in ["today","tomorrow"] do
        let holders := ["Cy","Di"]
        let books ← holders.mapM fun h => do
          let change := fun (key old new : String) (text : String) =>
            let row := fun v => Law.Draft.quote key ++ " for \"F\", " ++ Law.Draft.quote v
            text.replace (row old) (row new)
          Surface.read (filing.replace "\"released\" for \"Cy\"" ("\"released\" for " ++ Law.Draft.quote h)
            |> change "decision day" "today" day
            |> change "report arrives" "tomorrow" arrival
            |> change "due" "tomorrow" due)
        let rows ← Planning.strategy books ["visible release"]
        for budget in [:4] do
          let fits := fun (m : Planning.Bundle) =>
            (m.lookup "recipients").any fun sent => fee + sent.length <= budget
          let affordable := rows.map fun r => {r with good := r.good.filter fits}
          let cases := (holders.zip affordable).map fun (h,r) =>
            (h,r.signal.filterMap (·.args.head?),r.good.filterMap (·.lookup "recipients"))
          probes := probes.push (.filing day arrival due budget (Law.Strategy.wins affordable) cases)
  return probes.toList

def main (files : List String) : IO Unit := do
  let comparisons := probes (← IO.FS.readFile "trials/12/market.ruleset")
    (← IO.FS.readFile "trials/12/market.evidence") (← IO.FS.readFile "examples/mandate.book")
    (← IO.FS.readFile "experiments/filing/office.book")
  match comparisons with
  | .error e => throw (IO.userError e)
  | .ok xs => IO.println (Lean.toJson xs).compress
  for file in files do
    let src ← IO.FS.readFile file
    match (Surface.read src).bind (translate file) with
    | .error e =>
      if file == "experiments/impact/office.book" && e.contains "no finding for" then
        IO.eprintln s!"{file} — expected rejection, {e}"
      else throw (IO.userError s!"{file} — {e}")
    | .ok x =>
      if file == "experiments/impact/office.book" then throw (IO.userError "expected missing input")
      IO.println (Lean.toJson x).compress
