# What does the checker know?

Take [delivery charges](../examples/typed/delivery.law). A sender delivers a parcel to a recipient. The charge starts only after one day of grace. Once it applies, the sender owes five crowns for each day since day 1, including the grace day. The two records put delivery on day 3 or day 4.

```sh
law=.lake/build/bin/law
book=examples/typed/delivery.law
"$law" types "$book"
"$law" types "$book" '5:Rate * (4:Date - 1:Date)'
"$law" value "$book" '5:Rate * (4:Date - 1:Date)'
"$law" verify "$book" examples/typed/delivery.contract
```

The second command reports `crown`. The third returns `15  always`. The last verifies two properties of the book, including what happens when the delivery date changes.

| Question | Where it is answered |
| --- | --- |
| Which objects can fill a position? | A finite domain and the role at that argument position |
| What can be added, compared or measured? | The units and axes declared for those domains |
| Is delivery an event? Is a charge an obligation? | The categories the author assigns and a consumer can require |
| Which noun controls the verb? | A vocabulary entry in each language |
| Does each late delivery incur exactly one charge? | An independent property checked against the admissible records |

## Objects and positions

```text
type Person = Ada, Bo
kind Person = Entity
role Sender = Person
role Recipient = Person
type Parcel = Box
kind Parcel = Entity
input delivered(sender:Sender, recipient:Recipient, parcel:Parcel, on:Date) closed
category delivered = Event
```

`Sender` and `Recipient` each range over the same people. A rule with `s:Sender` and `r:Recipient` can ask `s = r`. It cannot call `delivered(r,s,p,t)`. The error names the rule, clause and argument, with the actual and required types. To use a person in a different role, introduce that role and join on identity. A constant such as `@Ada` can fill either position. Whether Ada actually sent the parcel is a question for the evidence.

Use plain `Person` for both arguments when interchanging them is a meaningful operation in the rule. Field names alone document the order. The role types enforce it. A role refers directly to a declared domain and has no separate roster. Extending the domain extends all its roles.

The underlying domain is the role's *carrier*. In the [symmetry experiment](../experiments/symmetry), exchanging Ada and Bo in `Person` exchanges them in every sender and recipient position as well. A parcel called Ada keeps its name because it belongs to a different carrier.

`kind` makes a domain opaque to arithmetic, even if its identifiers happen to be digits. The names in `kind` and `category` are the author's vocabulary. Distinct domains of kind `Entity` keep distinct identities. Categories classify relations and default to `Proposition`. A consumer can require `Event` or `Obligation` in a contract or on an input replaced by `supply`. Each relation still answers a Boolean question in a given record. The book must define what an obligation entails and how it ends.

