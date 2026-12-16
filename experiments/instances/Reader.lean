import Law.AuditReport
import Law.Explanation
import Lean.Data.Json

/-! A static inspector for small checked books. The browser follows ground
    references and filters attempts. It never re-evaluates a rule. -/
open Law.Book Law.Rel Law.Draft
open Lean (Json toJson)

private def get (x : Except String α) : IO α := do
  match x with
  | .error msg => throw (IO.userError msg)
  | .ok value => return value

private def atom (a : Atom) := toJson (a.name,a.args)

private def answer : Answer → Json
  | .supported hits => toJson ("supported",hits.map (·.label))
  | .uncovered missing => toJson ("uncovered",missing.map (·.map signatureText))
  | .absent => toJson ("absent",([] : Names))
  | .pending => toJson ("pending",([] : Names))

private def check (row : Explanation.Reading) (t : Explanation.Test) : Json :=
  let item := t.premise.map fun (a,_) => atom a
  let label := t.premise.map fun (_,origin) => match origin with
    | .derived status => answer status
    | .calculated contract status => Json.arr #[toJson "calculated",toJson contract,answer status]
    | .input entry => toJson ["entry",entry.describe false,entry.describe true]
  let rows := t.premise.bind fun (a,_) => row.contributions.lookup a
  Json.arr #[toJson t.passed,toJson item,toJson label,toJson t.count,
    toJson (t.totals.map fun (l,r) => (toString l,toString r)),toJson ((rows.getD t.contributors).map atom)]

private def bilingual (text : String) : IO Json := do
  return toJson [text,← get (Hebrew.convert true text)]

private def termSlots (xs : List Summand) : Names :=
  xs.map fun | .role .. => "role" | .amount .. => "unit"

private def measureSlots : Measure → Names
  | .count .. => ["column"]
  | .total lhs .. => termSlots lhs ++ ["column","column"]

private def comparisonSlots : Guard → Names
  | .numeric c => termSlots c.terms
  | .literal .. => ["role","literal"]
  | .same .. | .within .. | .before .. => ["role","role"]
  | _ => []

private def signatureSlots (a : Atom) : Names :=
  if (Action.ofAtom? a).isSome then ["role","symbol"] ++ List.replicate (a.args.length - 1) "role"
  else "symbol" :: List.replicate a.args.length "role"

/-- Keep the compact call syntax, including substitutions. A symbol's key
    identifies its declaration even when the displayed token is a verb. -/
private def callSlots (c : Call) : Names :=
  let head := match c.action with
    | some a => signatureSlots a.atom ++ c.alreadyBy.toList.map (fun _ => "role")
    | none => ["symbol"]
  (head.map fun s => if s == "symbol" then "symbol " ++ c.relation else s) ++
    c.changes.flatMap (fun _ => ["role","role"])

private def definitionData (d : Law.Book.Definition) : IO Json := do
  let head := (signatureSlots d.head).map fun s =>
    if s == "symbol" then "symbol " ++ d.head.name else s
  let slots := head ++ d.gate.toList.flatMap callSlots ++ d.clauses.flatMap fun cl =>
    ["label"] ++ List.replicate cl.witnesses.length "role" ++ cl.tests.flatMap fun
      | .test _ c => callSlots c
      | .aggregate m c => measureSlots m ++ callSlots c
      | .compare g => comparisonSlots g
  let text := flow d.text
  unless (text.splitOn "\"").length == 2 * slots.length + 1 do
    throw (IO.userError ("unexpected definition layout for " ++ d.head.name))
  return Json.mkObj [("key",toJson d.head.name),("slots",toJson slots),("text",← bilingual text)]

private def ruleData (r : Rule) : IO Json := do
  let tests ← r.tests.mapM fun g => do
    let text := match g with
      | .ask positive a => (if positive then "" else "not ") ++ signatureText a
      | _ => g.text
    -- Classify quoted tokens by their slots, even if a role, value and
    -- predicate share exactly the same spelling.
    let slots : List String := match g with
      | .ask _ a => signatureSlots a
      | .aggregate m a => measureSlots m ++ ["symbol"] ++ a.args.map fun x => if m.columns.contains x then "column" else "role"
      | _ => comparisonSlots g
    unless (text.splitOn "\"").length == 2 * slots.length + 1 do
      throw (IO.userError ("unexpected guard layout under " ++ r.label))
    return Json.mkObj [("slots",toJson slots),("text",← bilingual text),("key",toJson (g.read?.map (·.2.name))),
      ("roles",toJson g.args)]
  return Json.mkObj [("label",toJson r.label),("head",atom r.result),("tests",toJson tests)]

