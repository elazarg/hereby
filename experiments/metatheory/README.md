# Normative systems and their representations

## Part A. Normative systems

**What is in force, what does it require, and who can change it?** Fix situations $s$, actors $a$, menus $\mathcal X$ of acts and possible successors $t\in U(s,e)$ after event $e$. In our main model a **normative system** $k$ consists of four maps.

| Map | Question |
|---|---|
| $V_k(s)\subseteq N$ | Which identified standards are in force? |
| $R_k(s,a)$ | How does a preorder compare the actor's alternatives? |
| $C_k(s,a,\mathcal X)\subseteq\mathcal X$ | Which available acts are permissible? |
| $T_k(s,e)\subseteq U(s,e)$ | Which occurrences count as institutional or normative acts? |

Require **inertia**. If $t\in U(s,e)$ and $V_k(t)\ne V_k(s)$, then $t\in T_k(s,e)$. A recognized act can leave force unchanged. A **kind** generated from standards specifies a class of possible force maps, a rule deriving value and guidance from force and facts, and a rule recognizing events. [Other accounts](kinds.md#one-frame-four-observations) can take a preference or guidance as primitive.

A **ruling** is an official act announcing an answer. Guidance tests whether it is warranted. Recognition determines whether it takes effect. It [settles](institutions.md#finality-and-fallibility) the issue if it takes effect and every recognized result puts precisely that answer in force for the issue. An item of **evidence** is a possible input to the record used to judge an issue.

**Which systems are law?** The maps alone do not distinguish a legislature from a club. [Public jurisdiction and authorized institutions](law.md#a-public-institution), [custom](law.md#two-tests-for-legal-custom) and [moral impact](law.md#law-and-morality-as-a-pair) place different restrictions on systems or pairs of systems. [Moral codes and conventions](kinds.md#three-kinds-on-the-same-frame) can share rules of choice and change with law. Each proposed distinction needs identifiable inputs and a mathematical condition.

The [sources and memory tests](kinds.md#how-much-history-is-needed) separate which inputs force may consult from how much of their history it can remember. A moral promise can require memory. A legal custom can depend on current practice alone.

A [theory](kinds.md#what-is-a-theory) is a class of models. On common data, inclusion is specialization, intersection combines requirements, and a nonempty intersection witnesses compatibility. Across descriptions specify the shared observations first. The [projection table](expressiveness.md#what-survives-projection) shows which differences remain when some observations are hidden.

### From standards to cases

**[The bridge from an admitted record to discharge](bridge.md)** follows the same claims through evidence, warranted findings, the ruling actually issued, its effect on force and subsequent performance. Declaratory and constitutive rulings can settle the same answer yet impose different obligations. The [release theorem](bridge.md#which-differences-in-force-can-later-conduct-reveal) identifies what later conduct can reveal. Two systems can agree on every withdrawal of evidence and every release tested separately, yet disagree when [a release follows a withdrawal](bridge.md#which-evidence-supports-a-claim-that-this-person-can-release).

## Part B. Representations of cases

**What must a representation preserve for an intended use?** Fix a reading $r$ compatible with the system and an admitted record $B$ at $s$. The scenario $\omega=(s,r,B)$ can itself be a situation for Part A. A collection of scenarios specifies the alternatives left open. Distinguish a choice left to a decision maker from uncertainty about which scenario holds.

Start with [two statements and one delivery](composition.md#one-example-across-the-models). One unit can suffice under every remaining reading while no assignment in advance works for all of them. [Changing what the actor observes](composition.md#what-changes-when-an-actor-sees-a-signal) can change the answer again.

| Question | Exact comparison |
|---|---|
| What could establish or defeat a claim? | [Support, priority, scope and withdrawals](support.md) |
| Which cases must share an interpretation? | [Compatible readings, independent blocks and partial weights](readings.md) |
| Which commitment has been satisfied? | [Claim identity, resource limits, credit and remedies](performance.md) |
| Can one representation replace another? | [Possibility, guarantee, probability and change](composition.md) |

The [shared notation](kinds.md#shared-notation) connects the parts. The [construction index](constructions.md) gives the mathematical operations common to both.

## Scope of version 1

We compare **normative systems, the institutions that apply them, and representations used to answer questions about them**. This version fixes the following families of questions. The examples are tests of the mathematics. None of the definitions depends on a particular language, jurisdiction or program.

| Question | Models to compare | A distinction to preserve |
|---|---|---|
| What gives a standard force? | [Kinds](kinds.md), [legal origins](law.md), [practice](practice.md), [authority](authority.md) | Same conduct, different grounds for change |
| What should be done? | [Menus](models.md), [value and duties](violations.md), [ethics](ethics.md), [coordination](comparison.md) | Better, permissible, required, jointly feasible |
| Who owes, acts or decides? | [Positions](roles.md), [overlapping roles](participation.md), [organizations](organizations.md), [documents](documents.md) | Identity of the party, performer, claim and instrument |
| What does the record establish? | [Grounds and coverage](support.md), [proof and adjudication](adjudication.md) | Contrary support, missing evidence, conflict, wrong finding |
| What may vary together? | [Readings and weights](readings.md), [belief](belief.md) | Shared reading, local discretion, uncertainty about facts |
| What can an actor secure? | [Plans](plans.md), [communication](communication.md), [capacity](capacity.md), [inquiry](inquiry.md) | Available act, informed policy, guaranteed result |
| What happened to a commitment? | [Performance, resources and remedies](performance.md), [institutional effects](institutions.md) | Attempt, compliance, credit, release, default and settlement |
| What can change, and through what power? | [Generation and memory](force.md), [institutional performance](implementation.md), [causal assumptions](causes.md) | Occurrence, recognition, effect and responsibility |
| When can a description be replaced? | [Composition](composition.md), [interfaces](interfaces.md), [projection](expressiveness.md) | Agreement today, under intervention, and under later use |

**The boundary.** We take candidate contents, readings, factual possibilities, allowable interventions, information and evaluative criteria as specified mathematical data. A theory may derive some of them from others. We study consequences, compatibility, representation and recovery under the stated assumptions. We leave the following tasks outside this project.

- Choosing the morally right code, the correct reading of an actual enactment or the facts of a real dispute.
- Discovering meanings from natural language, designing a rule syntax, implementing inference, or studying evaluator performance.
- Explaining cognition, social evolution, causation, economic behavior or probability in general. A model of one of these enters only through the observations, powers, constraints or outcomes it supplies here.

Crossing those boundaries would make the comparison depend on unresolved choices of interpretation, empirical model or implementation. For example, the same proof about a report must work whether its reliability was measured, stipulated or disputed within bounds. A new subject matter belongs as an instance of the table. Add structure only when two descriptions previously identified give different answers to one of its questions, or when a proof shows which assumptions permit an existing distinction to be removed.

Most comparisons use finite records, choices or cases. Each result states its own assumptions. Finite histories can have unbounded length. No claim of decidability, exhaustive coverage of philosophical positions or universal representation is intended.

## Conduct now

For one actor at one state, write $xEy$ when the presence of $y$ rules out $x$. On a menu $\mathcal X$ take

$$
C(\mathcal X)=\lbrace x\in \mathcal X\mid \nexists y\in \mathcal X,\ xEy\rbrace.
$$

A loop rules out an act even alone. Fill a looped row with every rival, since its remaining entries cannot affect any answer. Then **the entire relation is forced** by $xEy\iff x\notin C(\lbrace x,y\rbrace)$.

This reduction works exactly when a chosen act survives removal of other options and an act chosen on each of a nonempty family of menus survives their union. The [pair theorem](models.md#one-relation-on-acts) proves both directions, including infinite menus. Constraints, greatest, maximal, complete and filtered rankings all fit. If several rivals must be present together, [minimal forbidden sets](models.md#how-many-rivals-are-really-needed) give an exact extension on finite menus under the first condition alone.

For a [partial preference given knowledge](models.md#information-restriction), put $xEy$ when $y$ is strictly better than $x$ under the preorder for that view. A different question arises when each possible situation has its own ranking. To permit only acts that are maximal in every compatible situation, take the union of their exclusions. A [maximal rule staying within those permissions exists exactly when the combined strict preferences have no cycle](models.md#one-decision-under-several-possible-codes).

## Conduct after events

Let $s\xrightarrow e t$ be possible occurrences. A label may identify an actor and act, including which answer was issued in a ruling. Each state has its current observations, for instance the relation above for every actor. Require preservation of branching choices, including what is available after each possible outcome. A proposed identification of states is then exact iff identified states agree on current observations and, for each label $e$, can reach exactly the same **classes** of states. To observe recognition, distinguish recognized and unrecognized labels.

There is a [unique coarsest such partition](interfaces.md#smallest-state-preserving-future-possibilities). Thus the smallest state remembers exactly what can affect present observations or later possibilities. For example, $k$ possible grants can leave all current permissions identical yet require [all $2^k$ states](interfaces.md#how-much-state-does-a-code-need) to predict the effects of later acts. Conversely histories with different issuers can merge when no retained question or later event can tell them apart.

[Predicting an update](interfaces.md#is-the-update-enough-to-predict-the-process) and predicting which events are available are separate tests. Suppose a single duty first applies after four identical events and then persists. With a permanent grant and no other inputs, [independent transmission needs three silent standards](force.md#how-long-can-a-duty-remain-dormant). A general deterministic update needs only two.

With arbitrary finite hidden memory and a free basis [the two models agree on conduct](force.md#basis-and-persistence) when all events are authorized and duties start absent. **Changing which observations are available can separate them again.** If neither founding grant alone yields a duty after a given sequence, [their combination cannot yield it by independent transmission](force.md#can-different-founding-grants-act-jointly), however many hidden standards are available.

The reductions of acts and states compose. If observations are permissions on every menu, replacing those observations by the normalized relations preserves and reflects equality at each state. It therefore leaves **exactly the same admissible state identifications**.

## From force to guidance

A generative theory supplies standards in force $F$ and rules for conduct and change. For act $x$ let $W(x)$ be the standards in $F$ that it violates. Rank by $xRy\iff W(x)\subseteq W(y)$. Retaining $R$ distinguishes ties from incomparability, which maximal permission alone cannot do.

A mandatory subset determines a permission set $Q$. With standards freely chosen, **$(R,Q)$ is realizable exactly when $R$ is a preorder and $Q$ is upward closed**. A single stock supporting every such threshold needs exactly [one standard per class of tied acts](violations.md#a-ranking-and-a-permission-threshold). The construction includes an impossible standard if there is a greatest act. It represents comparisons and permissions. Reproducing the effect of releasing a particular duty may require its identity as well.

The [joint inverse theorem](force.md) tests whether one fixed stock can explain observed rankings, permissions and recognized events together. It also identifies when those observations can be traced to founding grants independently.

## How to use the comparisons

Specify which inputs may vary, which witnesses must remain the same, and which questions or interventions are allowed. Two cases merged by a summary and separated by one permitted question refute adequacy. A positive result must work across all the stated cases. [Examples of what can stay hidden](interfaces.md) and [the research trail](sources.md) give further points of entry.
