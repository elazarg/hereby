# When can a representation be substituted?

A rule author publishes a summary. A second author will use it to decide, allocate, review or act. The relevant question is **which uses preserve their answers for every allowed input**. We can ask this even when neither representation takes standards in force as primitive.

## One example across the models

Two statements $i,j$ describe the same delivery. Both name the same parties, item and due date. Under reading $r_1$ they are alternative grounds for one claim $c$. Under $r_2$ statement $i$ supports a separate claim $d$ and $j$ supports $c$. Use the same claim identities across readings. The complete admitted record $B$ contains $i$ and may contain $j$. For this comparison each supported claim demands one matching unit. No deliveries have occurred. Each delivery can satisfy one claim, with assignment allowed after the claims are identified.

| Reading | $B=\lbrace i\rbrace$ | $B=\lbrace i,j\rbrace$ |
|---|---|---|
| $r_1$ | $c$ | $c$ |
| $r_2$ | $d$ | $c,d$ |

The following conclusions use different parts of the same table.

- **Guidance.** Projecting all claims to a single instruction “deliver” gives the same answer in all four cases. On a menu distinguishing one unit from two, compliant choices can differ under exclusive credit.
- **Evidence.** Allow either single withdrawal as a hypothetical edit, even if it removes $i$. Under $r_1$ with both statements, [withdrawing](support.md#what-do-withdrawals-reveal) either leaves the claim supported. Under $r_2$ removing $j$ eliminates support for $c$. An evidentiary edit alone does not release an actual claim.
- **Performance.** If one unit can be credited to every matching claim, one always suffices. Under [exclusive credit](performance.md#which-claims-can-be-covered) two are needed in the bottom right case.
- **Shared uncertainty.** Suppose further information leaves just the top right and bottom left cases. One unit now suffices for certain. Reporting possible readings and possible records separately admits the bottom right case again. The answer changes even though both summaries are individually exact.
- **Control.** In those two remaining cases the unit has to go to $c$ and $d$ respectively. No [advance assignment](readings.md#one-reading-or-several) works in both. A policy assigning it to $c$ if $j$ is admitted and to $d$ otherwise works if the actor can observe admission in time.
- **Weight.** Instead assign equal weight to the two remaining cases, or equal weight to the opposite two. Both distributions give each reading and each record probability $1/2$. The chance that a unit suffices is respectively $1$ and $1/2$.

The [case model](../theory/cases.md) derives this table for live claims when positive support warrants affirmation, the judge follows that guidance and a recognized ruling creates the corresponding claims. Under a declaratory rule the table alone cannot determine which obligations are in force.

## The objects being compared

A **scenario** $\omega$ fixes the inputs that must agree across the questions being compared. For the table use $\omega=(s,r,B)$, a situation, a reading and a complete record $B\in\mathcal B(s,r)$. Keep other shared choices when needed. For example, a common allocation can matter across two creditors. Let $\Omega$ be the background domain of admissible scenarios and $L\subseteq\Omega$ the alternatives still open in a particular inquiry. In the table the domain has four members and the last inquiry has two.

1. A component supplies a relation $Y_\omega$ of [joint answers](readings.md#one-reading-or-several). A deterministic function is the singleton case. Distinguish inapplicability, unresolved questions, and a lack of compatible scenarios. The last is reported separately before testing any guarantee.
2. To compose with a second component accepting $y$ and returning $z$, retain $(\omega,y,z)$ exactly when $y\in Y_\omega$ and $z\in Z_{\omega,y}$. Use the [same witness](kinds.md#what-is-a-theory) for every shared choice. Hiding a coordinate before matching can admit incompatible witnesses. The [recombination test](interfaces.md#when-can-two-accounts-be-developed-independently) characterizes exact reconstruction from two projections.
3. A question fixes what counts as success, who controls each choice and what they observe. For a proposed act $x$, let $G_x\subseteq\Omega$ be the scenarios where it succeeds. For instance success can require at least one authorized outcome and compliance in **all** of them. A deterministic account, an official's discretion and uncertainty about facts can yield the same set of answers with different guarantees.

Fix a family of allowed questions and changes before comparing representations. Two representations on common inputs are **interchangeable for those uses** when every listed use gives the same answer on both. A summary suffices exactly when each answer [factors through it](interfaces.md#what-may-stay-hidden). Adding uses can only refine the distinctions required. To go beyond this definition we need tests stated in terms of the structures supplied.

## Which correlations does a decision require?

Suppose a component reveals $p[L]$ for each of a nonempty family $\mathcal P$ of observations $p:\Omega\to Z_p$. In the table use the two coordinate projections. The largest set consistent with these reports is

```math
\widehat L=\lbrace\omega\in\Omega\mid
    \forall p\in\mathcal P,\ p(\omega)\in p[L]\rbrace.
```

This is the [closure from a relation](constructions.md#1-dependence-on-a-view). Relate a scenario to each tagged value $(p,p(\omega))$. Then $\widehat L=[E]E_!L$ for that relation $E$. Indeed $L\subseteq\widehat L$ and their reports agree. Structural restrictions in $\Omega$ are retained. The [finest partition test](readings.md#the-finest-independent-partition) concerns recovering an entire relation. A particular question can need less.

**Decision theorem.** Fix a success event $G\subseteq\Omega$. The first two rows require exact answers for every nonempty $L\subseteq\Omega$. For the last take finite nonempty $\Omega$ and supply the probability distribution of each $p$ instead of its possible values.

| Question | Exact condition |
|---|---|
| Is success guaranteed, $L\subseteq G$? | $\widehat G=G$ |
| Is success possible, $L\cap G\ne\varnothing$? | $\widehat{\Omega\setminus G}=\Omega\setminus G$ |
| What is the probability of success under any joint distribution? | $\mathbf 1_G=\sum_{p\in\mathcal P} f_p\circ p$ for some real functions, with finitely many nonzero terms |

Call a set closed if it equals its reconstruction. If $G$ is closed, $L\subseteq G$ implies $\widehat L\subseteq G$ by monotonicity. Otherwise $G$ and $\widehat G$ have identical reports and opposite guarantees. The empty set is closed. Apply the first result to failure for the second, and the [marginal probability theorem](readings.md#which-probability-tables-suffice) for the third.

Equivalently, every failure of a guarantee must be detectable by **one** reported observation whose value never occurs on success. In the delivery table the single failure of one-unit sufficiency requires seeing both coordinates. Each value separately also occurs on success. Yet possibility of sufficiency is determined because the failure set is a singleton and is closed.

### When do all three tests agree?

Take a full finite product of nonempty sets and report each coordinate separately. The following are equivalent.

1. Both possibility and guarantee are determined for all $L$.
2. The probability is determined for all joint distributions given the coordinate distributions.
3. Success is constant or depends on just one coordinate.

Indeed the first condition makes success and failure products of their coordinate projections. Unless one is empty, their disjointness requires disjoint projections on some coordinate, which therefore decides the question. For the second, the indicator is a sum of functions of individual coordinates. If two summands were nonconstant, choosing their lower and higher values independently would give at least three distinct sums. The third condition plainly implies both others.

**Why the domain matters.** On just $00,01,10$, the event $00$ has indicator $1-x_1-x_2$, so its probability is determined. The alternatives $\lbrace01,10\rbrace$ and the full domain have identical coordinate sets but disagree on whether $00$ is possible.

## What changes when an actor sees a signal?

Fix a nonempty set of acts $X$ and a view $v:\Omega\to V$. Success of the [policy](plans.md#can-a-subject-follow-the-rules) $\pi:V\to X$ in a scenario means $\omega\in G_{\pi(v(\omega))}$. Even if both set questions are settled by the reports for every constant act, the policy questions can fail.

Let $(t,b)$ range over two bits. The correct desk is $t$ and an applicant sees sign $b$. The two coordinate reports suffice for every fixed desk. On $\lbrace00,11\rbrace$ following the sign guarantees success. On the full product no policy does, although the reported sets are identical.

**Repair.** Report the images of $(v,p)$ for each $p\in\mathcal P$. Using these enlarged reports on both sides, the guarantee for each fixed policy is determined iff the guarantee for each constant act is. Necessity uses constant policies. Conversely, the new reports give the old reports separately within each view. Compare two sets with equal new reports. In each realized view they agree on the guarantee for the one act the policy selects there. Combining the views proves the assertion. The same argument works for possibility. For probabilities, report the distribution of each pair and apply the argument conditional on each view of positive mass in the finite model.

This condition can be checked by applying the constant-act test to the original maps restricted to each view class. The reporter needs to preserve which signal goes with which facts. It need not reveal those facts to the actor.

## What changes after an operation?

Three operations on the same data can answer different questions.

| Operation | What remains fixed | What can change |
|---|---|---|
| Withdraw an item from a record for comparison | Facts and reading | Admitted grounds and warranted answers |
| Amend an instrument in a comparison | The stated cases and shared interpretive choices | Content and consequences under the amended version |
| Perform a release | The rule governing releases | The actual situation, including force if the release counts |

A real withdrawal or amendment can itself be an event. A hypothetical edit can instead create another description of the same case. Specify a correspondence between the inputs before comparing results. Keep an invalid edit distinct from a valid edit yielding a negative answer.

For a set of deterministic operations $\delta$ on descriptions $m$, extend partial operations by a persistent invalid result with its own observation. A summary $p$ can answer current questions **and update itself** exactly iff current answers factor through $p$ and

$$
p(m)=p(m')\quad\Longrightarrow\quad p(\delta m)=p(\delta m')
\qquad\text{for every allowed }\delta .
$$

Necessity follows by using the same update on equal summaries. Conversely define each update by any representative and induct on the number of operations. This is [stability](interfaces.md#what-crosses-time) for deterministic operations. Preserving answers after each isolated edit can still lose their joint effect. In one file either of two items suffices for a claim, in another the claim is unconditional. Every single deletion from the full file gives the same answer in both. Deleting both distinguishes them.

The three comparisons call for different identities. [Grounds](support.md) identify what can be challenged, [claims](performance.md) identify what can be discharged, and [instruments](documents.md) identify what can be changed. The [withdrawal budget theorem](performance.md#what-can-be-recovered-from-withdrawals) states how much identity can be recovered when a reviewer can challenge only a bounded number of statements.
