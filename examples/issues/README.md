# Which matter does the special rule govern?

An exception to enforcement can leave a breach and a ground for damages intact. The useful unit of inquiry here is **a question about a particular occurrence under a given reading**. The same occurrence supports several questions. Its identity should survive a change of question.

The [focused example](loan.parts) runs from this repository alone. The [five-book assembly](israel/civil.parts) binds the same [loan interpretation](loan-scope.parts) to a separate legislative corpus. The examples use fixed editions, hypothetical records and specified readings. They make no claim that the supplied register exhausts Israeli law.

## Try the small case

```sh
lake build law
python3 -B examples/issues/check.py
law=.lake/build/bin/law
a=examples/issues/loan.parts
"$law" why "$a" 'loan.listed(loan_breach,loan)'
"$law" ask "$a" 'loan.answer(nonconformity,loan)'
"$law" ask "$a" 'תרופות.הפרה(loan)'
"$law" ask "$a" 'תרופות.זכאות_לאכיפה(loan)'
"$law" ask "$a" 'תרופות.עילה_לפיצויים(loan)'
"$law" reopen "$a" 'תרופות.זכאות_לאכיפה(loan)' 'same_breach(loan,book)'
"$law" publish "$a" he @
```

The first answer names the record `book`. The claim concerns nonconformity, the breach is established, enforcement is barred, and the damages ground depends on `?knew`. The [record](loan.law) fixes the borrower's ignorance. The [focused rules](focused.law) assume the other requirements of the remedies are met. A ground for damages leaves proof and calculation of loss open.

The [search](../../library/environment/README.md) asks which provision excludes a particular ground. Its reference key distinguishes the common basis of a file, enforcement and damages. The [correspondence](../../library/correspondence/README.md) answers the factual question of which agreement the claim concerns. The same open cell `same_breach(loan,book)` feeds both remedy tests.

| Change one thing | What remains to be settled |
| --- | --- |
| Omit the pair linking the two records | Whether these records concern the same breach. Both remedy questions use that answer. |
| State explicitly that the pair is unrelated | Neither remedy is barred by that agreement. |
| Leave the candidate agreement list incomplete | A known bar still suffices. Otherwise the question can turn on an unlisted agreement. |
| Leave the legal register incomplete for enforcement | On the rental the result depends on another legal source. On the loan the identified bar suffices. |
| Remove the enforcement interpretation for the listed text | An assessment of that text is needed. The damages test is unchanged. |

The [checks](check.py) compare four conclusions across 2,048 combinations of the correspondence, both parties' knowledge, supplied interpretations, assessments and register coverage. They also remove individual answers and check which missing inputs appear, including when the two books name the same thing differently. English and Hebrew projections of the focused case round-trip.

## Which document meets the requirement?

The [writing example](writing/README.md) asks three form questions and follows the particular instrument delivered. Run `python3 -B examples/issues/check.py` to check that example, the open writing client and the loan example above.

## Replay the linked statutes

