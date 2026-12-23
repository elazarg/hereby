# What does a book represent?

The [metatheory](https://github.com/formal-law/normative-metatheory) studies possible accounts of standards, choices, evidence and institutional change. The [kernel](kernel.md) computes conditional answers to questions about tuples. To relate them, say which tuples answer which questions, what counts as the same case, and which changes the comparison must respect. The executable has no dependency on these mathematical notes.

Consider the [registry](../books/registry.law). Ada presents a release of rent without leave. The following queries can be run from the repository root after building.

```sh
law=.lake/build/bin/law
"$law" ask books/registry.law 'violation(Ada,rent,first)'
"$law" ask books/registry.law 'release(rent,first)'
"$law" ask books/registry.law 'live(rent,second)'
```

The answers are `always`, `?signature` and `¬?signature` respectively. One interpretation takes the live claims as force, the violation as a test of the filing rule, and effective release as recognition of the attempted release. The clerk records the filing whether or not the signature is authentic. Recognition of a **filing for the register** would give a different answer. A question about whether Ada has an alternative permissible act would need a menu too.

The [Lean experiment](../experiments/realization/README.md) tests this reading with the filing rule itself included in force. Of 28 selected Boolean answers, eight suffice to identify the system when effective acts may change balances freely. Six suffice when the observer already knows the carry rule. Both minima are sharp for the specified model classes.

A different question asks how many answers can expose an impossible account. [The conflict proofs](../experiments/realization/Conflicts.lean) show that three always suffice with unspecified effects and two with the carry rule. For instance, under the genuine signature, suppose opening rent is absent and repairs go from live to absent. Without rent there is no grant, so the filing must preserve repairs. With unspecified effects every pair of these answers has an explanation.

## Combining answers from different reviewers

How many people must support each reported answer so that **one account can explain the whole report**? Fix a nonempty panel. Each person gives answers from a single possible system under the same reading. The panel can leave questions unanswered.

[Quotas.lean](../experiments/realization/Quotas.lean) connects the existing audit bound to a [quota rule for judgment aggregation](https://personal.lse.ac.uk/list/PDF-files/QuotaRules.pdf). For every positive integer k these guarantees are equivalent on a finite set of questions.

1. Every incompatible file has an incompatible subset of at most k signed answers.
2. For every finite panel size n greater than zero, any collection of answers each disputed by strictly fewer than n/k voters has a common explanation.
3. The second guarantee holds for panels of size k + 1.

For the first direction, any k accepted answers together have fewer than n dissenters even when we add the dissent counts. Someone supports all of them. The audit guarantee gives one explanation of the whole file. Conversely, suppose all small subsets have explanations. For a larger file, choose k + 1 different entries. By induction, each voter can explain the entire file except possibly one different chosen entry. Each entry has at most one dissenter. The quota guarantee gives a common explanation.

For the registry with the carry rule, **strict majority** suffices. With unspecified effects, **more than two thirds** suffices and exactly two thirds can fail. Let each of three reviewers support a different pair of the incompatible answers about opening rent and the two repairs balances above. Each entry gets two votes. The distinction between an exclusive and inclusive threshold matters. A stricter quota can leave a question unresolved.

These results concern what one system can explain. They say nothing about who has legal authority to vote or whether the collective answer is true. The [panel experiment](../experiments/judgments/README.md) tests the majority case directly on book outputs.

## The common mathematical object

For a fixed [book](../Law/Book.lean) and choice of provision switches, take the admissible assignments $w\in\Omega$ and a list $X$ of requested tuples and clause applications. The [model](../Law/Model.lean) supplies the table

$$
Q(w)=\lbrace x\in X\mid x\text{ evaluates to true at }w\rbrace .
$$

[Model.enumerate](../Law/Decision.lean) reads chosen ports together. One assignment can contain a whole sequence of events. In the registry use points $(w,t)$, with $t$ a date. A reading can be fixed across the table by choosing a particular assembly of books. A distinct assignment need not be a distinct observation, a new interpretation or a unit of probability.

Under the [realization test](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/theory/realization.md#correspondence-between-two-descriptions), the author fixes the points, a correspondence to situations and a reading of the answers. Now check coverage and agreement. These are separate obligations. For example, the registry covers the two stated signature histories. It does not supply every filing sequence that a more general system of powers might allow.

| Question | Candidate reading | Extra condition or limit |
|---|---|---|
| Which standards are live? | `live(c,t)` in the registry, `owns(p,t)` in [title](../books/title.law) | A provision switch enables applications of a label. A live claim can change while every switch stays on. |
| How are alternatives ranked? | [Debt priority](../cases/de-appropriation/rules.law) uses `ahead` and filters out dominated candidates. | For a preorder interpretation check the order laws on the stated domain. A relation name carries no such guarantee. |
| Which acts may be chosen? | [Filing](../books/filing.law) supplies `compliant` and `feasible`. | The latter also tests resources and timing. A planner uses whichever success relation the caller selects. |
| What did the evidence warrant? | [Admitted support and opposition](../library/evidence.law), then a [chosen finding rule](../examples/parts/unopposed.law) | [Actual truth](../examples/parts/order-of-death.law) can vary independently. Issuance, settlement and review would need further observations. |
| What can a person use? | True tuples of designated reports | Availability, permission to rely and actual knowledge can differ. |
| What does an action change? | A time-indexed rule or a move in an [interaction](../experiments/interaction/README.md) | Changing a switch for comparison supplies no fact about who could enact the change. |

**Finite expressiveness.** With fresh names, finite nonempty sorts and fixed provisions, any finite table of Boolean answers can be *stored*. Name the points as one sort and put one positive row per true entry in a closed input relation. A definition can copy the relation to an output. This gives an extensional realization by explicit point argument. It does not turn point names into alternative assignments for `across`. To have one assignment per point, a table with $n\ge 1$ points needs at least $\lceil\log_2 n\rceil$ free bits since $m$ bits give at most $2^m$ assignments. This bound is attained at the level of tables. Use distinct bit strings, exclude unused strings by an assumption and define each answer by matching its true rows. The [enumeration limits](kernel.md#limits-and-next-experiments) still apply. Neither construction explains why a standard is valid or a transition possible.

## Where the reading matters

### Two grounds or two debts?

```sh
"$law" why books/ledger.law 'payable(rent,5)'
"$law" value books/ledger.law 'sum a:Amount (payable(rent,a))'
```

In the [ledger](../books/ledger.law) both Invoice and Lease always apply. The rent total is five. `payable(rent,5)` is one tuple. To represent two separately releasable debts with those same terms, include a debt identity in the relation and in the sum. Counting applications would also count two independent proofs of a single debt.

A `Law.Ground` in the kernel identifies a local application by label, head and witness bindings. Its condition combines the provision switch, body and coverage guard. In [market](../books/market.law), naming both grounds guarantees coverage, although the witness varies with the disputed pass. In [mandate](../books/mandate.law), `effective(Thu)` can hold by a provider answer with no supporting application.

Use the [single-ground test](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/research/support.md#representation-of-a-reason-by-a-single-ground) before identifying an application with a conjunction of admitted items. An application requiring absence of a pass can turn off when a pass is added. That behavior already violates monotonicity if the items record presence alone. The [recovery theorem](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/theory/recovery.md#identification-by-withdrawal-of-evidence) assumes individually sufficient positive items. That theorem also needs the specified release and credit experiments. `why` alone cannot perform that inference.

### Which cases are the same?

[Model.distinguish](../Law/Decision.lean) compares one tuple where both books admit the same assignment on their combined parameter vocabulary. Equal parameter identities are shared and all provisions are enabled. It reports an error if the domains have no common assignment. Agreement leaves other tuples, differing domains and grounds open.

The following two books illustrate why the matching rule matters. Call them `left.law` and `right.law`.

```text
input p()
vary p() = f
define answer()
  under Direct if p()
```

```text
input p()
vary p() = not f
define answer()
  under Reverse if not p()
```

```sh
"$law" distinguish left.law right.law 'answer()'
```

The command reports agreement. Both answers equal the finding `f`. At equal values of the **input tuple** `p()`, the answers are opposite. Change the second body to `if p()` and both comparisons reverse. Either matching convention can be appropriate. If shared facts are intended, first align how each side obtains them or compare rows joined on those facts.

There is another distinction even on a common assignment. Suppose `p()` varies freely and `known()` is defined by `across every record (p())`. Its answer is always false. Retain only rows with `p()` true in that result and it stays false. Rebuild with `assume p()` and it becomes always true. The second operation changes the range of the internal quantifier. The [restriction test](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/research/belief.md#knowledge-under-restrictions-on-the-record) says when the operations agree.

### Does the report suffice?

[Choice.prepare](../Law/Choice.lean) takes all output tuples of the named action relation as candidates. With the book fixed, let $L(w)$ be its true candidates and $v(w)$ the reports. For an external menu $M$ the actions safe at a realized report $z$ are

$$
M\cap\bigcap_{w:\ v(w)=z} L(w).
$$

This gives the [policy test](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/theory/cases.md#joint-possibilities-and-feasible-decisions). A fixed truth set restricted to smaller menus models precisely the [constraint rule](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/research/models.md#canonical-representatives). It cannot express choosing $x$ alone but rejecting it when a better $y$ is offered. A book can make the menu itself an argument and compute a different answer for each menu.

```sh
"$law" plan books/filing.law feasible
"$law" plan books/filing.law feasible visible
"$law" reports books/inquiry.law correct east west district
"$law" inquire books/inquiry.law correct east west district
```

In filing, neither of the two records lacks an option. Their acceptable sets are disjoint. The visible release allows Jo to file for the other holder. In [inquiry](../books/inquiry.law), a fixed list needs all three reports. A policy first asking for the district needs only its register next. The [report comparison theorem](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/research/inquiry.md#simplification-of-reports) concerns achievable depth with total reports and stable answers. It does not promise the same tree or the same list of safe choices at its leaves.

### Can the report guide action without identifying the facts?

In [slips.law](../experiments/realization/slips.law), exactly one of three desks is closed. A slip names one open desk. Each of three possible closures allows two slips, giving six admissible assignments.

```sh
slips=experiments/realization/slips.law
"$law" plan "$slips" safe
"$law" plan "$slips" safe hint
"$law" ask "$slips" 'known(A)'
```

Without the slip there is no policy. With it the courier can always use the named desk. The last query gives `never`, as it does for B and C. Each slip rules out one closure but leaves two possible. Indeed every pair of closures can give the same slip. The [overlapping reports theorem](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/theory/realization.md#overlapping-reports) shows why a test of which facts about the closure can always be recovered would miss the value of this report. It also shows that three actions are necessary to separate these two arrangements.

[Slips.lean](../experiments/realization/Slips.lean) checks these six cases and proves the policy difference. Success depends on the menu. Suppose only A and B may be closed and the courier must choose between A and B. A slip naming C is possible in both situations. Seeing which desk is closed would suffice here. The slip falls short, which rules out a single ranking per slip that enforces safety on every feasible menu.

## Beyond a single table

- The [interaction experiment](../experiments/interaction/README.md) builds histories with a view for each role. Its permit protocol distinguishes an available but uninformative reply from an unavailable request. A useful private tip can settle eligibility while the rule using only official reports still fails to certify the decision.
- The [amendment experiment](../experiments/interaction/Amendment.lean) carries the active document between sittings. The old rule governs the new motion. Under its [procedure](../experiments/interaction/assembly/procedure.law), only a uniquely consistent yes enacts the motion. Rejection, two consistent answers and no consistent answer all retain the old text. The chair can distinguish them. A summary keeping only the resulting text loses this information. Whether every classified vote counts or only an enactment counts requires specifying the event whose recognition is being tested.
- The [confidence experiment](../experiments/confidence/README.md) supplies separate judgments about weights on joint records. An unweighted set of worlds alone specifies no belief or standard of proof.

## What Lean proves

| Source | Statement used here |
|---|---|
| [Model.correct and Model.grounds_correct](../Law/Model.lean) | Compiled answers and supported applications agree with execution. |
| [Projection.factors_iff and common_rule_iff](../Law/Projection.lean) | An answer depends only on the proposed summary exactly when it agrees on equal summaries. The second theorem compares subjects across records, as in the [charter](../examples/properties/charter.law). |
| [Choice.uniform_iff and inquiry_iff](../Law/Choice.lean) | Local safety is equivalent to a policy of the stated reports, including the case of one adaptive request followed by a decision. |
| [Reading.represents_iff](../experiments/realization/Reading.lean) | Signed output tuples of a model admit a common normative explanation exactly under the stated domain, output and witness tests. |
| [Reading.identifies_iff](../experiments/realization/Reading.lean) | Given existence, the account is unique iff denying any surviving live standard destroys all witnesses for some positive answer. |
| [Reading.pool](../experiments/realization/Audit.lean) | Separately explainable files admit one system if every sample up to the conflict bound occurs together in some file. |
| [Reports.substitutes_iff and full_information_iff](../experiments/realization/Reports.lean) | For overlapping reports, essential groups determine whether one report preserves all the policy successes of another. Against full information the test is equivalent to the existence of a suitable ranking per reply. |
| [Realization.same_policies_iff](../experiments/realization/Choice.lean) | For a fixed assignment and action predicate, two report schemes give equal policy-expression answers on all finite files and menus iff they separate the same pairs with incomparable acceptable sets. |
| [Interaction.Layer.knows_after_iff and common_iff](../experiments/interaction/Interaction.lean), [policy_iff](../experiments/interaction/Policy.lean) | The experiment proves its knowledge update, group reachability and uniform choice with nonempty replies. |

These results justify particular mathematical steps. The [verification boundary](kernel.md#what-lean-establishes) distinguishes the statements from the tested algorithms. Connecting a particular book to a normative account still requires the interpretation, its domain and the appropriate preservation argument.
