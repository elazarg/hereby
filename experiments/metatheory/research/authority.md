# Grounds, commands and practical authority

Three distinct questions concern the same directive. Which facts support its validity? Why do people obey? Should they let it replace their own deliberation? These models give separate answers.

## Grounds as minimal sufficient facts

Fix a finite vocabulary $F$ of independently variable facts, and a question $q$ such as the validity of one directive. A positive support model gives an antichain $\Gamma_q\subseteq 2^F$ of sufficient grounds, none properly containing another. On facts $B\subseteq F$ it answers

$$
q(B)=1\iff \exists L\in\Gamma_q,\quad L\subseteq B .
$$

**Representation.** This is exactly a monotone binary answer on the full space of fact sets. Take the inclusion-minimal true sets. Every true set contains one by finiteness, and the minimal true sets of any such presentation are precisely its generators. Thus the translations are inverse. On unrestricted facts, conjunction takes the minimal pairwise unions of grounds and disjunction the minimal members of the two families together. An empty family means never, a family containing the empty set means always.

For social facts $F_0\subseteq F$, dependence on $B\cap F_0$ is equivalent to $\Gamma_q\subseteq 2^{F_0}$. Otherwise removing a nonsocial member from a minimal ground refutes dependence. On restricted observations the converse can fail. If enactment and moral approval always coincide, either singleton may generate the same force. The [source test](kinds.md#sources-and-moral-limits) addresses observable dependence. Identifying grounds requires richer variations or direct observations of the grounds.

A repeal can defeat an earlier grant. To allow that behavior replace $L$ by a disjoint pair $(L,D)$ requiring $L\subseteq B$ and $D\cap B=\varnothing$. Every answer then has a presentation by taking $(B,F\setminus B)$ for every true input. For a canonical representation take **all** sufficient pairs minimal under coordinatewise inclusion. A true input has a minimal sufficient subpair of its full description. Selecting just some explanatory grounds from among these is extra structure. Sufficient conditions alone settle no priority of [interpretive explanation](https://plato.stanford.edu/entries/law-interpretivist/).

## A command model

In a finite population let $p_{ab}$ be the fraction of sampled directions by $b$ to $a$ that $a$ follows, with zero for no sample. Fix thresholds $\theta,\eta\in(0,1]$. One [Austin-inspired](https://plato.stanford.edu/entries/austin-john/) sovereign test for $b$ requires a fraction at least $\eta$ of the other members to have $p_{ab}\ge\theta$, and $p_{bc}<\theta$ for every other $c$. Assume at least two members.

For each candidate directive $d$ specify a live interval, issuer $b$, subject $a$, compliant acts $L_d$, and expected imposed losses $k_d(x)\ge0$. One command theory counts exactly the live directives of qualifying issuers with nonempty proper $L_d$, zero loss for compliance and positive loss on every violation. Read $L_d$ as its content in a force model. This does not on its own generate [powers](roles.md), and change of issuer can disrupt continuity even if every text survives.

For a compliant act $x$ and violation $y$ with baseline payoffs $u$, compliance weakly maximizes net payoff between them iff $k_d(y)\ge u(y)-u(x)$. Thus a command can be valid in this model yet fail to induce compliance. Conversely a positive behavioral response to a cost requires no sovereign. See [economic analysis of law](https://plato.stanford.edu/entries/legal-econanalysis/).

## Authority as a reason and as a service

For each state $s$ give the subject independent reasons $r\in J$ with scores $u_r(s,x)$. Let $U(s,x)=\sum_{r\in J}u_r(s,x)$. An issuer observes $i(s)$ and directs act $d(i(s))$. In one model of [preemption](https://plato.stanford.edu/entries/legal-obligation/), following the directive in deliberation replaces the score by

$$
U_d(s,x)=\lambda [x=d(i(s))]+\sum_{r\in J\setminus E_d}u_r(s,x),\qquad \lambda>0 .
$$

The exclusion set $E_d$ is observable in this theory. Setting it empty gives ordinary weighting. Holding other inputs fixed and varying an excluded reason alone cannot affect the resulting order. With arbitrary independent variation of each reason’s act scores, a finite directive bonus and at least two acts, this invariance **identifies** exclusion. An included reason can reverse a pair by sufficiently large variation. [Bounded observations need not identify it](expressiveness.md#3-excluding-a-reason-and-outweighing-it-can-coincide).

A separate version of [Raz’s service conception](https://plato.stanford.edu/entries/authority/) tests how well the subject conforms to independent reasons. Fix finite states with positive probabilities, common finite nonempty acts, and the subject’s unaided policy $b(v(s))$. Require

$$
d(i)\in\arg\max_x\mathbb E[U(s,x)\mid i(s)=i],
\qquad
\mathbb E[U(s,d(i(s)))]>\mathbb E[U(s,b(v(s)))] .
$$

The first condition models dependence on the subject’s reasons. The second asks for improvement under actual compliance. If $i$ refines $v$, conditional optimization guarantees weak improvement, strict exactly when the old policy is suboptimal on some issuer information cell. Indeed the old action is constant there, and every cell has positive probability. If the subject already optimizes and the issuer sees no more in the sense that $v$ refines $i$, strict improvement is impossible by the same argument in reverse.

An accurate adviser can pass this test without excluding any reason. A directive excluding everything can favor the worse act in every state. Neither preemption nor better information by itself confers [institutional authority](law.md).

## Does valid law bind this person morally?

Fix a person $a$ and situation. Write $L_a$ for the valid legal directives addressed to $a$. Distinguish a moral duty **because of** the directive, $B_a\subseteq L_a$, from an independent moral duty of the same content, $M_a^0$. With a common vocabulary of duty tokens, one additive model gives total moral duties $M_a=M_a^0\cup B_a$.

Several versions of [political obligation](https://plato.stanford.edu/entries/political-obligation/) can be compared as tests selecting $B_a$. General obligation selects $L_a$, rejection of general and special obligations to obey selects $\varnothing$. A consent version selects directives within the scope of an unrevoked undertaking by $a$. A fair-play example uses independently specified cooperative schemes with a schedule of assigned contributions. Select the assigned contributions legally required of $a$ in schemes whose benefits $a$ has voluntarily accepted and to which others have contributed. Record undertakings, withdrawals, receipt choices and contributions as events. Either special test can hold without the other.

**Exact ambiguity.** Given $M_a^0$, the possible $B_a$ are precisely

$$
M_a\setminus M_a^0\subseteq B_a\subseteq M_a\cap L_a
\quad\text{provided } M_a^0\subseteq M_a .
$$

This follows by solving the union equation. If $M_a^0$ is hidden and unrestricted, every subset of $M_a\cap L_a$ works by choosing $M_a^0=M_a$. Thus universal obligation projects to the [moral bound](law.md#law-and-morality-as-a-pair) on these directives, while rejection projects to no restriction. Even exact agreement of legal and moral duties cannot establish an obligation to obey *as such*.
