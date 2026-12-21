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

See [Does the book mean what the reader thinks it means?](formalization.md) for tests of a duty, two ways of performing it and a second rule that reuses one of the acts.

## What counts as other law?

A provision can ask about another source without naming it. Give the reference an identity and fix the sources, versions, matter and dates it ranges over. Keep catalogue completeness separate from the availability of an executable interpretation. A known exception can decide the search even when the catalogue is incomplete. A missing outside answer must remain visible when it could change the result. See [references to other law](../library/environment/README.md) and [the worked examples](../examples/environment/README.md).

## What counts as the same matter?

Separate the **occurrence** from the **question about it**. Two remedy claims can share one breach. The answer about enforcement can change while the answer about damages stands. First decide which facts must travel together. Then identify the narrowest conclusion affected by the reference.

* Where a statute already accepts distinct exclusions, supply the one it asks for. The [loan interpretation](../examples/issues/loan-scope.law) has separate references for the common basis of a file, enforcement and damages. All use the same file.
* Where the statute has one applicability input, give it a context when two applications can differ. In the [civil assembly](../examples/issues/israel/civil.parts) the same lease supports a classification and a repair question. The lease facts are shared. The [special-rule test](../examples/issues/israel/defaults.law) can vary by purpose. Export the classification from its intended context even when another rule needs it to decide repair.
* When a second book has its own names, explain how the two rosters correspond. Use a common key for a mandatory join. An [open correspondence](../library/correspondence/README.md) preserves uncertainty about a pair and shares that uncertainty across questions. An exhaustive list of legal sources alone cannot establish which agreement is the subject of a claim.

