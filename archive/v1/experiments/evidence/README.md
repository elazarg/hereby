# What has happened by the time of review?

Dan promised a piano. A document records the promise. Can he withdraw on Monday? Comparing the first two [readings](undertaking.book) changes just one fact. In the second, the document attributed to Dan is a different document from the one that records the promise. The writing test fails. In the third, the writing test passes but the performance record ends on Sunday. Whether the undertaking is still open on Monday remains unresolved.

## Read the examples

```sh
bash experiments/evidence/build.sh /tmp/evidence.html
./lawbook query experiments/evidence/undertaking.book '"דן" רשאי "לחזור בו" בעניין "פסנתר" במועד "שני"'
./lawbook query experiments/evidence/revocation.book '"qualifying receipt" for "A", "early"'
```

Open the generated HTML and append a fragment below. Choose **Compare evidence across readings** to see the changed inputs. Follow **Inspect** to see how a premise was established. Hover or focus the colored tokens for their declarations and bindings. The syntax switch changes the grammar and preserves the book's own vocabulary.

| Fragment | Question to try |
|---|---|
| `#1/1/88/1` | Is Dan permitted to withdraw? Compare readings 3–6 for incomplete evidence, same-day performance, later performance and performance of a different undertaking. |
| `#1/9/100/1` | Did he exercise that permission? Compare with the first reading. |
| `#2/5/93/1` | The notice reached the right person. Which of the two conditions still blocks this route? |
| `#3/4/82/1` | Change to reading 5. Which appointment was revoked? Compare readings 8 and 9 for cancellation before and at appointment. |
| `#4/8/189/0` | Which receipt supports revocation of offer A? Expand the failed late assignment too. |
| `#4/13/184/0` | Is the middle receipt timely? Switch to reading 14, which supplies a dispatch at the same instant. |

## Where meaning lives

Quotation marks delimit names. The grammar assigns each name a position, the type checker checks the argument domains and the evaluator follows definitions or consults evidence. A label such as “טרם קוימה” contributes no test on its own. Removing the time comparison or changing the declaration identity changes the result even with the same label.

| Expression | Executable interpretation in these books |
|---|---|
| מועד | A role on an ordered time scale. Two labels can denote the same instant. |
| התחייבות | An identified undertaking with a promisor, beneficiary and date of creation. Performance must match the parties and follow or coincide with creation. |
| התחייבות בכתב | The undertaking refers to a declaration. One document must record it, be written and be attributable to the promisor. A waiver has its own declaration. |
| טרם קוימה | A matching performance through review defeats this finding. Otherwise a record certified through review is needed. |
| הודיע | A directed action derived from a dispatched message, its content, and arrival of that message at its addressee. Reading or understanding the message is a separate question. |
| על תנאי, התנאי | A gift can have multiple conditions. Each has an identity and its own fulfillment date. A complete empty list leaves no condition outstanding. |
| בא כוח | The issuer held the office at appointment. The grant covers this demand and has survived through review. The appointment record must be certified for the obligation. |
| רשאי | A permission with actor, act, matter, time and optional addressee. Its exercise needs separate evidence of an act. |

The [shared library](../../Law/Library/Events.lean) handles chronological evidence, dispatch and delivery, and written declarations. A client binds the subject and time domains and supplies what counts as an event. The [Hebrew vocabulary](../../Law/Locale/HE.lean) instantiates the same templates. The books supply legal consequences. Judgments such as public interest, justified deterioration, reliance and document attribution remain inputs.

## Interpretive limits

The [original Gift Law, §§4–6](https://fs.knesset.gov.il/6/law/6_lsr_210199.pdf) motivates three focused models. Their extra evidence is absent from the [earlier whole-law example](../../examples/il/gift/README.md), which remains a separate reading.

* [Undertaking](undertaking.book) models the writing requirement, ordinary withdrawal route and financial deterioration alternative. It omits the conduct alternative. Writing and waiver evidence is a snapshot at the review date. Each undertaking identifier denotes one promise with fixed parties and a creation date.
* [Notice](notice.book) assumes receipt counts as notice and tests prior possession at receipt. The experiment adds a policy that all attached suspensive conditions must have been fulfilled through review. It stops short of deciding title or the effect of other kinds of conditions.
* [Authority](authority.book) tests the representative's route to demanding performance. The model assumes one identifier per appointment, revocation by its issuer between appointment and review inclusive, and revocation prevailing at a tie. It leaves succession, other forms of authority and other claimants outside the example.
* Each message identifier denotes one dispatch with consistent parties and subject. These identity conventions are assumptions about the supplied data. Document authenticity and the reliability of certificates also require external assessment.

## Transfer experiment

[Article 16 of the CISG](https://uncitral.un.org/sites/default/files/media-documents/uncitral/en/v1056997-cisg-e-book.pdf#page=15) distinguishes receipt of a revocation from dispatch of an acceptance. The [new book](revocation.book) binds the event subject to an offer and the review time to a revocation receipt. The evidence policy from the piano case applies again. Here the event is dispatch by the buyer to the seller. The model assumes an otherwise revocable offer before conclusion and takes the indicated irrevocability and reliance findings as inputs. It does not decide contract formation.

The [archived model](../../trials/23/treaties/revocation.book) and this book agree on positive results in all seven original cases. With two receipts, the archived rule can derive “too late” for the entire offer from just the later receipt. In reading 8, receipt R precedes acceptance dispatch and receipt S follows it. The revised rule retains the receipt until after testing timeliness. R supplies the sole successful ground.

[Transfer.lean](Transfer.lean) generates all eight subsets of three receipt times crossed with four dispatch choices (three times or no dispatch). There are no protections in this grid and the histories are complete. The independent test asks whether any receipt strictly precedes dispatch, counting any receipt if there is no dispatch. The archive matches **26/32**, missing six positives. The revision matches **32/32**. This measures the chosen timing interpretation on a finite grid.

There is still an important distinction between asking for a positive witness and asking for a settled negative. The ordinary query for `revoked` drops the receipt time. Without a witness the reader reports a projected coverage key. Ask about a specific `qualifying receipt` to see the actual key. The [checked roster query](../identity/README.md#evidence) `anyOn` restricts the search to a total roster of receipts with the same roles as the test. Any success suffices. Otherwise it returns missing coverage if any receipt is unresolved, and absence if every listed receipt fails, including an empty roster. This example runs at the first stage. The query adds no general license to negate a projected result in the language.

## Reproduce

```sh
lake build Law.AuditReport
lake env lean --run experiments/evidence/Check.lean
lake env lean --run experiments/evidence/Transfer.lean
```

[Check.lean](Check.lean) exercises 27 Hebrew readings and a separate 32-case grid of subject, event time and certification boundary. It also rejects unguarded absence, inconsistent units and accidental domain aliases. The two checks read back all four books in both syntaxes across three renderings. The Hebrew cases additionally compare execution traces after printing.
