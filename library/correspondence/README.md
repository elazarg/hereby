# Which record answers this question?

A breach in one book can refer to an agreement in another. Enforcement and damages may ask different questions about **the same correspondence**. The [loan example](../../examples/issues/README.md) does this with `law.counterpart@1`. The five-book example uses the same computation for comparing goods and for set-off.

[The library](counterpart.law) computes an existential join with separate evidence about the list of candidates. The client supplies three sorts and four relations.

| Relation | Meaning |
| --- | --- |
| `same(Local,Remote) open` | This pair concerns the same relevant event, asset or issue. Omitting a pair leaves a shared unknown. Use an explicit negative for an excluded pair. |
| `holds(Question,Remote)` | The other book answers this question positively on that record. The client chooses the test, including what counts as an applicable ground. |
| `complete(Local) closed` | The roster contains all possible counterparts for this local record, for the questions in this instance. It says nothing about which pairs correspond. |
| `unlisted(Question,Local)` | If the roster is incomplete, some additional counterpart would satisfy the test. Supply an open input or derive it from shared evidence. |

`listed(q,l)` holds when some remote record `r` satisfies both `same(l,r)` and `holds(q,r)`. Use `why` to identify `r`. The complete answer is

```text
answer(q,l) = listed(q,l) or (not complete(l) and unlisted(q,l))
```

A matching witness suffices. A missing pair can matter even with a complete roster. A missing pair for which the test fails cannot change the answer. The [contract](counterpart.contract) checks all three cases of the calculation against the bindings.

**Choose the unit of identity before the question.** Reuse a link when the questions concern the same event. Give different links to a matching breach, a matching defect and a matching debt. If a connection is mandatory and functional, a typed key and an exact cardinality assumption can express that directly. The [custody incident](../../examples/issues/israel/links.law) uses that stronger convention.

The library permits several witnesses. It does not choose one, impose uniqueness or infer that two records with similar names are the same. To ask whether the *same* counterpart satisfies two tests, join both tests on one remote variable before projecting it away. Two separate affirmative answers may have different witnesses.

**Keep related outside answers related.** Separate open cells for missing records permit every combination of their answers. When one test implies another, encode that in the client, including on the unlisted portion. The [loan client](../../examples/issues/loan-scope.law) builds three nested tests and checks their [implications](../../examples/issues/loan.contract). These are existential claims. They cannot identify a missing witness or prove it is unique.

[Source search](../environment/README.md) asks which provisions qualify. Correspondence asks which records a provision is testing. A single law can have many cases, and a single case can require many sources. Keep the two completeness claims independent.