Test a change to one ground while observing an independent ground on the **same** facts. Then omit the link and inspect the dependencies. The [five-book replay](../examples/issues/README.md#replay-the-linked-statutes) also checks a change of classification that should propagate through two statutes.

## What can stay implicit?

Take “the ring was delivered”. There are several ways to make that precise.

| Situation | What the law can refer to |
| --- | --- |
| One donor and donee fixed for the whole case | A local fact about the ring |
| Each item identifies a unique pair | Look up the two people, then check the actual handover |
| A donor might give the same item to different people | Carry the parties and item together through the rules |
| The same people might transact over the same item twice | Include an occasion or transaction identifier if the difference matters |

The [single-pair-per-item example](../examples/parts/responses.law) enforces uniqueness and joins the designated people to the handover. The [multiple-pair example](../examples/contexts/gifts.parts) keeps the people as arguments. In the latter the record says who physically handed the item to whom, and separately who proposed a gift. This example requires a direct match. An intermediary would need another account of qualifying delivery.

A namespace distinguishes two declarations. A context identifies which people, hearing or other values a rule is being applied to. The [context transformation](../Law/Context.lean) gives a local book explicit leading arguments. For example, `within donor:Person donee:Person` carries the same pair through local inputs, conclusions, coverage, recursive calls, quantifiers and aggregates. A rejection goes from the donee to the donor. It can only defeat the presumption for the matching pair. A local assumption must hold in every context.

### Which facts change with the question?

| Manifest ending | What gets a separate input cell for each context? | A newly declared input will be |
| --- | --- | --- |
| `within hearing:Hearing` | Every local input | Separate |
| `within donor:Person donee:Person sharing listed` | Every local input except `listed` | Separate |
| `within purpose:Purpose varying exception` | Only `exception` | Shared |

The [gift example](../examples/contexts/gifts.parts) shares special-law coverage by item and written form by document. Which undertaking the document records depends on the donor and recipient as well as the undertaking ID. In the [five-book example](../examples/issues/israel/civil.parts), the same transaction is considered twice. Only the search for a competing provision changes with the question. Decide whether a newly introduced fact should follow the default. Sharing a fact gives it one cell even when its value is missing. Separate cells can still depend on the same named finding.

Both lists use input names as written inside the fragment or [library template](../library/README.md#carry-the-context-through-a-shared-definition). Defined relations always receive the whole key. Pick fresh role names for the key. An occurrence of `stage` in the original rule cannot silently acquire its meaning from `within stage:Stage`. Put a stage-specific judgment in a varying input and supply it from outside.

External calls retain their own signatures. Observations in a record use full arguments. The expansion takes the product of the context domains. Restrict a question to proposed transactions if other combinations have no significance. Use `source` to see the full law.

The [hearing example](../examples/contexts/hearings.parts) puts the original rules under `within hearing:Hearing`. The request identifies both a hearing and a statement. A request in the second hearing cannot trigger the duty at the first. A request concerning testimony cannot trigger it for the warning. The shared performance definition and its contract receive the same key. Tests compare the full law with 48 individual gift cases and 256 individual hearing cases, including the clause applications and coverage choices.

**Short wording** is a separate operation. It can omit the pair in one sentence when its heading supplies exactly those roles. Both readings recover the full book, including the argument order. See the [printer and reader example](../views/README.md#shorten-a-sentence).

### Can another rule ask the wrong question?

Two applications can have exactly the same types. To check which one another part may rely on, list the permitted conclusions and their context values in the manifest.

```text
book lease.law as lease within purpose:Purpose varying exception
expose lease.tenant at principal
expose lease.must_repair at repairs
```

An outside rule may call `lease.must_repair(@repairs,l)`. Calling it with `@principal` or a variable fails during assembly, even under a guard that would never fire. Inside the lease fragment, the repair test can still depend on any local definition at the same key.

* The first `expose` for a contextual fragment or library instance closes the list of its callable results. Other fragments, including ones with the same namespace, keep their own policies. Without any entry the original interface stays open.
* Give one literal per context role in declaration order, without `@`. Repeat the directive for each permitted tuple. Each external call must use a listed tuple literally. This check also covers assumptions, coverage guards, clause applications and calls made through library bindings.
* Inputs remain available. Queries and diagnostic contracts can still compare all contexts and inspect internal results. `trace` shows the declared entries. A flattened `source` file retains the calls and their arguments. Keep the manifest to check future edits against the boundary.

## Can a record discard a role?

```sh
law=.lake/build/bin/law
g=examples/contexts/gifts.parts
"$law" forget "$g" completed delivered.receiver
"$law" forget "$g" handed_over delivered.sender delivered.receiver
"$law" forget examples/contexts/hearings.parts instruct timely_request.hearing
```

The first command finds two handovers by Ari. The ring reaches Noa in one and Dan in the other. Dan rejected the proposed gift. The other recorded facts agree. Keeping only sender and item loses the answer about completion. For the second question, knowing that someone handed over the item suffices. The third command finds two timely requests made at different hearings.

`forget` performs a read-only experiment. It projects each affected input table onto the remaining columns, merging identical rows. Dropping every column retains whether the relation has any rows. It keeps every other input and the relevant provider choices fixed, with provisions enabled. Within each group of identical summaries it compares **all tuples of the selected result relation**. A difference is a witness that no function of those summaries can recover that result. Agreement is relative to the admitted records and the question. A book with only one fixed record cannot reveal what would happen if an omitted role varied. The experiment cannot discover a role that was never represented.

For example, `"$law" forget examples/challenges/dispatch.parts released signed.actor` compares two signatures on the same parcel at the same time. An unrelated open cell can double both the number of records and the number of summaries without changing the result. The checker counts such independent factors separately when their value is directly visible in the retained evidence. It keeps the dependencies of the result, assumptions, affected tables and compound observations in the enumeration. Repeated copies of a single finding count once. The parameter limit applies to the remaining enumeration. [Symbolic checks](books.md#choosing-a-backend-for-checks) can search for a pair without computing either count. Use `law --backend sat forget BOOK RESULT INPUT.ROLE` for a wide record or `law --backend diagram forget BOOK RESULT INPUT.ROLE` for nested alternatives. The text view can abbreviate shared false settings. Use `--json` for the complete pair.

## Follow one phrase

The [short book](../cases/survivorship/rules.law) asks for `established(Person, Person)`. The [expanded book](../examples/parts/survival.parts) supplies a definition of that relation. The original clauses stay in their own file.

The manifest connects two [named concepts](../library/README.md). The evidence library computes support and opposition. The proof standard consumes those outputs. This excerpt selects the standard.

```text
use unopposed.lib as proof expect example.unopposed@1
bind proof.Issue Issue
bind proof.supported evidence.supported
bind proof.opposed evidence.opposed
```

Run these commands from the repository root after `lake build`.

```sh
law=.lake/build/bin/law
a=examples/parts/survival.parts
b=examples/parts/alternative.parts
"$law" trace "$a" survived
"$law" why "$a" 'evidence.supported(HusbandLast)'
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

[Order](../library/order.law) defines `before(u:Time,v:Time)` by `u < v` on a shared scale of natural numbers. Equal times fail. In the expanded books the local name is `clock.before`. The choice of events, clock resolution, ties and any calendar conventions belong with the use of that comparison.

- In [registration](../examples/parts/charges.parts), a simultaneous entry and a later entry both fail the old test. A new question separates them. There is exactly one completion. If two purchasers can complete at different times, `registered_before_completion(c)` loses information needed by the original clause. Add a purchaser or transaction argument and revisit the clause.
- In [gifts](../examples/parts/gift.parts), the recipient tells a third person she rejects the gift. The example requires a communication to the donor after learning of the gift. A separate judgment supplies reasonableness. The [original presumption](../cases/il-gift/rules.law) can hold even when the recipient never expressly accepts. The model makes no inference about her private intention.

“In due time” can itself be a question. A common cutoff might take just `due(time)`. In the [timing example](../examples/parts/judgment.law), `due(item,time)` looks up when the recipient learned of the gift and uses a separate assessment of the interval. The [alternative](../examples/parts/deadline.law) allows one time unit after learning, an illustrative rule. At time 3 the apartment is still within that window and the ring is outside it. The [multiple-pair version](../examples/contexts/rejection.law) includes both parties in the timing question.

A finer definition earns its place when a useful question separates two situations that previously looked the same. Stop at an input when a further distinction requires a new source of information. Declare the remaining boundary. For example, the gift record uses a closed list of intervals judged reasonable and varies the relevant entry. Omitting that entry would count against timeliness. Use `vary` when the record can name the unresolved judgment. Declare an `open` input when every omitted row should await a separate answer, as in [the reasonable-time test](../cases/cisg-formation/rules.law).

## Link two statutes

The [first statute](../examples/statutes/first.law) and [second statute](../examples/statutes/second.law) both define `effective()` under `1 commencement`. Give each a name in the [manifest](../examples/statutes/independent.parts).

```text
book first.law as first
book second.law as second
record findings.law
terms statutes.terms
```

The [record](../examples/statutes/findings.law) says the first was published and leaves the second commencement order unsettled. With the order absent only the first statute is in force. With the order present both are. The first answer has the same ground either way.

```sh
law=.lake/build/bin/law
d=examples/statutes
"$law" why "$d/independent.parts" 'first.effective()'
"$law" why "$d/independent.parts" 'second.effective()'
"$law" ask "$d/independent.parts" 'second.effective()' --without 'first.1 commencement'
```

In a different [assembly](../examples/statutes/linked.parts), the [transition rule](../examples/statutes/link.law) makes the second commencement depend on the first statute taking effect. The manifest adds `interpretation link.law as second` and `supply second.commenced`. The rule can call `first.effective()` directly. Both original statutes stay intact. Publication is now a finding in [the first statute's record](../examples/statutes/publication.law).

```sh
"$law" trace "$d/linked.parts" second.effective
"$law" why "$d/linked.parts" 'second.effective()'
"$law" ask "$d/linked.parts" 'second.effective()' --without 'first.1 commencement'
"$law" inspect "$d/linked.parts" he @
```

The linked answer depends on `?first.gazetted`. Disabling the first commencement clause now defeats the second as well. `trace` shows the interpretation supplying the input and the files behind it. `inspect` retains each part's file and name alongside the generated text.

### Which names change?

- Use `as NAME` on a book, interpretation, record or plain library. The name is a single identifier without dots. Parts with the same name contribute to the same namespace. A `use` instance needs a different name. Put `as` and any `lexicon FILE` before `within`.
- Domains, role types, inputs, definitions, labels and named findings become local. Assumptions, coverage guards, evidence and references follow them. Values and role variables keep their spelling. An implicit numeric unit follows its domain. Explicit currency and calendar axes keep their names unless they refer to a local implicit unit.
- Names resolve across all parts, in either load order. A declaration such as `section.one` in `second` becomes `second.section.one`. A dotted reference with no local declaration already names an external declaration, such as `clock.before`. A bare reference always stays local. For `applies`, use the local label on a local head and the full label on an external head, as in `applies "first.1 commencement" first.effective()`.
- An unnamed record can assign `first.published()` and `second.commenced()` to the same finding deliberately. Two named records using the same local finding name get independent findings. Assumptions from **all** parts restrict the joint record. An inconsistent component still rejects the assembly.
- Use assembled names in queries, contracts, `supply`, `extend`, library bindings, readings and [wording](../examples/statutes/statutes.terms). In `within owner:Person sharing listed`, the context type `Person` comes from the enclosing manifest and `listed` names an input of the fragment. Qualification adds no arguments.

## How to assemble and test

A `.parts` file lists ordinary text fragments and bindings, one per line. For parameterized imports use [`use`, `bind` and `terms`](../library/README.md#bind-it-in-a-manifest). Paths are relative to the manifest. Append `lexicon PATH` to a part to select its keyword spellings. Blank lines and `#` comments are allowed. Paths are whitespace-delimited. A descriptor refers to ordinary files. Different libraries connect through the manifest.

`include PATH` inserts another manifest at that point. Each directive resolves paths relative to the file that declares it, including terms, readings, libraries and lexicons. The combined assembly shares a namespace and is checked once, so a [shared rule](../examples/challenges/keys.parts) can leave domains for a [client](../examples/challenges/dispatch.parts) to supply. Inclusions can nest. A cycle fails and including the same declarations twice produces the ordinary duplicate declaration error. Use `book PATH as NAME` to qualify a single fragment.

- [`readings FILE`](readings.md) attaches the source, competing positions and their formal bindings. Several questions can refer to one passage.
- [`contract FILE`](types.md#checks-inherited-through-composition) attaches checks against the assembled book. Run `verify BOOK` to evaluate all inherited and local properties.
- A `book` can contain the full notation. A `library` declares each relation it uses and carries no evidence or assumptions. An `interpretation` may add rules and assumptions. A `record` supplies domains, evidence and assumptions. These labels document the author's allocation of responsibility. They cannot verify attribution.
- A record can declare a whole domain for rules that leave it unspecified. To add members to a domain already declared elsewhere, put just the new members in a record and add `extend NAME` to the manifest. [The ratification manifest](../cases/us-amendment/ratifications.parts) adds states and a comparison date. Each extension needs one existing domain, one record declaration and disjoint values. The source printer publishes the merged domain. The extra values participate in every use of the type, including `size` and `every`.
- Plain fragments share one namespace. A named library instance reserves its own prefix. Apart from explicit domain extensions, each domain, input, definition and clause label has a single declaration. An input and a definition may share a name only with an explicit `supply NAME` and identical ordered argument types. A named input column also requires the same role name at that position. Supplying a definition replaces the whole input, including its omission policy. Existing evidence or assumptions on that input block replacement. There is no priority by file order.
- `trace` follows possible references through clauses, coverage and aggregates. A repeated relation is marked ↩. `why` follows live grounds for a tuple. `check` validates the assembled book, including missing rows and cycles. `source` and `publish` flatten it to a single book. Keep the manifest to recover the file boundaries. `inspect` includes the origins separately.

[Test the handoff](../Tests/Composition.lean) by evaluating the detailed book, passing the supplied tuples as facts to the old book and comparing every old conclusion and clause application, witnesses included. Six single-input assemblies under `examples/parts/` exercise 39 admissible assignments, including provider answers. The [lost-property assembly](../examples/parts/lost.parts) supplies the abandonment assessment, the return test per finder and the receipt relation per item and recipient. It checks all 1,024 settings of its example record. This checks preservation on the tested records. It does not show that every old record can arise, that the supplied definition is legally justified, or that arbitrary replacements preserve behavior. Test the new distinctions separately and swap a disputed definition with `distinguish`.

## Where to look next

The 22 primary `cases/*/rules.law` files contain 160 input declarations and 136 defined relations, counting each book separately. This inventory excludes the optional providers in other files. It suggests a question for each book. The examples above expand selected boundaries.

| Book | Question to uncover | Candidate location |
| --- | --- | --- |
| Survivorship | Can a contrary report defeat proof without proving the converse? | Shared source positions and a local standard |
| EU flight | Can the storm occur without sufficient proof? | Shared evidence and a flight-specific claim |
| Gift | Did the rejection reach the right person in time? | Directed communication, local timeliness, original presumption |
| Land charges | Did registration coincide with completion? | Shared order and a transaction clock |
| CISG formation | Can a message sent before a deadline arrive after it? | Send and receipt events, then local calendar rules |
| Lost property | What justifies presuming abandonment because of low value? | Observations about the item and a separate judgment |
| Withdrawal | Did a message reach the intended person? | Addressed events and a delivery rule |
| Knesset | Does the proposal change an entrenched section? | A characterization of the proposal distinct from the vote count |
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