The comparison reads six `rules.law` blobs at [lawbook-israel a2d6973](https://github.com/formal-law/lawbook-israel/tree/a2d6973da15815d0463f90da77a3e706636e7131) from a local Git repository. The path is arbitrary. It does not check out, edit or fetch any legislative file.

```sh
python3 -B examples/issues/check.py --israel ../lawbook-israel
```

For interactive queries, [gift.parts](israel/gift.parts) reads the current Gift Law in a sibling `lawbook-israel` checkout. Its [adapter](israel/gift-links.law) supplies findings about the donor, undertaking, writing, waiver and delivery. On the [given facts](israel/gift-record.law), ordinary withdrawal from the first promise depends on the mode of the donor's message. Completing the piano gift depends on delivery of the voucher.

The five-book [civil.parts](israel/civil.parts) reads from the same sibling checkout. A later edition can give different answers. The [cases](israel/cases.law) adapt the linked civil example and add a benefit, a pair of debts and a negotiation. The [register](israel/register.law) stipulates the answers about two hypothetical outside texts. The distinction between a statute and an order below is a choice for this test.

| Residual clause | Question under test | What must stay separate |
| --- | --- | --- |
| [Custody §14](https://he.wikisource.org/wiki/חוק_השומרים) | Does a special provision displace the general custody rules on this incident? | Classifying the tenant under Lease §24 supplies a status to those rules. The classification does not by itself displace them. |
| [Sale §4(b)](https://he.wikisource.org/wiki/חוק_המכר) | Does the Sale ground for set-off survive an outside order? | Sale §27 preserves other grounds. The Remedies §20 route can survive independently. |
| [Lease §2(c)](https://he.wikisource.org/wiki/חוק_השכירות_והשאילה) | Does a rule specific to repair displace the ordinary repair duty? | The tenant's status and custody liability on the same incident remain available. A common exclusion can affect both contexts. |
| [Contracts, General Part §61(a)](https://he.wikisource.org/wiki/חוק_החוזים_(חלק_כללי)) | Does an outside statute change the application of the formation rules? | Good faith in negotiations is a separate question. The order does not qualify under this reading of חוֹק אַחֵר. |
| [Remedies §22(b)](https://he.wikisource.org/wiki/חוק_החוזים_(תרופות_בשל_הפרת_חוזה)) | Which basis does a special provision displace? | Lease §28(a) and (b) affect different remedies. A special rule about the common basis is a stronger assertion. |

The [defaults](israel/defaults.law) treat בדין אחר as admitting orders as well as statutes in the first three cases. The two Contracts examples use statutes. The legislation supplies its own tests for any contrary agreement. The register concerns the separate outside-law question.

```sh
law=.lake/build/bin/law
b=examples/issues/israel/civil.parts
"$law" verify "$b" examples/issues/israel/civil.contract
"$law" ask "$b" 'formed(הסכם)'
"$law" ask "$b" 'negotiation_duty(הסכם)'
"$law" ask "$b" 'duty_to_repair(חנות)'
"$law" trace "$b" duty_to_repair
"$law" ask "$b" 'duty_to_repair(חנות)' --without 'Lease 24 Status'
"$law" why "$b" 'setoff(סחורה)'
"$law" why "$b" 'debt.listed(offset,סחורה)'
```

The [links](israel/links.law) make four different uses of another book.

* Lease §6(b) borrows the Sale §11 conformity test. A corresponding comparison record can supply it where there was no sale.
* Lease §24 supplies the tenant classification. Custody then calculates liability. Lease §7 uses that conclusion for the same incident. In the window example, a stipulated benefit makes the result sensitive to withdrawing the classification.
* The loan chapter supplies exclusions for separate remedies. The damages question can come within §28(a) and still pass its knowledge proviso.
* Set-off has two independent grounds. Follow the second to the corresponding debt record. The example tests the availability of grounds, without deciding procedure or amounts.

## Scope of the result

A local record fixes the parties, occurrence and object in their roles. A required file key has exactly one value. An uncertain pair can instead be left open. The custody example requires a matching custody record for each repair request. This is a data requirement of the fixture.

The [manifest](israel/civil.parts) uses `within purpose:LeasePoint varying הוראות_מיוחדות` for the lease. Only the outside-law assessment varies. Facts about the property and the contractual stipulations are shared. A model in which the parties depart from the default on just one issue would also need an issue-specific judgment about that departure. The formation and negotiation questions likewise share the contract record and vary `חוק_מיוחד`.

The [entry points](../../docs/definitions.md#can-another-rule-ask-the-wrong-question) check how other parts use those conclusions. The replay changes the repair call to `@principal`. Assembly rejects that edit even though the sample record gives the same answer. It also adds one unsettled property fact and checks that both applications depend on it. The [contract](israel/civil.contract) tests the resulting consequences separately. Direct queries remain free to compare applications.

These examples do not infer which provision is special, whether a term can be varied by contract, or whether two records have been matched correctly. An author still chooses the relevant question and the effect of a matching rule. An uncertain alternative regime can leave the general-law ground unresolved. Its own affirmative entitlements need their own rules.
