# Reviewing the meaning of a lawbook

## Current review

Each entry in the [source inventory](../cases/README.md#what-each-source-is-here-for) now links to a review with its evidence boundary, tests and limitations. See [record changes](../cases/README.md#changes-to-records) before reusing older scenarios.

The title example exposes a different boundary. File transfers from Ada to Bo and Cy at the same time. Both are effective under the modeled power, so both can own at noon. [The test](../Tests/Evaluation.lean) preserves that counterexample. A client requiring a single holder needs a priority, invalidation or dispute rule. Assuming away concurrent filings would conceal the question.

The [formalization guide](formalization.md) turns this review into a procedure for authors. The checks concern the interpretations of the supplied excerpts. They do not establish that an encoding is the only plausible reading or certify the underlying law.

I surveyed the input boundaries of the 22 primary case files, reviewed the published English and Hebrew predicate phrases for hidden logical structure, and ran the scenarios and the reader checks. The closest comparisons with the excerpts concerned duties, notice, ratification, deadlines and voting.

At the [implementation review](review.md), the 22 primary `rules.law` files declared **159 inputs**. Of these, 148 are closed, ten open and one required. This [count](#reproduce-the-input-inventory) covers declarations before assembly. An unlisted row in a closed table counts as false. [Challenge that choice](formalization.md#challenge-a-completeness-claim), particularly for evidence about other people's actions.

| Test | Change and remaining boundary |
| --- | --- |
| [Nullity and amendment periods](../cases/README.md#period-assessments-and-dates) | A supplied assessment and a dated calculation are alternative sources of the same judgment. Omission leaves the assessment pending. The date provider requires enough evidence to identify the comparison and cannot accept a conflicting assessment. The date arithmetic is specific to the sample rosters. |
| [Gifts](../cases/il-gift/gift.cases) | The same incident must supply the conduct, a qualifying target and the justification for withdrawing this promise. The [contextual book](../examples/contexts/conduct.law) tests the recipient’s role and relates a named target to the donor. Family membership remains a supplied relation. |
| [Lost property](../cases/il-lost/lost.cases) | The [§1 checks](../cases/il-lost/owners.cases) distinguish title, entitlement to possession and their union per person and item. The two §2(a) readings about return and presumed abandonment vary independently. A late report by the finder to the police can trigger §2(b). [Section 6(b)](../cases/il-lost/sale.cases) shares the police demand and tests a different notice. §3 checks the identity of the requester, the finder and the recipient. A handover can establish receipt independently of a demand. Transfer of later duties is outside this example. |
| [Limited admission](../cases/us-hearsay/hearsay.cases) | A request identifies the statement. Both restriction and instruction are needed for performance. In the [two hearings](../examples/contexts/hearings.parts) the same key travels through the library contract. Timeliness and the proper scope of each act are supplied judgments. |
| [Agency](../cases/il-agency/agency.cases) | One operative ratification per act. A dated event supplies occurrence and priority. Learning of ratification presupposes that event. For the ordinary route, reasonable necessity is a distinct assessment. This reading treats express authority as sufficient within the mandate and assumes no other limitations. It models a complete event log. An undated ratification would need possible dates or another representation. The agent's continued reliance is no longer called indemnity. |
| [Formation](../cases/cisg-formation/formation.cases) | A holiday on the original deadline must prevent delivery for the extension to start. Thereafter it runs to the first business day. Dispatch cannot follow arrival for the same message. Day precision still hides order within a day. |
| [Contingent election](../cases/us-contingent-election/house.cases) | Ballots record selections. An absent state's selection cannot count toward a majority of all states. A tie across the Senate cutoff leaves the contested places to an outside decision, like the House cutoff. The book does not pick a tie procedure or coordinate the provider's answers into a slate. |
| [Preemption](../cases/us-preemption/preemption.cases) | The open fact is the contents of the original label. A distinct agency decision would require another choice. The repeal experiment still removes the sole recognized route to compliance. |
| [Land charges](../cases/uk-land-charges/rules.law) | “Money or money’s worth” stays one input judgment in both languages. The [registration example](../examples/parts/charges.parts) expands the order of events instead. Which consideration was given remains unanswerable. |

The library extension is small. A client can give an imported definition a context using `within`. The book language already expresses the two conduct tests with ordinary `or`, `and` and binding. The kernel assigns no universal consequence to a category such as `Obligation`. The shared library can classify performance once the book has supplied applicability and conduct. It cannot identify the intended pair on its own. The deliberately wrong binding in [the tests](../Tests/Composition.lean) makes this limit executable.

**Still open.** Roles such as fixed participants, event histories and omitted evidence require decisions about each book's scope. In particular, claiming a violation after the time for performance has expired requires an account of time and exceptions. Comparing histories requires a criterion for which past distinctions must survive. [Where to look next](definitions.md#where-to-look-next) lists a question for each source. The earlier findings below are preserved as a record of what motivated the changes.

### Reproduce the input inventory

Run from the repository root. Use the book reader so the Hebrew declarations in the gift case count too. Each input table contributes once, regardless of its size or how many clients import it. Use [`audit`](books.md#inspecting-the-record) to inspect actual cells in an assembly.

```sh
lake build law
work=$(mktemp -d)
cat > "$work/Inventory.lean" <<'LEAN'
import Law
open Law
def main (files : List String) : IO Unit := do
  let he ← IO.ofExcept (Text.Lexicon.read (← IO.FS.readFile "lexicons/he.txt"))
  let mut ins := []
  for file in files do
    let lex := if file == "cases/il-gift/rules.law" then he else {}
    let b ← IO.ofExcept (Text.read (← IO.FS.readFile file) lex)
    ins := b.inputs ++ ins
  let count := fun (m : InputMode) => (ins.filter (·.mode == m)).length
  IO.println s!"{files.length} files, {ins.length} input declarations, {count .closed} closed, {count .openRows} open, {count .required} required."
LEAN
lake env lean --run "$work/Inventory.lean" cases/*/rules.law
```

## Earlier review at `ad84251`

The strongest tests separate a change in the rule from a change in the information supplied to it. The largest gaps occur where **a missing row acquires a substantive meaning**. In `cases/**/*.law`, 153 of 156 input declarations are closed, counting Hebrew declarations and counting each source file once. This works well for an enumerated list of ballots. It deserves an explicit justification for notice, dates and proof.

I compared the 19 sets of supplied excerpts with their encodings and scenarios, surveyed the 12 books, examples, libraries and vocabularies, and replayed the reader's 33 editions of 20 examples in English and Hebrew. All 66 readings recovered their compact source and the paired annotations agreed. This checks the translation machinery. A shared mistake in both dictionaries survives it.

All findings below concern that revision. The tests use the supplied texts as their reference, with no external validation of the law. Counterexamples are additional records or explicit alternative interpretations run in temporary files. Each case name refers to its directory in [cases](../cases), principally `SOURCE*.md` and `rules.law`. The examples test the limits of the encodings, including some deliberately narrow illustrations.

## Changes after the review

The observations below preserve the results at `ad84251`. The current corpus has additional checks for absent flight measurements, the choice to reduce compensation, admission and permitted uses of evidence, companies in a chain, a proposal before presumed consent, reversed event dates, shares and [payment conservation](../cases/de-appropriation/allocation.contract). Land charges now describes the limited conclusion tested by these provisions. The technical name `binds` remains for compatibility.

**Overtime** now keeps the two parses and a worker who packs only for distribution. Neither exemption covers all the activities covered by the other. The canon can therefore produce an outcome that selecting either parse for everyone cannot. The [reader](../views/README.md#reading-styles) lets reviewers change phrasing independently of that choice. The [evidence commands](books.md#inspecting-the-record) help find omissions and test them in combination.

The current review above revisits agency, delivery on a holiday, electoral ties and attendance. Competing transfers and the necessary extent of history remain open. Each requires an explicit interpretation or a scope decision. A successful round trip alone cannot decide one.

## First regressions to add

| Text and question | Reproduced result | Check to add |
| --- | --- | --- |
| [Flight](../cases/eu-flight/rules.law), arts. 5 and 7. What has the carrier shown? | With the four facts below, `why excused(F)` cites 5.1.c.iii unconditionally. Missing notice, departure and arrival each sum to zero. `reduced(F)` also holds. | Require a witness for each measurement used. Keep a measured zero distinct from an absent row. Separate permission to halve compensation from exercise of that choice. |
| [Hearsay](../cases/us-hearsay/rules.law), rule 105. Was the evidence admitted? | The mechanic's warning with a timely request gives `instruct(warning)` even while exclusion for defect awaits the other-provision question. Adding an admission finding to the ground changes the answer exactly when admission is false. | Distinguish offering, admitting and admissibility by purpose. A non-hearsay use may face another bar. Include an admitted use and an impermissible use in the instruction test. |
| [Land charges](../cases/uk-land-charges/rules.law), §4. What has been established? | Even the empty record gives `binds(option,bank)`. Negating these two routes to voidness proves a much narrower statement than “binds” or “מחויב מכוח”. | Narrow both headings or supply a validity premise. Keep the single purchase explicit when using one completion time for several people. |
| [Subsidiaries](../cases/uk-subsidiary/rules.law), §1159(1). Can a person link two companies? | Add `yes majority(N,S)` and `yes majority(H,N)`. The book derives `subsidiary(S,H)` through N, identified as a person in the scenarios. Checking company status at both ends of voting removes that result. | Guard all direct routes. Keep persons as potential nominees under (2). Also test a missing membership list separately from a certified empty list. |

Reproduce the flight case with the reviewed rules and a built CLI.

```sh
book=$(mktemp)
git show ad84251:cases/eu-flight/rules.law > "$book"
cat >> "$book" <<'RECORD'
no intra(F)
yes distance(F,1200)
yes cancelled(F)
yes rerouted(F)
RECORD
.lake/build/bin/law why "$book" 'excused(F)'
.lake/build/bin/law ask "$book" 'nothing(F)'
rm "$book"
```

## Where two readings part

**Gifts.** [Section 6](../cases/il-gift/SOURCE.md) says “המזכה אותו לקבלו”. The document entitles the recipient to receive the item. “Conferring title” in [gift](../views/gift), [parties](../views/parties) and [brief-gifts](../views/brief-gifts) puts a conclusion inside the evidence. Preserve the distinction in Hebrew too, e.g. “מסמך המזכה את המקבל לקבל את דבר המתנה”. In [gifts.parts](../examples/contexts/gifts.parts), `הסכמה(Bo,Ari,מלגה)` is always true despite no proposal. Completion is false. Guard the presumption by the relevant transaction or call it the absence of timely rejection. Section 3 concerns notice to the donor after learning of the gift. The expanded direction and clock matter even when the participants disappear from the sentence. Section 5(c) also asks whether the circumstances justify withdrawal. The broad conduct phrase omits its target and that judgment.

**Agency.** In [§5(a)](../cases/il-agency/SOURCE.md) “הדרושה באופן סביר” qualifies the act. For the sale scenario, adding a disputed necessity test to the ordinary route changes `bound(sale)` exactly when necessity fails. Either make that assessment an input or state where it was bundled. `ratified_at(sale,2)` and acquisition at 1 already yield protection without `ratified(sale)`. Derive the fact from the event or check their agreement. Section 15(a) describes treating authority as continuing. The name `indemnity` suggests a further remedy.

**Overtime.** The [two parses](../cases/me-overtime/SOURCE.md) attach “distribution” differently. Test someone packing only for distribution and doing no distributing. The current `packing` applies on both readings. Restricting packing under the dairy's parse to packing for shipment changes `protected(packer)` from false to true in [the open example](../examples/parts/readings.parts). This assumes distinct purposes. If one entails the other, state that. Selecting the drivers' parse and requiring exemption under every parse coincide only under additional conditions.

**Preemption.** [The scenarios](../cases/us-preemption) deliberately report conflict after removing the state's sole positive compliance ground. This removes every way to satisfy the test. Making state compliance vacuous after repeal instead gives no conflict in either generic-maker record. Name the intended amendment. The reader also calls the open input an agency response while `brand_strengthened` describes the brand's action. Separate those actors before asking who can act independently.

## Checks that transfer between books

| Pattern | Test or boundary |
| --- | --- |
| Output amounts | [Massachusetts](../cases/survivorship/massachusetts.law) accepts `yes joint(5000)` but candidate 2500 is absent. With neither order established the sum passed is 0. [German allocation](../cases/de-appropriation/allocation.law) likewise credits 0 on a payment of 500 against equal-rank debts of 600 and 400 if those balances alone form `Amount`. Require conservation and uniqueness on the stated scope, following [delivery](../examples/typed/delivery.contract). Treat rounding as a separate choice. |
| Dates and events | UK nullity accepts 2019 proceedings for a 2022 wedding. US amendment accepts 1919 ratification of a 1933 submission. Both check only an upper bound. Reject reversed event order and define anniversary conventions. In nullity §12(2), test whether `present(refusal)` already includes applicability to the couple. |
| Reachability | CISG art. 20(2) mentions inability to deliver. Offer on day 1, holiday deadline 4, acceptance sent 3 and received 5 gives a contract. Requiring a blocked delivery to start the extension changes this exactly when delivery was possible. Test day resolution separately from simultaneous events. |
| Electorates | In the contingent election, 13 Adams ballots including one from an absent state still win with the 1824 tallies. Counting present ballots changes the result. Three vice-presidential tallies 99, 84, 84 yield three runners. State a tie policy as explicitly as for the House. Tidewater correctly counts justices once per result and separately per ground. Reuse [strict majority](../library/decision/majority.lib) only where electorate, threshold and witness requirements agree. |
| Priority and history | COLREGs tests priority by disabling the actual overtaking ground. Rule 13(d) additionally needs a history where bearing changes before clearance. Chess tracks White's lost castling rights but comparison of all possible moves also needs the opponent's rights. HTTP's single-response test concerns GET. The already-succeeded PUT case deliberately leaves a gap. |
| Knowledge and action | Recusal's inquiry defines what the judge learns, and assumes no prior knowledge. Compare inquiry, permitted reliance and power to act separately, as in [review](../books/review.law). In [title](../books/title.law), add `yes filed(Ada,Cy,open)`. When `?first` holds both Bo and Cy own at noon. Choose exclusivity, priority or joint title explicitly. |

## What a reader should be able to inspect

* **The factual question, finding and legal result.** In [survival.parts](../examples/parts/survival.parts), the wife's later death depends on `?wife_later`, evidence establishing it is always absent, and deemed survival depends on `?letter_admitted`. Keep the three links. Check that each issue denotes the intended claim and that contrary findings are excluded only when the chosen standard requires it.
* **The compared records.** [The charter](../examples/properties/charter.law) can give `unequal(Bea,Bea)` when Bea failed but resides locally. Another record keeps the exam result and changes residence. “Favors A over B” and “מעדיפה את א על פני ב” sound like a comparison within one record. Name the alternative record in both headings.
* **The assumptions behind a reused rule.** A clock can order events without deciding which notice counts. An evidence library can collect admitted positions without selecting a proof standard. For each disputed choice, retain two small manifests, one separating record, and a client property that must survive the change. [The registry exercise](../examples/decision/README.md) shows why passing the shared contract alone cannot guarantee a permitted action.
