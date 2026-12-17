# 1. Systems and their origins

## A frame and four observations

Fix situations $s,t\in S$, actors $a$, acts $X_a$ for each actor, and possible occurrences $s\xrightarrow e t$, written $t\in U(s,e)$. A situation can be a whole history. A label can specify who did what, in which office and to whom. Let $N$ consist of identified standards. Two standards can have the same content.

A system $k$ on this frame gives four observations. Suppress $k$ when it is fixed.

| Observation | Type | Meaning |
|---|---|---|
| Force | $V(s)\subseteq N$ | Live standards, including any grants of power |
| Value | $R(s,a)$ a preorder on $X_a$ | $xRy$ means $x$ is at least as good as $y$ |
| Guidance | $C(s,a,\mathcal X)\subseteq\mathcal X\subseteq X_a$ | Permissible choices from the menu $\mathcal X$ |
| Recognition | $T(s,e)\subseteq U(s,e)$ | Successors at which this occurrence counts |

Assume **inertia** on the specified frame. For $t\in U(s,e)$,

$$
t\notin T(s,e)\quad\Longrightarrow\quad V(t)=V(s).
$$

Recognition is a bit on each triple of source, label and successor. Two occurrences with that same triple must agree on recognition. If an accepted and a rejected filing leave identical balances, the [representation test](realization.md#acts-that-count) may require a finer successor or label. A recognized act may preserve force. The effect on a particular edge is the pair of additions and removals. If time alone changes force, include passage of time among the occurrences.

This is a common description for comparisons. A theory stated only in terms of conduct restricts $C$ and can leave many extensions to the other observations. A theory can also distinguish reasons that even the four observations forget.

## Theories and kinds

A **theory** specifies a class of models. On fixed data, specialization is inclusion, combination is intersection, compatibility is nonempty intersection. When models differ, state what is shared. For example, a moral limit on law is a class of pairs $(\ell,m)$ with $V_\ell(s)\subseteq V_m(s)$ on common standards. Hiding $m$ means retaining every $\ell$ with at least one admissible witness. Unrestricted moral force makes this particular bound vacuous by taking $V_m(s)=N$.

In general, if $p$ retains the observations of interest, the models in a class $H$ permit exactly the observations $p(H)$. Theories with equal images have the same implications for these observations. To decide membership in $H$ from an observed case requires more. All models giving that observation must agree on membership. If two theories share a hidden witness, combine them before hiding it. Two separate witnesses need not be the same one.

A **kind generated from standards** fixes three things.

1. A class $\mathcal F$ of candidate force maps, possibly specified by a basis and update equations.
2. A rule $\gamma(d(s),V(s))$ giving value and guidance for every actor from the allowed situation data $d$ and live force.
3. A rule $\rho(b(s,e,t),V(s))$ giving the recognition bit of each possible occurrence from its stated input $b$ and the incoming force.

An instance chooses $V\in\mathcal F$ satisfying inertia with this gate. Hence at fixed inputs and rules $V$ determines the whole system. Across a proposed family this reduction works exactly when equal inputs to each rule require equal outputs. Necessity is substitution. For sufficiency define the rule by the common output at each realized input, and take the family's observed force maps for $\mathcal F$. Choosing the inputs independently of the answers gives the test its content.

## Conduct now

A code may itself be a preorder depending on an actor's information $v_a(s)$. In that case one rule permits the maximal options, those with no strictly better rival on the menu. Another requires an option at least as good as every rival. For two incomparable candidates the former admits both and the latter admits neither. Even the first rule on all menus cannot distinguish a tie from incomparability on a universe of just those two acts.

## From force to guidance

Give each $n$ a set of satisfying acts $P_n(s,a)$, taking all acts when the standard is silent. At fixed $s,a$ put

$$
W(x)=\lbrace n\in V(s)\mid x\notin P_n(s,a)\rbrace,\qquad
xRy\iff W(x)\subseteq W(y).
$$

Full compliance requires $W(x)=\varnothing$. Maximal choice requires no strictly smaller violation set on the menu. **They agree whenever compliance is possible.** An empty set strictly improves on every nonempty one. If only a designated subset of standards is mandatory, reducing violations of the others can make an option better while both remain permissible.

Conversely any preorder is represented this way if standards can be chosen freely. Introduce a live standard for each $z$ satisfied by precisely the $x$ with $xRz$. Transitivity gives the required inclusion. If $x$ fails to be at least as good as $y$, the standard indexed by $y$ witnesses failure of inclusion by reflexivity. The [fixed-stock question](../research/violations.md#a-fixed-stock-of-standards) is more restrictive.

## Sources and memory

**Which inputs suffice?** Given a view $u:S\to I$, write $\mathrm{Dep}(u)$ for force maps of the form $f\circ u$. This is constancy on each class of equal inputs. If social facts $u$ suffice for legal force and moral force $V_m$ is a fixed upper bound, the greatest possible force under just these two requirements is

$$
V_{\max}(s)=\bigcap_{t:\ u(t)=u(s)}V_m(t).
$$

Every candidate lies below the intersection since it has one value across the class. The intersection itself is constant there and respects the bound. For example, if two situations agree socially but only one admits a duty morally, the legal system cannot impose it even there.

**What must persist?** On a forest of finite histories, fix root inputs $u(s_0)$ and event inputs $b=(u(t),\text{event facts})$. Consider three increasingly permissive restrictions.

| Restriction | Form of force |
|---|---|
| Present facts suffice | $V(s)=f(u(s))$ |
| Force suffices as memory | $V(s_0)=\iota(u(s_0))$, then $V(t)=\Phi(b,V(s))$ |
| The input history suffices | A function of the root input and successive event inputs |

The middle condition asks for a common update. It holds iff equal root inputs give equal initial force and equal pairs of event input and incoming force always give equal successor force. Define the maps on realized inputs to prove sufficiency. The first condition implies the second by reading only target facts. The second implies the third by induction. With constant facts, one repeated event and one standard, the successive bits $010$ require memory. The bits $001$ require more memory than the current bit supplies.

## What could make a system law?

The frame matters. If an office and a club have identical structure up to renaming, no invariant definition separates them. Here are three specifications. They can be compared without assuming that every moral code, convention or legal system has the indicated form.

| Account | Source of force | Change |
|---|---|---|
| Equal concern | Among a fixed finite nonempty family of codes, minimize total loss over a finite population, resolving ties consistently | Recompute on a new loss table |
| Convention | A specified group practices a profile, and it is common knowledge that the profile is practiced and that it and some alternative are strict equilibria | Recompute from practice, information and payoffs |
| Public institution with delegated powers | A founding stock includes grants to offices whose combined jurisdiction covers the population even if voluntary memberships change | An in-jurisdiction act by an occupant with a live grant transmits standards through a specified relation $H_e$. Otherwise force stays fixed |

For the first two take one standard per proposed requirement, recognize changes to the indicated inputs and require compliance. For a convention the required act is a joint profile. A strict equilibrium makes each unilateral deviation worse for its actor. Common knowledge here means truth at every situation reachable by successive steps between situations some group member cannot distinguish.

Use the violation preorder throughout. For the third account permit the maximal options and use $V(t)=H_e[V(s)]$ on recognized acts. Here the brackets denote direct image. Include identity pairs for standards to be retained. On a tree with fixed transmission relations the basis and the gate determine force uniquely by induction, since the test of a grant uses only the parent's force. This is the generation part of a [stronger institutional account](../research/law.md#a-public-institution) that additionally demands effective enactment and settlement.

A change in the loss minimizer at fixed practice, information and payoffs can change moral force alone. A public switch between equilibria at fixed losses can change conventional force alone. But these distinctions can cut across the labels. A promise can create a moral obligation lasting until release. Customary law can depend on current practice and public application. Acceptance as law within a stipulated community offers another test, leaving the community's legal status as an input.

### Which legal origins survive when morality is hidden?

Consider a [moral impact account](../research/law.md#law-and-morality-as-a-pair) on a tree of finite histories. Fix a set $D$ of duties. A duty in $D$ enters legal force when a designated, legally recognized institutional event newly brings it into moral force. Carry it forward exactly while it remains morally live. There are no other origins for these legal duties. The account implies the moral bound on $D$.

Hiding unrestricted morality leaves **exactly two conditions** on otherwise admissible legal systems. No duty in $D$ is initially live, and additions occur only at designated events. Necessity follows by tracing each duty to its origin. Conversely take moral force to be the legally live duties in $D$ and recognize every occurrence morally. Legal inertia already guarantees recognition of every addition. Induction gives precisely the proposed legal duties.

If the impact requirement covers every standard including grants, it conflicts with an institution that needs a live grant for any change and must have an effective enactment. No first grant could arise. Restricting it to duties leaves room for founding powers.

### When can grants act jointly?

Fix the same transmission relations and recognition outcomes across changes of founding basis. Let $A_L(w)$ be the duties in force after the same sequence $w$ from basis $L$. Then

$$
A_{L\cup L'}(w)=A_L(w)\cup A_{L'}(w).
$$

Every step is a direct image or the identity, and intersection with the duty stock also distributes over unions. A duty needing two founding grants together refutes this model even with arbitrarily many silent standards. It can arise immediately if one grant enables recognition while the other transmits the duty. One fixed gate can give different recognition outcomes on different incoming stocks.

**What survives when recognition varies?** Suppose an act in jurisdiction counts exactly when some live grant authorizes it. Keep jurisdiction facts and transmission relations fixed. If every act of $w$ counts from each of $L,L'$, then each also counts from their union and the equality still holds. At every step the combined stock is the union of the two stocks, so it contains an authorizing grant and the next direct image again preserves that union. Thus a duty unique to the combined basis can refute independent transmission even when grants can lapse. The [full test](../research/force.md#when-authorized-histories-differ) also uses which acts would count next.

## Power and outcome

Suppose event $e$ represents an attempt at act $x$ intended to put the successor in $Y$. Three tests are distinct.

- Permission asks whether the act belongs to $C(s,a,\mathcal X)$.
- Success conditional on recognition, with some recognized result, requires $\varnothing\ne T(s,e)\subseteq Y$.
- An attempt guaranteed to be recognized and to succeed requires $\varnothing\ne U(s,e)=T(s,e)\subseteq Y$.

For example, a timely filing can register a claim whenever the office receives it, yet delivery may fail. With $U=\lbrace t,t'\rbrace$ and $T=Y=\lbrace t\rbrace$, the second condition holds and the third fails. The rule can prohibit the filing in either case. For a target concerning only the resulting state, drop the demand for recognition and test $\varnothing\ne U(s,e)\subseteq Y$.

The [next chapter](cases.md) uses the second test for the effect of a ruling and asks separately whether the judge ought to issue it.
