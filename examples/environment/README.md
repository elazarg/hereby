# What else might govern?

These are development cases for [references to other law](../../library/environment/README.md). The question under test is which source answers a reference. The client then decides what follows. The linked texts supply the legal questions. Source inventories, time axes, coverage certificates, votes and transaction records here are small, stipulated examples. None is an exhaustive search of a jurisdiction.

From the repository root, run

```sh
lake build law
python3 -B examples/environment/check.py
law=.lake/build/bin/law
d=examples/environment
"$law" why "$d/gift.parts" 'ref.indexed(transfer,flat)'
"$law" ask "$d/gift.parts" 'ordinary_route(grant)'
"$law" ask "$d/knesset.parts" 'clears_vote(proposal)'
"$law" ask "$d/hearsay.parts" 'bar_802(proof)'
"$law" ask "$d/transition.parts" 'former_requirement(eve)'
"$law" why "$d/history.parts" 'ref.indexed(moving,sale)'
"$law" publish "$d/gift.parts" he @
```

## What the examples distinguish

**[Gift](gift.parts).** [Gift Law §6](../../cases/il-gift/SOURCE.md) refers to special provisions in another law. We interpret [Land Law §§6–7](https://he.wikisource.org/wiki/חוק_המקרקעין) as supplying a special registration requirement for the classified transaction. The classification is supplied. The ring has no special provision within a certified search. The apartment has one, independently of the finding about registration. Delivery alone cannot reinstate the ordinary route. For the third item, a document was delivered but the absence of an unlisted provision is unresolved. The underlying Gift Law book is unchanged. Its own transfer question remains outside its coverage where another law governs. The two route questions in [the interpretation](gift-scope.law) make separate claims about the grounds. Neither settles every question of title.

**[Knesset](knesset.parts).** In the reading of [Basic Law §§3, 4, 25 and 46](../../cases/il-knesset/SOURCE.md), another provision of the *same enactment* can set a special threshold. The middle reading has more votes for than against under either tally. If the change affects §4 it needs the additional vote. A failure to reach that majority cannot restore the ordinary test. Withdraw the §4 trigger with `--without "Section 4 trigger"` to see the difference. An unknown additional threshold leaves the combined vote test outside the two standards modeled here.

**[Hearsay](hearsay.parts).** [Rule 802](https://www.law.cornell.edu/rules/fre/rule_802) specifies source classes. A State statute is outside them. A hypothetical federal statute is listed, but its content is unknown. The [Rule 803(1)](https://www.law.cornell.edu/rules/fre/rule_803) test checks that the content and timing concern the same perception. The statement describes the brakes. Making it during a different perception does not suffice. For the truth use, the bar depends on immediacy and the external assessment of the federal text. For notice, the [original Rule 801(c) test](../../cases/us-hearsay/rules.law) already says this use is outside hearsay. The refined question is `bar_802(matter)`. Overall admissibility remains open.

**[Transition](transition.parts).** The [Gift Law §8](../../cases/il-gift/SOURCE.md) test covers both a gift and an undertaking. Day 1 denotes 1 October 1968. An earlier transaction remains subject to earlier law. The boundary belongs to the new period. The client selects the text in force at the transaction, an explicit choice of reading. The prior requirement is hypothetical. Knowing which law governs does not supply its content. A negative answer to `former_requirement` on a later transaction says nothing about requirements of current law.

**[Three readings of a fictional notice clause](history.parts).** On day 2 an older law loses its notice requirement and a new law acquires one. Rules in the referring instrument are excluded in all three searches.

| Reference | Wording selected | Issue date restriction | Witness |
| --- | --- | --- | --- |
| `frozen` | Day 1 | None | Original wording |
| `prior` | Day 2 | Instrument issued strictly before day 2 | None |
| `moving` | Day 2 | None | New enactment |

**[Constitution, Article VI](../constitution/supremacy.parts).** A separate developer record exercises [the lawbook](../../lawbooks/us-constitution/supremacy.parts). The previous State text has a positive conflict assessment but ceased to have effect at the start of day 2. The replacement has its own conflict test. A State constitutional provision uses an external answer. Priority additionally requires operative federal law. A search can identify a conflict even when the federal bill does not prevail.

## Evaluation boundary

The [fit checks](check.py) use all settings of six independent findings for the history case, compare grounds, reject defective catalogues and recover all five books from both English and Hebrew projections. The [Constitution checks](../constitution/check.py) exercise five controls in the separate priority example.

The design is ready for a separate evaluation. For each new passage, record the intended reference, permitted sources, times, consequences and incomplete cases before running it. Keep the search library fixed during the first pass. Count separately any example that needs a new legal interpretation, catalogue assumption, library change or language change. Include at least one example with a missing answer that should *not* matter. Record where the expected answer itself depends on a choice of interpretation.