private def decision (q : Quantifier) (t : Option Tally) : Json :=
  let status := match q.evaluate t with
    | .yes => "supported"
    | .no => "absent"
    | .unresolved => "uncovered"
    | .pending => "pending"
  toJson [status,q.report false t,q.report true t]

/-- Optional roster questions are executed by the certified query API.
    The browser only navigates the resulting candidates. -/
private def searchData (d : Checked) (raw : String) : IO Json := do
  let question ← get (Question.parse raw)
  let .roster quantifier q := question.probe | throw (IO.userError "expected a roster query")
  let response ← get (d.ask question)
  let .roster _ rows := response.answers | throw (IO.userError "missing roster")
  let across := response.across.map fun (scope,t) => decision (.ofScope scope) t
  unless rows.map SearchResult.index == (List.range d.plan.rows.length).map (fun i => some (i+1)) &&
      (d.plan.program.outputs ++ d.source.computed).any (·.name == q.test) do
    throw (IO.userError "the reader displays initial questions only")
  let answers ← rows.mapM fun row => do
    let some xs := row.members | throw (IO.userError "pending initial stage")
    let members ← xs.mapM fun m => do
      let required ← m.required.mapM fun gate => gate.mapM (bilingual ∘ signatureText)
      return Json.mkObj [("target",atom m.target),("member",atom m.member),
        ("grounds",toJson (m.membership.map Hit.label)),("required",toJson required),
        ("answer",answer m.answer)]
    return Json.mkObj [("decision",decision quantifier row.tally),("members",toJson members)]
  return Json.mkObj [("text",← bilingual raw),("rows",toJson answers),("across",toJson across)]

/-- Recheck one source per edit for all the questions in the selected
    reading. Only the authored entries affecting this reading are varied.
    Keep every singleton and the verified joint changes for each target. -/
