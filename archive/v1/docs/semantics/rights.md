# Are rights predicates on legal systems?

**Sometimes. The type alone settles very little.** For any relation `claim(L, case, holder, bearer, act)`, fixing the last four arguments gives a predicate on systems. Fixing the system instead gives a relation among cases and people. Currying changes neither the legal claim nor what makes it true.

Three uses of “a right” suggest different research tests.

| Question | Candidate representation | What to vary |
|---|---|---|
| Does Sam have a claim against this office to review this timely filing? | A directed legal position under a law in a case | Keep the action and actor fixed. Change the person to whom it is owed. |
| Does the charter give every eligible person a claim to review upon proper filing? | A property of the rule system across cases | Change eligibility, exceptions or the duty bearer. Decide whether an empty eligible class should count as success. |
| Can everyone effectively invoke the review process? | A property of rules together with a protocol, resources, available actions and information | Keep the charter fixed. Change what one applicant can observe. |

There is also a question from outside positive law. A moral or constitutional standard can be used to evaluate a legal order. If the system itself simply supplies the answer to whether it meets that standard, the check risks becoming circular. The benchmark and the system under test need independently stated interpretations.

## Which right?

The [Hohfeldian analysis](https://plato.stanford.edu/entries/rights/) distinguishes claims, privileges, powers and immunities. In the claim case, an office owes a particular person an act. A duty to publish a public notice does not by itself identify everyone who can demand performance. Neither the grammatical recipient of an action nor a person benefiting from it automatically holds the claim. Procedural standing, waiver, enforcement and remedial powers require their own grounds.

A right of appeal might include freedom to file, the power of a timely filing to open a proceeding, a claim to review, and protection against specified officials extinguishing it. One could give this bundle a name in a library. Another theory could make a right an independent ground for deriving duties. A counterexample to the first design would be a source invoking the right to generate a new duty where the list of incidents was intentionally open. A counterexample to the second would be an implementation that can only ask an oracle whether the whole right exists. Neither warrants hard-coding a universal `hasRight` operator yet.

## A small impossibility result

[Rights.lean](../../experiments/semantics/Rights.lean) fixes one charter, one office and two eligible people. Each has a claim to review upon filing. Nobody has a claim to win under this charter. Everyone may visit one of two desks. Exactly one is staffed. The staffed desk always accepts the filing. There is no second attempt. These are assumptions of the toy protocol.

- With public information, each person can choose the staffed desk.
- With the signal available only to Jo, Sam still has the conditional legal claim. For each staffing assignment there is a successful choice. Sam has no single policy that is guaranteed to succeed across the assignments.

`noRulesOnlyTest` proves that no predicate of the **charter alone** computes this particular definition of effective access for both environments. `robustForInformativeSignals` proves a positive alternative. After fixing a nonempty class of environments in which both people know a signal distinguishing the two desks, the charter satisfies a robust access predicate. The policies may depend on the known encoding. Requiring one policy for every unknown encoding would ask a stronger question.

The result depends on what counts as the system. If the system includes its implementation, access can be a property of that larger system. If the law orders the roster to be posted, a hidden roster can itself be a breach. A guarantee against every possible obstacle may also be much stronger than the legal standard. A right can exist and be violated.

[Peleg's effectivity approach](https://ideas.repec.org/a/spr/sochwe/v15y1997i1p67-80.html) motivates asking what outcomes people or groups can secure. [Airey v. Ireland, §24](https://hudoc.echr.coe.int/app/conversion/docx/pdf?filename=CASE+OF+AIREY+v.+IRELAND.pdf&id=001-57420&library=ECHR#page=10) illustrates why actual access can matter even when a procedure formally exists. Neither source entails the desk model or its universal guarantee criterion.
