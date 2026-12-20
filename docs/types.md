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

**Check what ran.** An [empty contract](review.md#a-contract-can-succeed-with-no-obligations) currently exits successfully on every backend. Compare the selected files, declarations and reported properties with the client's intended checks. Signature count alone can mislead in both directions. An interface can require no properties, and a contract containing only properties can report `matched 0 signatures`. For example, reference verification of `examples/challenges/dispatch.parts` should check `unique_custody` on three tuples and `signed_release` on two.

The [delivery contract](../examples/typed/delivery.contract) checks uniqueness and coverage separately. Delete 15 from the possible charges and the book is still well typed. The missing amount prevents the rule from deriving any charge in the later record. The verifier reports

```text
matched 2 signatures
verified unique on 4 tuples in all admissible records
contract failed at covered(Ada, Bo, Box) on [?later=true]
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

Loading checks signatures and types. Run `law verify BOOK` to evaluate **all** inherited, local and library contracts in the supplied scenario. Failed properties leave counterexamples available to ordinary queries. `law verify BOOK FILE` selects only that file. Exporting flat source omits manifest obligations, so keep the original manifest when auditing a composition.

For example, [keys.parts](../examples/challenges/keys.parts) requires a single custodian at each tick. [Dispatch](../examples/challenges/dispatch.parts) adds a check on who signed a release. A second simultaneous grant can give two people custody even though every release has an authorized signature.
