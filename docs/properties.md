# Questions about a body of law

Choose the conclusions to test, the records to compare and the consequence of a failed test. Each choice changes the question. A constitution can supply any of the three. A reader can also pose the same test without giving it legal force.

For example, Spain’s [Constitution, sections 14, 53 and 57](https://www.senado.es/web/conocersenado/normas/constitucion/detalleconstitucioncompleta/index.html?lang=en) contains a guarantee of equality, provisions on its force and protection, and an order of succession referring to a named dynasty. The following books are fictional. Equality before the law would require a legal interpretation before any particular symmetry test could stand for it.

## Can a helper face a higher minimum sentence?

The [sentencing example](../examples/properties/sentencing.parts) uses [Israel’s Penal Law, §§27, 32 and 34D](https://www.btl.gov.il/Laws1/00_0080_000000.pdf#page=7). The [Hebrew text](https://he.wikisource.org/wiki/חוק_העונשין#סעיף_27) distinguishes a minimum set for the offence from the penalty for an attempt. Section 27 removes the underlying minimum for an attempt. Section 32(3) refers to half the minimum for calculating the helper’s lower bound. Which minimum is the reference when someone aids an attempt?

The [record](../examples/properties/sentence-record.law) supplies a **hypothetical** range of 4–12 years. Assume established liability, comparable circumstances, ordinary finite prison terms and no special exception. Only positive whole years from 1 through 12 are tested. The [rules](../examples/properties/penalties.law) use the ordinary maximum for the principal at both stages, and half that maximum for the helper. The principal faces no statutory minimum on the attempt. We test two interpretations of the helper’s minimum without asserting how a court would resolve this question.

| Reference for assistance | Helper on completion | Helper on attempt | Can the principal receive one year for the attempt while the helper cannot receive that little? |
| --- | --- | --- | --- |
| Completed offence | 2–6 years | 2–6 years | Yes |
| Principal at the same stage | 2–6 years | No minimum, maximum 6 | No |

The [auditor](../examples/properties/bounds.law) takes as a premise that the helper should face no greater minimum or maximum, other things equal. It compares the two **sets of available terms**. First it checks both sets have a member. A lower-bound reversal has a witness `t` available to the principal with no term at most `t` available to the helper. For the upper bound the roles and inequality reverse. These tests concern the range of discretion, leaving the actual sentences undecided.

```sh
law=.lake/build/bin/law
s=examples/properties/sentencing.parts
"$law" why "$s" 'floor_reversal(attempt)'
"$law" ask "$s" 'ceiling_reversal(attempt)'
"$law" ask "$s" 'floor_reversal(completed)'
```

The first answer is `?completed_basis`, witnessed by `t=1`. The other two are `never`. These are ordinary queries. The auditor consumes the available terms and cannot change them. In the [reader](../views/README.md), choose **Aiding an attempt** and switch the reference while keeping the term fixed.

## Does a particular person hold the office?

The [succession provisions](../examples/properties/succession.law) define one relation `king(person,time)` with three grounds. John is designated at the founding. A surviving incumbent continues. On the incumbent’s death, the eldest living son succeeds. Each transfer uses the previous title and the living sons at the new time. No rule chooses a name by its position in a list.

```sh
law=.lake/build/bin/law
family=examples/properties/family.parts
"$law" why "$family" 'king(Cy,2)'
"$law" ask "$family" 'settled(2)'
"$law" ask "$family" 'settled(2)' --without 'Founding designation'
```

In [this family](../examples/properties/family.law) John dies at time 1. If Ari survives John, he takes the crown, then his son Cy succeeds him at time 2. Otherwise Ben succeeds John and remains king. The book tests for exactly one title at each time. Removing the founding ground leaves the question well formed and the test false.

The example assumes consecutive observations and one recorded birth year per son. The text leaves a tie unresolved. The model derives a transfer only for a unique eldest living son. With a tie or no eligible son it derives no new title. An author could instead supply a tie-breaker, a regency or an outside determination. Each would change the law.

## May only specified facts matter?

The [proposed grant scheme](../examples/properties/grants.law) contains three sufficient grounds. Passing the exam qualifies, residence qualifies, and Ada qualifies by name. The [charter](../examples/properties/charter.law) says that applicants with the same examination result must fare alike. It tests the proposed award before applying a remedy.

```text
define unequal(p:Person, q:Person)
  under "Equal treatment" if proposed(p) and across some record matching (passed(p) with passed(q)) (not proposed(q))
define breach()
  under "Review of the enactment" if across some record (some p:Person (some q:Person (unequal(p,q))))
```

Read the left question in the current record and the right question in the alternative. Both positive and negative answers match. The ordered pair of people can be the same person twice. This matters if one applicant could obtain a different outcome by changing residence while keeping the same exam result. Testing only distinct people in one record could miss that.

No breach is equivalent to the existence of **one function of the permitted facts** that reproduces all proposed awards. The [Lean proof](../Law/Projection.lean) applies the ordinary criterion for sufficient information to pairs of a record and a person. For other questions the second coordinate might be a case, an office or a tuple of parties. The function need only reproduce outcomes on profiles that actually occur. A constant denial can satisfy this test. An entitlement to a grant would be a separate provision.

The [auditor](../examples/properties/comparison.law) asks a different question. Can outcomes differ if both examination result and residence agree? The [assembly](../examples/properties/grants.parts) runs both tests over the same proposal and admits all 16 combinations of the applicants’ facts.

```sh
g=examples/properties/grants.parts
"$law" ask "$g" 'personal()' --vary 'Named award' --vary Residence
"$law" ask "$g" 'breach()' --vary 'Named award' --vary Residence
"$law" ask "$g" 'payable(Ada)' --without Suspension
```

| Named award | Residence preference | Two recorded facts insufficient | Charter breached |
| --- | --- | --- | --- |
| Off | Off | No | No |
| Off | On | No | Yes |
| On | Off | Yes | Yes |
| On | On | Yes | Yes |

The chosen remedy suspends the entire proposal for everyone. Disabling suspension leaves the breach intact. The evaluation order is proposal, review, remedy, payment. Testing only final payments could make a defective proposal look equal because everyone gets nothing. A rule that tried to decide its own validity through this test would create a strict dependency cycle.

## What if all the names change?

A third question compares whole structures. Move each person’s facts, including every occurrence in relationships, to their new name. Keep the enactment fixed. An answer naming a person should move to the corresponding person. An answer naming no person should stay the same. This is **equivariance**. In symbols, for a renaming π, record R and chosen output F,

```text
F(π R) = π F(R)
```

Exchanging two names in the law itself as well would also move an explicit preference and hide it. Conversely, preserving the literal name of the winner when identities move would often reward a preference. Fixing a particular person by design restricts the allowed renamings.

A residence preference can be equivariant. A rule selecting the highest score can also be equivariant while depending on other people’s scores. Neither observation establishes that the result depends only on the applicant’s examination result. Requiring an explanation in terms of permitted facts also puts a burden on the choice of those facts. A report containing a unique identifier can make that test uninformative.

The [experiment](../experiments/symmetry/README.md) generates ordinary comparisons for all pair exchanges of one type. It checks that the transformed record exists as well as comparing answers. A family history that records only one birth order does not provide the other order for comparison.

## Which part is higher order?

A title, a transfer and a uniqueness question range over individuals and times. A paired test ranges over two admissible records and their subjects. With a fixed vocabulary it can be read as a first-order comparison on two copies of a structure. The rule computations may themselves use recursion, counts or alternative records. This observation does not reduce the full language to first-order logic.

A theorem saying “there exists a function of exactly these facts” quantifies over a function. The comparison eliminates that quantifier for this property. Likewise a check over a finite menu of amendments can use ordinary provision switches. A theorem about every possible new law or interpretation on arbitrary domains would need a representation of those objects or quantification over them. Current checks speak only about the chosen conclusions, provisions, finite domains, evidence and assumptions.
