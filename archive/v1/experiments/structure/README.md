# How much should a rule say?

Start with [§37(c) in the case model](../../examples/il/penal/penal.ruleset) and the [delivery experiment](send.book). In the first, a case can support the result `"יש לשלוח העתק לנציב בתי הסוהר"`. Ask **did this sender discharge that duty by sending this report to this recipient?** There is no place for those arguments in the result. In the second, change only the recipient. The duty still arises and the delivery no longer satisfies it.

Quotation marks delimit a name. Within the name the compiler sees no grammar. Outside it the compiler can check a typed call, execute its definition, ask for a finding, or use it as a role, label or value. Removing quotation marks in the article printer changes none of these. Our criterion for a better formalization is a distinction in the question that the evaluator can now preserve.

## What changed

* **Shared language.** Compare a quantity to a natural literal in its named domain. Track positive, negative and exact-count reads in one [operation](../../Law/Relations/Syntax.lean). A pending register effect cannot settle a count. Asking about a final result carries its coverage requirements even if no other final rule mentions them. See the [original failures](../composition/README.md).
* **Full example.** Replace eight threshold clauses, including an indirect “greater than eleven” test for at least twelve whole months. Remove three threshold roles. The [migration check](Migration.lean) runs the model from commit `826c8fd` and the current one on the same engine. All 45 readings and 916 ordered matches agree, including conclusions, labels and witness bindings after removing only the obsolete roles. The cases exercise 201 of the 473 clauses. This is a regression test on those cases.
* **Experimental books.** Keep the richer versions separate. They require new evidence and make modeling choices the original book left to the supplier. Reconstructing dates, senders or individual acts from case flags would fabricate evidence. The [Hebrew source edition](https://he.wikisource.org/w/index.php?oldid=3088518#סעיף_1) supplies the questions for these exercises. See the [scope of the larger model](../../examples/il/penal/README.md#boundaries-of-the-translation). None of the books establishes legal correctness or current law.

## Three tests of the boundary

| Question | What the engine does | What remains external |
|---|---|---|
| [§2(a) · limits](limits.book) | Compares months to six and a fine to the applicable dated amount. Retains both grounds for one conclusion. | Proposed penalties, dates of application and a synthetic schedule of 100 then 101. No calculation of indexation or power to legislate. |
| [§15(a–b) · status](status.book) | Links a person, act, record and time. Reuses the [history interface](../../Law/Library/History.lean) for status at the act. Tests later acquisition separately. | Complete start and end events for one record per person, certification, list membership and a chosen review date. Residence and the remaining conditions for jurisdiction are outside the question. |
| [§37(c) · performance](send.book) | Joins receipt and sentence on the same proceeding, then matches actor, target, report and order of events. A prohibition on another report creates no direct conflict. | The assigned sender, the commissioner at sentencing and a strictly later delivery are assumptions of this exercise. The extra prohibition is a synthetic control. No deadline, breach or remedy is inferred. |

**Limits.** On the boundary, neither limit is exceeded. With a fine of 101 the earlier schedule alone is exceeded. With seven months as well, the first date has two grounds and the second has one. A threshold in the rule need never occur in the evidence. The price test compares 257 values against each of four bounds. The former two-role encoding needs 66,049 candidate bindings and exceeds the 65,536 limit. The revised encoding needs 257. The checker rejects a mismatched domain and even an unused malformed quantity in a domain used with a bound. Units are nominal. Nothing converts months into days or decides whether an author chose an appropriate scale.

**Status.** Acquisition at the review date supports the general citizenship route only. A start belonging to another person supports neither route. An end at the instant of the act defeats an earlier start under the imported policy. Shorten certification to the date of the act and an already established connection survives. The later route can no longer justify an absence. A query reports missing coverage. An incomplete register must never be encoded as a certified empty one.

**Performance.** The seven named cases include two opposition controls. A separate sweep checks all 108 combinations of two proceedings, three senders, three recipients, two documents and three delivery times. Exactly 54 generate a duty and one demonstrates fulfillment. The document identifies the matter here. To test repeated duties for one report in different proceedings, give the assignment its own identity before combining their events.

The earlier [awareness experiment](../composition/meaning.md) supplies a fourth test. Joining suspicion and avoidance after dropping the circumstance creates a false match. A rule that attributes awareness for one purpose should expose that purpose. An input asserting actual knowledge is a different claim.

## Design decisions and prior work

| Design question | Evidence and decision |
|---|---|
| Should every legal term become a keyword? | [Catala’s literate source](https://book.catala-lang.org/en/5-1-literate-programming.html) keeps legal specification and executable expressions distinguishable. Here the reader should show a supplied finding, a rule and its dependencies as different objects even when their names read like prose. |
| Should all numbers interoperate? | [Soufflé’s treatment of subtypes and aliases](https://souffle-lang.github.io/types) illustrates the cost of accidental interchangeability. Use existing domain identity for bounds. Retain role-to-role comparisons for dated values. Defer arithmetic with conversion, rounding and calendar semantics until examples specify them. |
| Should a duty be a result flag? | [L4’s obligation traces](https://legalese.com/l4/reference/syntax) distinguish parties, performance and breach. Our action vocabulary already carries participants, matter and time. A positive fulfillment route is enough here. An unobserved delivery cannot establish breach without a deadline and sufficient evidence. |
| Does citing a section invoke a rule? | The [Akoma Ntoso naming draft](https://docs.oasis-open.org/legaldocml/akn-nc/v1.0/csd02/akn-nc-v1.0-csd02.html) distinguishes a work from a particular expression. Keep the edition link, section reference and executable dependency separate. The current clause labels support display. A checked resolver for editions and amendments remains open. |

Use the [placement test](../composition/meaning.md#where-meaning-belongs) on each **operation**. For citizenship, an official record can supply events, a shared interval rule can test survival, the selected jurisdiction can identify the relevant status, and a section chooses the date. Hebrew spelling belongs in the presentation layer. A rule about authority needs a grant, its range and an exercise. A causal finding may instead be supplied by the fact finder. Both can be spelled with the same preposition.

### What would justify further changes?

1. **Two histories in one book.** [Implemented and tested with two independent authorizations](../instances/README.md). The original proposal follows. A person can hold citizenship and an office on different dates. Try importing two instances, then exchange their records. Require independent public names and a failed cross-binding test before extending module syntax. The [existing probe](../composition/Boundaries.lean) documents the collision today.
2. **Changes in law.** Supply two editions of one provision, a repeal, an act and a judgment. Test amendment date, commencement date and date of finality independently. An edition link must remain meaningful even if its rule is never invoked. A priority rule needs its own legal basis.
3. **Payments and thresholds.** Add computed expressions only when an actual question needs composition, such as an indexed cap with a specified rounding rule. Every added expression must expose its reads, binding roles, evidence requirements and printable form. Reuse a library definition once the policy is shared by independent examples.

## Reproduce

From the repository root run

```sh
lake build Law.AuditReport
lake env lean --run experiments/structure/Check.lean
lake env lean --run experiments/structure/Reader.lean /tmp/structure.html
./lawbook --he articles experiments/structure/status.book
./lawbook --he run experiments/structure/send.book
```

[Check.lean](Check.lean) is part of `bash experiments/check.sh`. It verifies the 16 named readings, the delivery product, numeric guards, role rebinding, rejection cases, coverage and opposition. It rereads compact, expanded and article forms in both languages and compares the checked sources and traces. The separate command `lake env lean --run experiments/structure/Migration.lean` requires the baseline Git commit locally.

[Reader.lean](Reader.lean) embeds the compiler's signatures, import origins, keywords, actual bindings, action forms and audit results into [a static template](reader.html). The questions and assumptions are editorial. Highlighting and tooltips use the embedded data. The viewer targets these three single-stage books with explicit readings. It displays matching grounds and does not infer why a missing rule failed. Its link to the full reader expects a sibling `law-penal/` directory. The fragments `#send/3`, `#limits/3` and `#status/2` select useful cases.
