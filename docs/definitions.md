# Where a definition belongs

Ask **what would have to change for this definition to change?** Then ask for two situations it should distinguish. The phrase “the evidence establishes that” can end at a finding in one book and open into a chain of rules in another. The words alone settle neither the depth of the chain nor the standard of proof.

| What changes | Where it belongs | Example |
| --- | --- | --- |
| The meaning of an operation for every book | [Kernel](kernel.md) | Negation, quantification, integer comparison, the least solution of recursive clauses |
| A reusable relation with explicit prerequisites | [Library](../library/) | Strict order on one numerical clock, support from an admitted source |
| A provision or its stated definition | [Source book](../cases/) | The ground for presuming consent, the effect of failing to establish either order of death |
| A reading or convention added to make the text determinate | [Interpretation](../examples/parts/) | Whether a disputed claim can be accepted, whom a rejection must reach |
| The events, available reports or independent judgments in a case | Record | Who spoke to whom, whether a letter is admitted, whether the delay is reasonable |
| The question being asked or the information available to a chooser | Query | Whether the result holds for every finding, which reports suffice for a decision |
| The language or order in which roles are mentioned | [Vocabulary](../views/) | “A is older than B” and “B is younger than A” |

A legal definition can be shared across many books and still belong to one enactment. Include that enactment as a book so its grounds and authority remain identifiable. A proof standard explicitly stated by a provision likewise belongs there. The standards below are illustrative choices. Nothing in the shared evidence rules chooses one.

## Follow one phrase

The [short book](../cases/survivorship/rules.law) asks for `established(Person, Person)`. The [expanded book](../examples/parts/survival.parts) supplies a definition of that relation. The original clauses stay in their own file.

```text
book ../../cases/survivorship/rules.law
interpretation order-of-death.law
interpretation unopposed.law
library ../../library/evidence.law
library ../../library/order.law
record accident.law
supply established
```

Run these commands from the repository root after `lake build`.

```sh
law=.lake/build/bin/law
a=examples/parts/survival.parts
b=examples/parts/alternative.parts
"$law" trace "$a" survived
"$law" why "$a" 'supported(HusbandLast)'
"$law" distinguish "$a" "$b" 'survived(wife,husband)'
```

The [log](../examples/parts/accident.law) supports the assertion that the husband died last. A letter disputes it. Neither source asserts that the wife died last. The letter can defeat a finding without establishing its converse.

| Question | Require unopposed support | Accept any support |
| --- | --- | --- |
| Did the wife actually survive? | `?wife_later` | `?wife_later` |
| Do admitted sources disagree about the husband's survival? | `?letter_admitted` | `?letter_admitted` |
| Is the husband's survival established? | `¬?letter_admitted` | always |
| Is the wife's survival established? | never | never |
| Does the wife count as having survived? | `?letter_admitted` | never |

The [reading copy](../views/README.md) lets you select “survived” inside “the evidence establishes that A survived B”. This mentions the very same proposition tested by comparing death times. The evidence rule can discuss the proposition without testing its truth. The words “the law deems that” lead to a third relation, `survived`, which records the legal consequence.

The last two rows differ through the original age-based ground. Changing the standard changes the last answer exactly when the letter is admitted. Changing the actual order alone has no effect on that answer in this model. The sources are held fixed.

The [evidence library](../library/evidence.law) takes positions and admission as separate inputs. Affirming, denying, doing both and remaining silent are distinguishable. `Issue` is a finite set of names. A local relation gives each assertion its content. For survival it names an ordered pair of people. In the [flight example](../examples/parts/flight.parts) it concerns a flight. That example assumes proof of the named storm suffices for the exception. The same support rules work in both examples. They neither interpret arbitrary propositions nor infer that a report is true.

## Follow a time comparison

[Order](../library/order.law) defines `before(u:Time,v:Time)` by `u < v` on a shared scale of natural numbers. Equal times fail. The choice of events, clock resolution, ties and any calendar conventions belong with the use of that comparison.

- In [registration](../examples/parts/charges.parts), a simultaneous entry and a later entry both fail the old test. A new question separates them. There is exactly one completion. If two purchasers can complete at different times, `registered_before_completion(c)` loses information needed by the original clause. Add a purchaser or transaction argument and revisit the clause.
- In [gifts](../examples/parts/gift.parts), the recipient tells a third person she rejects the gift. The example requires a communication to the donor after learning of the gift. A separate judgment supplies reasonableness. The [original presumption](../cases/il-gift/rules.law) can hold even when the recipient never expressly accepts. The model makes no inference about her private intention.

