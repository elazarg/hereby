# Reviewing the meaning of a lawbook

## Evidence boundaries

Each entry in the [source inventory](../cases/README.md#what-each-source-is-here-for) links to a review with its evidence boundary, tests and limitations. See [record changes](../cases/README.md#changes-to-records) before reusing older scenarios.

The title example exposes a different boundary. File transfers from Ada to Bo and Cy at the same time. Both are effective under the modeled power, so both can own at noon. [The test](../Tests/Evaluation.lean) preserves that counterexample. A client requiring a single holder needs a priority, invalidation or dispute rule. Assuming away concurrent filings would conceal the question.

The [formalization guide](formalization.md) turns this review into a procedure for authors. The checks concern the interpretations of the supplied excerpts. They do not establish that an encoding is the only plausible reading or certify the underlying law.

| Test | Change and remaining boundary |
| --- | --- |
| [Nullity and amendment periods](../cases/README.md#period-assessments-and-dates) | A supplied assessment and a dated calculation are alternative sources of the same judgment. Omission leaves the assessment pending. The date provider requires enough evidence to identify the comparison and cannot accept a conflicting assessment. The date arithmetic is specific to the sample rosters. |
| [Gifts](../cases/il-gift/gift.cases) | A document must record the particular promise. [Two projection tests](formalization.md#when-does-a-promise-need-its-own-identity) show why each identity matters. The same incident must supply the conduct, a qualifying target and the justification for withdrawal. The [contextual book](../examples/contexts/conduct.law) checks the recipient’s role and relates a named target to the donor. Family membership remains a supplied relation. |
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

## What a reader should be able to inspect

* **The factual question, finding and legal result.** In [survival.parts](../examples/parts/survival.parts), the wife's later death depends on `?wife_later`, evidence establishing it is always absent, and deemed survival depends on `?letter_admitted`. Keep the three links. Check that each issue denotes the intended claim and that contrary findings are excluded only when the chosen standard requires it.
* **The compared records.** [The charter](../examples/properties/charter.law) can give `unequal(Bea,Bea)` when Bea failed but resides locally. Another record keeps the exam result and changes residence. “Favors A over B” and “מעדיפה את א על פני ב” sound like a comparison within one record. Name the alternative record in both headings.
* **The assumptions behind a reused rule.** A clock can order events without deciding which notice counts. An evidence library can collect admitted positions without selecting a proof standard. For each disputed choice, retain two small manifests, one separating record, and a client property that must survive the change. [The registry exercise](../examples/decision/README.md) shows why passing the shared contract alone cannot guarantee a permitted action.