A reader can inspect these annotations in the [structured fragment](../views/interface.md#read-a-fragment-without-a-case)
without first providing all the people and parcels. Run
`"$law" structure "$book"` to see the explicit roles and categories
under `types`. Use `"$law" types "$book"` for a checked interface.

### Same arguments, different questions

In this [fictional depot](../examples/typed/status.law), the custodian can
lose a ring even if a special regime puts it outside the depot rules.
Compare three questions about that ring.

| Question | Meaning in this book | Category requested by the client |
| --- | --- | --- |
| `involuntary_loss(i)` | The custodian no longer controls the item and did not give it up | None requested |
| `in_scope(i)` | No special regime governs the item | `Applicability` |
| `lost_property(i)` | The item counts as lost property under the depot rules | `Classification` |

All three take an `Item`. Each is a conclusion in its own definition.
The first two also serve as premises in the third. Their role in a
particular clause changes while the questions keep their meanings.
The [client](../examples/typed/status.contract) requires categories on
two of the three questions. It checks the implications between the
answers separately.

```sh
law=.lake/build/bin/law
depot=examples/typed/status.law
"$law" verify "$depot" examples/typed/status.contract
"$law" preserve "$depot" lost_property --from involuntary_loss in_scope
"$law" preserve "$depot" involuntary_loss --from in_scope lost_property
```

The final command exits 2. Two records agree on both legal answers and
disagree on the loss. Outside scope, the legal classification is false
in both. The loss still matters if the exception is repealed.
This is a finite instance of the [observation test](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/Normative/Observation.lean#L16-L30).

Try removing `in_scope(i) and` from the definition. The interface still
matches. The property `confined` now fails for a lost ring under a special
regime. Moving the test to [`when`](books.md#coverage) is a different
change. Outside scope the provider can answer either way. That fails
`confined` too. The [regression](../checks/test-backends.py) checks the
counterexamples on each backend.

Use a category when another component needs to check the kind of
answer supplied. A book can use one claim both to classify a transaction
and to select the transactions governed by a later provision. That use
alone calls for no new category. A category also leaves open the choice
between “the rules apply to the item” and “the item is subject to the rules”.

## Quantities

```text
point Date = day
unit Days = day
unit Rate = crown / day
unit Amount = crown
```

These declarations annotate existing numeric domains. Each unannotated numeric domain has a unit with its own name. When migrating a book, give compatible columns a common unit explicitly, even if they contain different candidate values. Use `unit Votes = 1` for a column to be compared directly with a count.

| Expression | Result |
| --- | --- |
| `1:Date + 1:Days` | A point on the day axis |
| `4:Date - 1:Date` | Three days |
| `5:Rate * (4:Date - 1:Date)` | Fifteen crowns |
| `size Sender` and `count a:Amount (…)` | Dimensionless integers |
| `sum a:Amount (…)` | Crowns |
| `1:Date + 4:Date`, `2 * 1:Date` | Rejected operations on points |
| `1:Days < 5:Amount` | Incompatible comparison |

Use spaces around subtraction to keep hyphenated names intact. Products bind more tightly than additions and differences. The checker cancels equal unit factors in products. The slash in a unit expression denotes a denominator. Numerical division, currency conversions and calendar conventions require their own rules. A date encoded as `yyyymmdd` supports ordering, but its integer difference does not count days. For elapsed days use consecutive day numbers.

An unmarked number can take its unit from an addition or a comparison. In a product it scales the other operand. Write `1:Days` to make the duration explicit. A measured literal may be outside the finite roster. A constant in a relation, or an identity test such as `a = @5`, requires domain membership. Computed values and differences use exact signed integers.

## Words and agreement

In the [vocabulary](../views/typed), the subject of the verb is the first argument of `owes`. The recipient is its second argument. Each language chooses the order of the words and the grammatical features it needs.

```text
noun role s | singular | feminine singular
verb owe | singular=owes, plural=owe | masculine singular=חייב, feminine singular=חייבת
owes | $1 [verb owe 1] $2 $4 for $3 | $1 [verb owe 1] לשלם לידי $2 את $4 עבור $3
```

The feature describes the wording of the noun phrase in this column. It asserts nothing about the person. A `noun value` entry works the same way for a named constant. Use `[adjective NAME SLOT]` with an `adjective` table for an agreeing adjective. Every argument still occurs exactly once as a numbered slot. In a short form the numbers refer to the visible arguments. Keep the wording inside a quoted claim fixed.

The reader recovers the logical arguments and checks the selected inflection against the sentence. Swapping the sender and recipient now fails the role check even if both have matching grammatical features. The [ledger](../views/ledger) rejects an edit from “amount A is payable” to “amount A are payable”. Literal words outside agreement markers remain fixed text. Someone who knows the language still needs to audit the dictionary, the chosen subject and the intended interpretation.

## Check promises independently

`law types BOOK` emits a reusable interface in the book notation. It can run before the evidence is complete. `law check BOOK` also validates the record and constructs the evaluation schedule. To write a contract, keep the declarations that a client requires. Omit a `type` line when the implementation may choose its roster. Retaining one requires the identical list. Input modes, field names, role types and their order must match the signatures you keep. A bare `define` requires an output.

The exported interface makes default units and predicate categories explicit. For `type Price = 1, 2`, the export includes `unit Price = Price`. A replacement declaring `unit Price = day` or `kind Price = Person` fails this contract, even if every relation has the same signature. In a handwritten contract you can omit the unit line to leave the interpretation open, or keep the unit and omit the roster to accept other prices.

Double quotes protect unit names that could be read as numbers or quotients. In `unit Rate = "Quantity/day" / "1"`, the numerator is a single axis named `Quantity/day` and the denominator is an axis named `1`. An unquoted leading `1` is dimensionless.

Each definition with clauses in the contract is a fresh property. It must hold for every tuple of its head in every admissible record of this book. Properties can use ordinary quantifiers, counts, other properties and comparisons across records. The contract cannot add evidence or assumptions. All provisions are enabled. The book's roster, evidence and assumptions bound this guarantee. As for ordinary questions, enumeration can report a resource limit.

Each supplied contract needs at least one declaration or property. A single `unit` line, a roster or a bare signature is enough. A comment-only or zero-byte file is an error, even beside a valid contract. The verifier names each selected source and lists its requirements. A contract with properties alone can report `matched 0 signatures`.

The [delivery contract](../examples/typed/delivery.contract) checks uniqueness and coverage separately. Delete 15 from the possible charges and the book is still well typed. The missing amount prevents the rule from deriving any charge in the later record. After the declarations, the reference verifier reports

```text
verified unique on 4 tuples in all admissible records
contract failed at covered(Ada, Bo, Box) on [?later=true] · tuple 2 of 4
```

The [impartiality contract](../examples/typed/impartial.contract) checks a whole enactment. Run it against the grant proposal with its personal preference.

```sh
"$law" verify examples/properties/grants.parts examples/typed/impartial.contract
```

Ada can receive the award when Bea with the same exam outcome and residence would be denied. A failure shows the tuple and relevant settings of the current record. An `across` expression evaluates its own alternative records internally. The CLI exits with 0 for success, 2 for a counterexample and 1 for an invalid request or evaluation error. Lean clients can inspect `Verification.properties` directly. [Symbolic verification](books.md#choosing-a-backend-for-checks) uses the same signature and property checks, including the restriction against supplying assumptions. It reports a counterexample per failing property or the evidence for an unsuccessful search.

### Checks inherited through composition

A `.parts` manifest can carry a separate file of obligations.

```text
include keys.parts
book dispatch.law
record signatures.law
contract dispatch.contract
```

Resolve each path relative to the declaring manifest. Use `contract FILE lexicon DICTIONARY` for a different keyword vocabulary. Write the properties against the assembled names, including any namespace and context arguments. Each contract sees only the assembled book and its own properties. A book cannot call the tests and one contract cannot supply an input to another.

Loading checks signatures and types. Run `law verify BOOK` to evaluate **all** inherited, local and library contracts in the supplied scenario. Failed properties leave counterexamples available to ordinary queries. `law verify BOOK FILE` selects **only that file**. The loader still checks the attached declarations and property types. The report lists the attached contracts whose properties it skipped. Exporting flat source omits manifest obligations, so keep the original manifest when auditing a composition.

For example, [keys.parts](../examples/challenges/keys.parts) requires a single custodian at each tick. [Dispatch](../examples/challenges/dispatch.parts) adds a check on who signed a release. A second simultaneous grant can give two people custody even though every release has an authorized signature.

### Can the trigger occur?

An implication holds whenever its premise is false. If an audit also needs a scenario that exercises the rule, add a separate property. The [dispatch rule](../examples/challenges/dispatch.contract) requires an authorized signature whenever a parcel is released. The [extra check](../examples/challenges/reachable.contract) asks whether release is possible for **each** parcel.

```text
define release_possible(x:Parcel)
  under "Exercise each parcel" if across some record (released(x))
```

```sh
law=.lake/build/bin/law
"$law" verify examples/challenges/reachable.parts
"$law" verify examples/challenges/blocked.parts
```

The first book admits a release of tea and a release of rice. They may occur in different records. In the second book an [assumption](../examples/challenges/blocked.law) excludes the only possible signature for rice. Both original properties still pass. The extra check fails at `release_possible(rice)` with exit 2. Use `across some record (some x:Parcel (released(x)))` in a nullary property if a single example for **any** parcel suffices.

### Keep a reviewed list of obligations

```sh
law=.lake/build/bin/law
book=examples/challenges/dispatch.parts
"$law" verify "$book" --json > .lake/dispatch.verify.json
python3 -m json.tool .lake/dispatch.verify.json
"$law" --backend diagram verify "$book" --expect .lake/dispatch.verify.json
```

Review the inventory before accepting it. `--expect FILE` takes a saved report or just its `obligations` array. It checks the selected contracts before search. Removing a property from a nonempty file, losing a signature, or changing a roster while keeping the same number of people all give exit 1. Selecting just `dispatch.contract` against this inventory also fails because it omits the inherited custody check.

Each entry separates explicit `declarations` from the `observed` interface and lists the typed heads and tuple counts of its `properties`. The observed interface records the ports required or directly referenced by the contract, their categories, and the relevant roles, carriers, units and rosters. This optional comparison can therefore detect a change of carrier even for a contract that allows the book to choose its roster. It respects contract boundaries and repeated attachments. Moving a file, reordering properties or switching backends leaves the inventory unchanged. It does not pin clause bodies, assumptions or evidence. Retain the reviewed sources for those comparisons.

For example, two [voting rules](../examples/decision/README.md#can-a-longer-list-leave-the-registrar-less-informed) both check properties named `sound` and `complete`. The inventory can agree even when one checks a strict majority and the other accepts a tie. Inspect `concepts` and test the tie independently in the client.

For an example, [exclude split votes at the trust](../examples/decision/README.md#can-a-contract-pass-because-records-disappeared). The inventory stays the same and the contract now passes. Comparing admission shows that the change removed six records, each of which left the registrar with no permitted action.

On every backend, `--json` emits a `law.verify/1` report. When a `verify` request omits the book or supplies an option in its place, the error names the `arguments` stage and `book` is null. A completed report includes the backend, selection (`attached` or `explicit`), skipped sources and one result in `contracts` for each entry of `obligations`, in the same order. Match properties within an entry by name. The typed head determines `tuples`. Before searching a property the verifier checks that each tuple of its head occurs exactly once. It stops at the first failing tuple of each property, so `checked` counts the tuples actually tested, including that failure. A non-null `failure` contains the tuple and the focused settings replayed on the linked model. A failure of an `across` property shows the current record at which the quantified claim is false.

| Status | Exit | Meaning |
| --- | --- | --- |
| `verified` | 0 | All selected declarations matched and every property tuple passed. |
| `counterexample` | 2 | At least one property failed. Check each property's `failure`. |
| `error` | 1 | See the top-level [failure report](amendments.md#failure-reports) and `diagnostic`. No completed verification is reported. |