A finer definition earns its place when a useful question separates two situations that previously looked the same. Stop at an input when a further distinction requires a new source of information. Declare the remaining boundary. For example, the gift record uses a closed list of intervals judged reasonable and varies the relevant entry. Omitting that entry would count against timeliness. Use an explicit open finding when the judgment is unsettled.

## How to assemble and test

A `.parts` file lists ordinary text fragments, one per line. Paths are relative to the manifest. Append `lexicon PATH` to a part to select its keyword spellings. Blank lines and `#` comments are allowed. Paths are whitespace-delimited. There are no nested imports.

- A `book` can contain the full notation. A `library` declares each relation it uses and carries no evidence or assumptions. An `interpretation` may add rules and assumptions. A `record` supplies domains, evidence and assumptions. These labels document the author's allocation of responsibility. They cannot verify attribution.
- Names share one namespace. Each domain, input, definition and clause label has a single declaration. An input and a definition may share a name only with an explicit `supply NAME` and identical ordered argument types. Supplying a definition replaces the whole input, including its omission policy. Existing evidence or assumptions on that input block replacement. There is no priority by file order.
- `trace` follows possible references through clauses, coverage and aggregates. A repeated relation is marked ↩. `why` follows live grounds for a tuple. `check` validates the assembled book, including missing rows and cycles. `source` and `publish` flatten it to a single book. Keep the manifest to recover the file boundaries. `inspect` includes the origins separately.

[Test the handoff](../Tests.lean) by evaluating the detailed book, passing the supplied tuples as facts to the old book and comparing every old conclusion and clause application, witnesses included. The five examples exercise 31 admissible assignments, including provider answers. This checks preservation on the tested records. It does not show that every old record can arise, that the supplied definition is legally justified, or that arbitrary replacements preserve behavior. Test the new distinctions separately and swap a disputed definition with `distinguish`.

## Where to look next

The nineteen primary `cases/*/rules.law` files contain 133 input declarations and 104 defined relations, counting each book separately. This inventory suggests a question for each book. Only the four linked examples above have an assembly here.

| Book | Question to uncover | Candidate location |
| --- | --- | --- |
| Survivorship | Can a contrary report defeat proof without proving the converse? | Shared source positions and a local standard |
| EU flight | Can the storm occur without sufficient proof? | Shared evidence and a flight-specific claim |
| Gift | Did the rejection reach the right person in time? | Directed communication, local timeliness, original presumption |
| Land charges | Did registration coincide with completion? | Shared order and a transaction clock |
| CISG formation | Can a message sent before a deadline arrive after it? | Send and receipt events, then local calendar rules |
| Agency | Who had learned of termination when the agent acted? | Person-specific notice history and a local knowledge test |
| Nullity | Which event starts the three-year period? | Calendar arithmetic and a provision selecting the start |
| Amendment | Would a different deadline or denominator change ratification? | Shared arithmetic and locally chosen dates and voters |
| Contingent election | Whose absence changes the denominator? | Roster and participation facts, denominators in the book |
| Tidewater | Is there agreement on a result without agreement on any reason? | Per-question votes and two distinct aggregations |
| Subsidiary | Whose votes count when shares are held on another's behalf? | Holding relationships and a local attribution rule |
| Appropriation | Which debts tie on one criterion and differ on the next? | Shared comparisons and book-specific priority |
| Recusal | Did disclosure precede a waiver and reach the relevant parties? | Shared event order and local waiver conditions |
| Hearsay | For which purpose was a statement offered? | Explicit assertions, purposes and the book's scope |
| Preemption | Can one action satisfy two requirements at once? | Shared action identity and separate duties |
| Overtime | Does a change in grouping alone change the exemption? | Alternative readings of the list |
| Collision rules | Does doubt affect the duty when the underlying risk is absent? | Distinct observations and book-specific consequences |
| HTTP preconditions | Does a field occur but fail its test? | Message record, field evaluators and ordered checks |
| Chess | Can the same board have different remaining rights? | Event history and a book-specific state comparison |
