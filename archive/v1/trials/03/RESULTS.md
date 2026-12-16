# Trial 03 · Can the reason survive an edit?

[Protocol](PROTOCOL.md) · [Draw](draw.txt) · [Interpretation checklist](CHECKLIST.md) · [First run](First.lean) · [Scores](first.txt) · [Try the language](GUIDE.md)

A rule can disappear from an explanation without a single decision changing. And a ledger can preserve everything its operator needs while losing exactly what a third party needs to challenge the decision. Those are different reasons to preserve structure.

## Frozen results

| Question | Prediction | Result under the checklist |
|---|---|---|
| Can a named draft express the drawn US exception and sustain a local edit? | Full | **Full in the stated scope.** All 2,048 assignments agreed with the event-list reference. One line added at one site affected both routes. The expanded tree also required only one edit site. |
| Does a single transferable power capture the agency article? | Partial | **Miss.** It can refuse an ungranted exercise. That answers neither operative question about the parties' legal relations. |
| Can the outcome stay fixed while its common supporting rule disappears? | Yes | **Yes.** In the eight-alternative file, splitting one rule changed the cited rule list eight times and the conclusion zero times. |

The [frozen manifest](frozen.sha256) covers the three designs, the development examples, the protocol and the [selection program](draw.py). The checklist followed selection. The [first-run manifest](first.sha256) separates that run from the later work below. The hash draw selected one exception out of eight and one article out of nine. A single author chose the pools, read the texts, specified the checks and wrote the implementations. Local hashes detect changes on replay. They supply neither independent timestamps nor blind review. Both passages now belong in the development set.

## Drafting and disagreement

