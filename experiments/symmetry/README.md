# Exchanging names in a finite book

This experiment takes a book or assembly, a type, one or more result relations and optionally a list of fixed names. [Check.lean](Check.lean) writes an expanded book with three ordinary questions. Read or edit the generated clauses with the usual tools. The evaluator has no special rule about symmetry.

```sh
lake build
law=.lake/build/bin/law
lake env lean --run experiments/symmetry/Check.lean examples/properties/grants.parts Person proposed > .lake/grant-audit.law
"$law" ask .lake/grant-audit.law 'symmetric()' --vary 'Named award' --vary Residence
"$law" why .lake/grant-audit.law 'lost_answer()'
"$law" ask .lake/grant-audit.law 'breach()' --vary 'Named award' --vary Residence
```

The answers to the two provision queries are `¬§Named award` and `(§Named award ∨ §Residence)`. The [charter](../../docs/properties.md) asks a stronger question in this example.

```sh
lake env lean --run experiments/symmetry/Check.lean examples/properties/brothers.parts Person king --fix John > .lake/royal-audit.law
"$law" ask .lake/royal-audit.law 'symmetric()'
```

| Input to the experiment | Movable names | Result |
| --- | --- | --- |
| `opening.parts` | All | Even with identical facts, exchanging John and Ari loses the founding title. |
| `brothers.parts` | Everyone except John | Both birth orders are admitted and the title follows the older brother. |
| `brothers.parts` | All | There is no corresponding record with another father. The missing comparison is observable. |

## What is checked

For each transposition of two movable names, align the entire input record with its image. This includes negative answers and closed defaults. Truth values are compared after evaluating the evidence, so the spelling of a finding is irrelevant. The enactment and its provision switches stay fixed. Each selected output tuple is compared with its image under the same exchange.

The exchange follows the underlying domain (the carrier) at every input and output position. Given `role Sender = Person` and `role Recipient = Person`, selecting any of these three names exchanges the same people in all three positions. A separate domain such as `Site` stays fixed even if its values have the same spelling. For example, an exchange of Ada and Bo takes `sent(Ada, Bo, Ada)` to `sent(Bo, Ada, Ada)` when the last argument is a site.

- `missing_record()` holds at a record if some required image has no admissible counterpart.
- `lost_answer()` holds at a record if a true tuple becomes false in some counterpart. Use `why` to see the exchange and tuple. For the reverse direction, start at the other record. Each exchange is its own inverse.
- `symmetric()` requires both tests to be false in every admissible record. A failed closure test alone identifies a limitation of the record space. It supplies no example of unequal treatment.

Every permutation fixing the designated names decomposes into exchanges of movable names. For example, to restore one misplaced name, exchange it with the name at its destination, then proceed on the remaining names. The closure condition gives an intermediate record at every step. The Lean lemmas `exchange_iff` and `compose` prove the two directions for one exchange and preservation under composition. The code generating the clauses is tested separately with `python3 -B experiments/symmetry/check.py`.

## Scope

This is a strong test of a specified interface. The record consists of the book’s supplied input rows. If an outside provider can give different outcomes at identical inputs, the test can detect that lack of determination too. Supply an explicit input for the provider’s answer to include it among the facts being exchanged. A derivation can also depend on the name while its result does not. Select the intermediate relations when those matter.

The expansion uses the actual finite domains and emits a comparison for every exchange and selected tuple. Nested record quantifiers can be large. Use small examples. At least two movable names are required. Generated relation names and clause labels must be fresh. The script checks the expanded book and its source round trip before emitting it.