private def impactData (d : Checked) (i : Nat) (targets : List Atom) : IO Json := do
  let inputs := (Impact.premises d).filter fun x => x.reading.isNone || x.reading == some (i+1)
  let observe := fun (doc : Checked) => do
    let p := doc.plan
    let some row := p.rows[i]? | throw "missing reading"
    let (hits,_) ← p.initial {p.base with fixed := p.base.fixed ++ row.facts}
    return hits
  let study ← get (Impact.experiment d observe (Impact.edits inputs 2))
  -- A focused result can coexist with a failed reading. Never use it to
  -- replace a failed trial or to certify a pair.
  let failed := study.trials.filterMap fun t => do
    guard (t.removed.length == 1)
    let .failed _ := t.after | none
    return (t.removed,← (Impact.withdraw d t.removed).toOption)
  let data := targets.map fun a => Id.run do
    let classify := fun hits => Answer.classify d.plan.coverage a hits
    let before := classify study.before
    let mut out := #[]
    for t in study.trials do
      if t.removed.length > 1 && !study.joint (fun hs => (classify hs).verdict) t then continue
      let result := match t.after with
        | .rejected why => toJson ["rejected",why]
        | .failed why =>
          let focused := (failed.lookup t.removed).bind fun doc => do
            let rows ← (doc.focus a).toOption
            return answer (← rows[i]?).2
          Json.arr #[toJson "failed",toJson why,toJson focused]
        | .evaluated hits =>
          let after := classify hits
          Json.arr #[toJson (if before == after then "same" else
            if before.verdict == after.verdict then "grounds" else "changed"),answer after]
      out := out.push (Json.arr #[toJson (t.removed.map inputs.idxOf),result])
    return Json.arr out
  let facts := inputs.map fun x =>
    [Surface.premiseText false x,Surface.premiseText true x]
  return Json.mkObj [("facts",toJson facts),("data",toJson data)]

private def encode (title raw : String) (queries : Names) (impact : Bool) : IO Json := do
  let d ← get (Surface.read raw)
  let p := d.plan.program
  let rows ← get (Explanation.initial d)
  let some first := rows.head? | throw (IO.userError "no readings")
  let targets := (first.attempts.map (·.hit.conclusion)).eraseDups
  if targets.isEmpty then throw (IO.userError "no ground rule assignments to display")
  let origins := d.source.dependencies.flatMap fun dep =>
    (dep.findings.map Fact.sig ++ dep.computed ++ (dep.definitions.flatMap Definition.expand).map Definition.head).map
      fun a => (a.name,dep.text.trimAscii.toString)
  let origins := origins ++ d.source.calculations.flatMap fun c =>
    c.outputs.map fun a => (a.name,c.text.trimAscii.toString)
  let mut searches := queries
  for c in d.source.calculations do
    let .decision q test roster _ := c.formula | continue
    for env in ← get (bindRoles p d.plan.base.frame c.groups c.head.name) do
      let fixed := env.map fun (role,x) => " holding " ++ quote role ++ " = " ++ quote x
      searches := searches ++ [q.text ++ " " ++ quote test ++ " over " ++ quote roster ++ String.join fixed]
  let dependencies := d.plan.dependencies
  let signatures ← (p.inputs ++ p.outputs).mapM fun a => do
    let fact := d.source.facts.find? (·.sig.name == a.name)
    let kind := if fact.isSome then "input" else if p.outputs.contains a then "rule" else "calculation"
    let keys := (d.plan.inputKeys ++ d.plan.resultKeys).filterMap fun k =>
      if k.spec.name == a.name then some k.spec.args else none
    let guards ← (d.plan.coverage.filter (·.subject.name == a.name)).mapM fun req =>
      req.guard.mapM (bilingual ∘ signatureText)
    let reads := (dependencies.lookup a.name).getD []
    return Json.mkObj [("reads",toJson reads),("keys",toJson keys),("guards",toJson guards),("key",toJson a.name),("kind",toJson kind),("roles",toJson a.args),
      ("text",← bilingual (fact.map Fact.text |>.getD (signatureText a))),
      ("origin",← bilingual ((origins.lookup a.name).getD ""))]
  let questions ← targets.mapM fun a => bilingual (signatureText a)
  let readings ← (rows.zip d.plan.rows).zipIdx.mapM fun ((row,inputs),i) => do
    let title := (d.source.readings[i]?.map Law.Across.Reading.name).getD s!"#{i+1}"
    let attempts := row.attempts.map fun (a : Explanation.Attempt) =>
      Json.arr #[atom a.hit.conclusion,toJson a.hit.label,toJson a.hit.binding,toJson a.passed,
        toJson (a.tests.map (check row))]
    let answers := targets.map fun target => answer (Answer.classify d.plan.coverage target row.hits)
    let facts ← inputs.facts.mapM fun (a,yes) =>
      bilingual ((if yes then "Yes " else "No ") ++ signatureText a)
    let changes ← if impact then impactData d i targets else pure Json.null
    return Json.mkObj [("impact",changes),("name",toJson title),("answers",toJson answers),("attempts",toJson attempts),
      ("facts",toJson facts)]
  IO.println s!"{title} · {readings.length} readings · {targets.length} ground questions"
  return Json.mkObj [
    ("searches",toJson (← searches.eraseDups.mapM (searchData d))),
    ("title",toJson title),("hebrew",toJson (Surface.detect raw == .he)),
    ("source",← bilingual (flow d.source.text)),("signatures",toJson signatures),
    ("definitions",toJson (← d.source.definitions.mapM definitionData)),
    ("roles",toJson d.source.roles),("rules",toJson (← p.rules.mapM ruleData)),
    ("coverage",toJson (targets.map fun a => (Coverage.required d.plan.coverage a).map (·.map atom))),
    ("questions",toJson questions),("targets",toJson (targets.map atom)),("rows",toJson readings)]

def main (args : List String) : IO Unit := do
  let impact := args.head? == some "--impact"
  let out :: files := (if impact then args.drop 1 else args) | throw (IO.userError "provide an output path and at least one book")
  let mut books := #[]
  let mut rest := files
  for _ in [:files.length] do
    let file :: tail := rest | break
    rest := tail
    let mut raw ← IO.FS.readFile file
    if file.endsWith ".ruleset" then
      let cases :: more := rest | throw (IO.userError "missing evidence")
      rest := more
      raw := raw.trimAsciiEnd.toString ++ "\n\n" ++ (← IO.FS.readFile cases)
    let title := (System.FilePath.mk file).fileStem.getD "Book"
    let mut queries := []
    if let file :: more := rest then
      if file.endsWith ".queries" then
        rest := more
        queries := (← IO.FS.readFile file).trimAscii.toString.splitOn "\n"
    books := books.push (← encode title raw queries impact)
  if books.isEmpty then throw (IO.userError "provide a book")
  let html ← IO.FS.readFile "experiments/instances/reader.html"
  IO.FS.writeFile out (html.replace "/*BOOKS*/" ((Json.arr books).compress.replace "<" "\\u003c"))
