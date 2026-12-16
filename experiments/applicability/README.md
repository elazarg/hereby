# When does a book have an answer?

A reading can establish an obligation, leave it absent on a covered record, or fall outside the model's assumptions. A pending register inquiry is a fourth case. The [query command](../../Book.lean) distinguishes these outcomes for a particular tuple. The same applicability condition governs every way to produce that tuple and every attempt to draw a conclusion from its absence.

This is a follow-up to the [identity audit](../induction/README.md#identity-and-remaining-gaps). The original [trial 23 books and results](../../trials/23/RESULTS.md) remain frozen. All scope decisions below are modeling choices. The tests check the stated interpretations and assumptions, and supply no independent legal or religious review.

## Four cases that expose the problem

| Supplied record | Original behavior | Revised behavior |
|---|---|---|
| Inez finds two objects. The previous possessor of the bag is Inez herself. The possessor of the case is unknown. | Restore the bag to Inez and deposit the case with the mayor | Review the bag. Deposit the case with the mayor |
| A court has made the understanding finding, but the child's age is missing | Consider the child's views. No explanation of the missing age-dependent result | Keep the independent duty and flag the age for review |
| Two members were overlooked in each of two colleges, one with three and one with six members. Both were absent. | Nullity in both elections | Nullity for the smaller college. Review the larger college |
| Both districts report an eight-vote margin. Turnout is 6,000 in East and 10,000 in West | The fixed threshold triggers a recount request for both | No request in East. Require the request in West and recognize its timely filing |

[Spain, Civil Code article 615](https://www.boe.es/buscar/act.php?id=BOE-A-1889-4763#a615). The [finder book](../../examples/applicability/finder.book) distinguishes a genuinely unknown possessor from a known identity that the model does not handle. Treating Inez's own name as missing could send the bag to the mayor. The model instead requests review. It also expects one location and at most one known possessor per ordinary find. The text does not establish the status of finding one's own property. No global inequality between people is assumed.

[Uganda, Children Act section 90(5)–(6)](https://ulii.org/sw/akn/ug/act/statute/1996/6/eng%402024-08-16). In the [adoption book](../../examples/applicability/adoption.book) the court's understanding finding and inability to express wishes remain separate inputs. The model needs one age for the consent question. An age discrepancy on a different child cannot suppress a decision on this child.

[Code of Canon Law, canon 166 §§2–3](https://www.vatican.va/archive/cod-iuris-canonici/eng/documents/cic_lib1-cann145-196_en.html). Two omissions exceed a third of three and equal a third of six. The [election book](../../examples/applicability/election.book) counts members per election, even when the same people belong to both colleges. The original three-member interpretation is retained. Its scope condition also protects the personal recourse clause, which depends on the absence of automatic nullity. A larger college needs the general fractional test.

[Canada Elections Act section 300(1)](https://laws-lois.justice.gc.ca/eng/acts/E-2.01/section-300.html). A margin of eight is below one thousandth of 10,000 and above one thousandth of 6,000. The [recount book](../../examples/applicability/recount.book) originally sent districts with turnout other than 10,000 to review. The [quantity comparison](../quantities/README.md) now checks `1000 × "gap" is less than "total"`. The book requires two candidates, one validated leader, one validation date, one comparison margin between different candidates and one positive turnout at least as large as the margin. The identification of the responsible officer and judge and the underlying vote counts remain outside the calculation. A recorded tie between different candidates is a real zero margin. A comparison of a candidate with herself supplies no margin.

## Try a query

```sh
./lawbook query examples/applicability/election.book '"null by law" for "small"'
./lawbook query examples/applicability/election.book '"null by law" for "large"'
./lawbook query examples/applicability/finder.book '"Inez" must "restore" towards "Ciro" concerning "Bag"'
```

The first query is supported in one reading and absent within scope in the other. The second reports the missing condition `"three electors" for "large"` in both. An explicit authorization to proceed would require a separate rule. The finder query shows how to ask about a particular directed action.

| Answer | What a caller can conclude |
|---|---|
| Supported | At least one applicable clause established this tuple. The answer retains its grounds |
| Absent within scope | This tuple has no support and all declared conditions for checking absence were met |
| Outside scope | A required guard did not hold, or a projection lost a key needed to check it |
| Awaiting a settled register | The requested stage cannot yet run |

Supply a quoted result with actual values in signature order after the file name, followed by the optional evidence file and `at NOW THROUGH`. A question about a result before a register runs the initial stage alone. Later results need the cutoff. Queries about final results give one answer across readings. The command exits 0 for settled answers, 2 if any answer lacks coverage or is pending, and 3 for errors such as an undeclared value or an unanswered raw finding. English and Hebrew use the same checked book.

## What the checker guarantees

The [language guide](../../Law/README.md#applicability-and-counts) documents the syntax. A definition's `only when` clause inserts an ordinary positive call into each alternative. Its arguments also specify the coverage required to negate the result. A consumer cannot use the absence of a guarded result for a different key. The [query implementation](../../Law/Query.lean) applies the same substitution to concrete values. Lean proves that an absent answer from the classifier has a supported guard for every declared requirement. This theorem assumes the supplied policy and hits. It does not establish that all necessary conditions were declared.

The [history library](../../Law/Library/History.lean) now expresses its date limit in this form. The [inheritance](../../examples/inheritance.book) and [marriage](../../examples/impediments.book) books use the same mechanism for inconsistent records. Their existing review clauses describe why a record needs attention.

## Regression evidence

The [case comparison](cases.py) repeats **30 authored cases and four reviewer challenges** from the four original books. All prior answer sets agree and no extra review result appears. For the recount comparison the original two candidates and 10,000-vote assumption become explicit facts. The other three comparisons reuse the original evidence verbatim. The checker also compares original and revised rules on 11 targeted records, dropping the two new recount columns for the original rules.

| Additional combinations | Cases | What varies |
|---|---:|---|
| Finds | 64 | Subsets of two locations and three prior possessors, treasure status, a second ordinary find held fixed |
| Adoption | 32 | Subsets of three ages, the understanding finding and inability to express wishes |
| Elections | 64 | Every subset of six people as members of one college, a second college held fixed |
| Recounts | 256 | Subsets of four turnout figures (including zero) and four margins, a self-comparison and a separate district held fixed |

All **416** combinations matched the expected query sets. These are tests designed alongside the changes. They cover finite variations of the assumptions, with some overlap between tests. The [Lean checks](Check.lean) also cover duplicate grounds, imported and renamed keys, lost keys, count and declaration errors, negative premises, summaries, registers, and English and Hebrew recovery in three presentations.

```sh
bash experiments/check.sh
python3 -B experiments/induction/regression.py corpus
bash trials/23/check.sh /tmp/law-23
```

The first command includes these development checks. The second runs the current reader against all 73 books, the 46 reviewer challenges and the 1,088 original generated cases. The last restores the original reader and runs the frozen trial separately.

**Scope of the change.** Authors still choose which assumptions should limit a result. An omitted condition in prose has no automatic effect on execution. A count examines the supplied finite relation. It cannot establish the completeness of a real-world roster. Official tallies and fact-finder judgments remain inputs. The recount rule now varies turnout. The college example still limits the number of electors.