In [Federal Rule of Evidence 803(5), December 2024](https://www.uscourts.gov/sites/default/files/2025-02/federal-rules-of-evidence-dec-1-2024.pdf#page=34), a record may qualify through making or adoption. Our reading ties memory freshness to the relevant event. A witness who made a record too late gains nothing from a finding about freshness at an adoption that never occurred. The [shared introduction](https://www.law.cornell.edu/rules/fre/rule_803) makes declarant availability immaterial here.

The [draft](recollection.law) separates qualification for this exception, a reported act of admission, permission to read and the restriction on receiving an exhibit. An adverse offer by itself gives no positive result. A recorded admission can coexist with facts under challenge. This lets a reviewer ask whether the reported action had support. The model makes no overall admissibility decision.

| What we changed | Measured result |
|---|---|
| Switched from the expanded binary restriction to [named grounds](../../examples/grounds.law) on the old [ECHR 5(1) files](../02/RESULTS.md) | All 161 checks on 139 distinct files agreed for the scoped prohibition. 84 lines became 77. Maximum indentation fell from 28 spaces to 2. |
| Printed the new US exception both ways | 27 lines and 10 spaces in the expanded form. 26 lines and 2 spaces in the named form. This includes blank lines and excludes the optional final newline. |
| Required written confirmation in a [fictional amendment](amended.law) | 112 assignments originally qualified. 56 lost that support. Of those, 16 involved making without adoption and 16 involved adoption without making. The remaining 24 had both events. Reading and exhibit consequences never changed. |
| [Split the qualification](split.law) into timely making and the remaining qualifying route | Same consequences on all 2,048 assignments. The [sample file](recollection.case) qualifies through timely adoption in all eight alternatives. The split text cites making in four and the other route in four. |

The amendment adds one test to the accuracy clause. In the expanded tree it replaces one leaf by a conjunction. Both permit a local edit because the accuracy test was already factored out. The evidence favors preserving the chosen names and limiting nesting. It gives no measured advantage in edit sites or human comprehension. A large network of references could itself become hard to follow.

The 2,048 rows enumerate eleven independent Boolean flags, including availability, hypothetical confirmation and flags that can become irrelevant. Counts measure coverage of the model. They are neither distinct legal cases nor probability estimates. The reference enumerates actual candidate events in each row, while the draft uses named tests. Both share the same reading of the source.

In the sample, uncertainty about the adverse offer changes support for the exhibit prohibition, four of eight. A **fictional** procedural default selects four alternatives with no adverse offer. The prohibition has support in all four selected alternatives. The original eight remain available for review. No such default is attributed to Rule 803. The [development controls](Control.lean) also exercise opposing effects and check single-finding changes against exhaustive pairwise search for every Boolean function on three inputs.

## Which questions does a ledger answer?

For a fictional one-use power, [the delegation model](../../Law/Delegation.lean) stores vacancy, a principal and holder, or exhaustion. Lean proves that two histories have the same stored state exactly when every possible continuation produces the same replies. An exercise can distinguish holders and beneficiaries even when past responses match. A refusal preserves the state. [The controls](development.txt) include 13,824 three-event histories. Two paths through different initial holders can leave the same state and replies. An auditor asking who held the power first would need the history.

The [2016 UNIDROIT Principles, Article 2.2.5](https://www.unidroit.org/wp-content/uploads/2021/06/Unidroit-Principles-2016-English-bl.pdf#page=7) present a different question. Consider a principal who authorizes an agent to order paper. The agent orders chairs. One supplier has been led by the principal reasonably to believe that the agent could represent the principal for this purchase. A second supplier holds the same beliefs for reasons unconnected to the principal. The actual grant can be identical. The model needs to distinguish the recipients when deciding whether the principal can invoke the defect against them. See also the [official commentary](https://www.unidroit.org/english/principles/contracts/principles2016/principles2016-e.pdf#page=134).

The first translation collapses a restricted and a broad grant into the same event. Even supplying the entire grant list cannot reconstruct what induced a particular party's belief. An input called “principal is barred” would simply outsource the conclusion.

## Two revisions after scoring

**A scoped relation.** [Agency.lean](Agency.lean) takes a complete list of covered acts for each principal and agent. It computes absence, excess or coverage. It separately asks for causal attribution and reasonable belief in representation and scope, keyed to principal, agent, third party and act. Lean proves that no function of actual grants, the projected grant history and the query can always reproduce the result. Two records can agree on all three and differ on the causal finding. A separate locality proof allows unrelated data to vary.

The [English draft](agency.law) is instantiated for one query by a Lean adapter. In 192 paired scenarios the recipients differed in 28. Across 384 queries the draft and the relation agreed on 128 outside this defect inquiry, 224 with the ordinary no-effect result and 32 with the principal precluded from invoking this defect. Preclusion never adds an actual grant. The model leaves ultimate enforceability open. The three-way output is our design choice. We assume a complete mandate, applicability of the model principles, and no ratification or later events. The draft alone has no general role binder or way to audit its adapter.

**Explanations independent of the layout.** [Reasons.lean](../../Law/Reasons.lean) asks which sets of disputed findings suffice for an effect when the fixed inputs stay the same. Try the [file with every flag open](all.case). Each sufficient set for qualification needs prior knowledge, insufficient present recall, fidelity, and one correctly paired event and freshness finding. The same two sets of five survive the split. The fictional edit adds confirmation to each. A label can change while the reasons stay fixed. A label can also stay fixed while the reasons change.

The [new checks](Explain.lean) compare against exhaustive enumeration of all partial assignments for every Boolean function on three inputs. For larger tables the checker verifies that each emitted set occurs, suffices and loses sufficiency on removal of each finding. Lean proves this last check excludes every proper subset. The checker also requires coverage of all supporting rows. Coverage alone cannot establish that every minimal set was found. We have no general completeness proof for the search. The explanations concern the chosen vocabulary and alternatives. They cannot establish causation or identify the persuasive legal rationale.

## Design consequence

Keep three questions available to a reviewer. Which provision fired? Which findings suffice? Which person's legal position is at issue? The first depends on drafting, the second on the set of alternatives, the third on roles and scope. A single trace of rule names loses too much.

The next useful test is a pair of independently written documents with the same words for different roles, or different words for the same role. Change the principal, recipient or act in just one place. Check whether the language catches the mistake, and ask another reader to predict the result from the canonical text alone.
