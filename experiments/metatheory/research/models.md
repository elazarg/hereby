# Guidance up to equality on menus

Fix one agent and one situation of the [four-map model](kinds.md#one-frame-four-observations). Write $X$ for this agent’s acts. Compare the **sets of possible maps** $C:2^X\to 2^X$ with $C(\mathcal X)\subseteq \mathcal X$. All menus are available for comparison, including singletons, pairs and infinite menus when $X$ is infinite. The same representation must work on all of them. A menu may have no permissible act. Throughout this classification we project onto $C$ alone. For a system with its value map retained, a statement such as $C=M_{\operatorname{strict}(R)}$ uses the *actual* $R$ and can distinguish systems with the same $C$.

## One relation on acts

Let $xEy$ mean that the presence of $y$ excludes $x$. The [relation calculation](constructions.md#4-selection-by-comparison) gives

$$
C_E(\mathcal X)=\lbrace x\in \mathcal X\mid E(x)\cap \mathcal X=\varnothing\rbrace.
$$

**Pair theorem.** A map $C(\mathcal X)\subseteq \mathcal X$ has this form iff it satisfies two conditions.

1. If an act is chosen, it remains chosen on every smaller menu containing it.
2. If an act is chosen on each menu of a nonempty family, it is chosen on their union.

Each condition follows by checking for a disqualifying rival. Conversely put $xE_Cy$ iff $x\notin C(\lbrace x,y\rbrace)$. By 1, choice on $\mathcal X$ requires survival on every such pair in $\mathcal X$. By 2, survival on those pairs suffices since their union is $\mathcal X$ for $x\in \mathcal X$. Include $y=x$. This is the [contraction and expansion characterization](https://pub.dss.in.tum.de/brandt-research/rationalchoice.pdf#page=4) with possibly empty choices and arbitrary unions.

**Uniqueness.** A loop at $x$ makes all remaining entries in its row invisible. Normalize a looped row to the whole set. Every other entry is forced by its pair. Thus $C\leftrightarrow E_C$ is a bijection with normalized relations. A single entry outside a looped row can be made decisive by a pair. No test on singletons alone works when two acts are available.

Both conditions matter. The [successive elimination example](models.md#priority-and-combination) fails contraction. Keeping every act on menus of size at most two and none on larger menus satisfies contraction but fails expansion on three acts. For infinite menus, choosing everything exactly on finite menus also passes every finite expansion test.

### How many rivals are really needed?

For finite $X$ assume just condition 1. For each $x$ let $\mathcal D_x$ be the inclusion-minimal sets $D\subseteq X\setminus\lbrace x\rbrace$ such that $x\notin C(D\cup\lbrace x\rbrace)$. Then

$$
x\in C(\mathcal X)\iff x\in \mathcal X\ \land\ \nexists D\in\mathcal D_x,\ D\subseteq \mathcal X .
$$

A rejection persists on larger menus by 1. Every rejection contains a minimal one by finiteness. Any representation by forbidden sets of rivals must include each minimal set, by testing its own menu. Thus these families are unique after redundant supersets are removed. The largest required set size is the least possible bound on the number of joint rivals. Take the bound to be zero if there are none.

A forbidden empty set gives a loop. Allowing at most one rival gives exactly the pair theorem. Permitting up to $k$ gives a strict hierarchy as long as there are $k+1$ potential rivals to exclude one act jointly. The infinite-menu example above has rejections but no minimal ones. If condition 1 itself fails, even sets of simultaneous rivals cannot explain the change. One must keep some further dependence on context, such as the stages of elimination.

## Five classes

Write $R$ for a reflexive transitive relation (a preorder), $r$ for a strict partial order, and $P\subseteq X$. A strict partial order is irreflexive and transitive. The strict part of a preorder is $xry$ iff $xRy$ and $\neg yRx$. Every strict partial order arises this way by adjoining equality. The [violation representation](violations.md) gives the same range of possibilities using freely chosen standards.

| Class | Members evaluated at $\mathcal X$ |
|---|---|
| $\mathcal K$ constraints | $K_P(\mathcal X)=\mathcal X\cap P$ |
| $\mathcal G$ greatest | $G_R(\mathcal X)=\lbrace x\in \mathcal X\mid \forall y\in \mathcal X,\ xRy\rbrace$ |
| $\mathcal M$ maximal | $M_r(\mathcal X)=\lbrace x\in \mathcal X\mid \nexists y\in \mathcal X,\ yrx\rbrace$ |
| $\mathcal H$ constraint then maximal | $H_{P,r}(\mathcal X)=M_r(\mathcal X\cap P)$, with $r$ on $P$ |
| $\mathcal W$ complete rankings | $G_R(\mathcal X)$ for complete preorders $R$ |

Completeness means $xRy$ or $yRx$ for all $x,y$. Put $\mathbf 1(\mathcal X)=\mathcal X$.

Their normalized relations have a short description.

| Rule | When $xE_Cy$ |
|---|---|
| Constraint | $x\notin P$ |
| Greatest | $\neg xRy$ |
| Maximal | $yrx$ |
| Constraint then maximal | $x\notin P$ or both are eligible and $yrx$ |
| Complete ranking | Either the greatest or maximal row for that ranking |

### Classification theorem

```math
\begin{gathered}
\mathcal W=\mathcal G\cap\mathcal M=\mathcal G\cap\mathcal H,\qquad
\mathcal K\cap\mathcal G=\mathcal K\cap\mathcal M=\lbrace\mathbf 1\rbrace,\\
\mathcal M\subseteq\mathcal H,\qquad \mathcal K\subseteq\mathcal H .
\end{gathered}
```

**Proof.** Every greatest or maximal map accepts every singleton. Thus a constraint in either class has $P=X$, and any member of $\mathcal H$ accepting all singletons is in $\mathcal M$. Maximal choice always returns at least one member of a pair. Greatest choice does this exactly when $R$ is complete. For a complete preorder, no strict superior is equivalent to being at least as good as every rival, even on an infinite menu. Finally take $P=X$ or $r=\varnothing$ in $\mathcal H$.

For $|X|\ge3$ the following witnesses settle every remaining inclusion. Unmentioned distinct acts are incomparable except in the complete ranking row.

| Witness | $\mathcal K$ | $\mathcal G$ | $\mathcal M$ | $\mathcal H$ | $\mathcal W$ |
|---|---|---|---|---|---|
| Identity | yes | yes | yes | yes | yes |
| Ban everything | yes | | | yes | |
| A nonconstant complete ranking | | yes | yes | yes | yes |
| Greatest under equality | | yes | | | |
| Maximal with only $xry$, third act $z$ | | | yes | yes | |
| Permit only $x,y$, then prefer $x$ | | | | yes | |

In row five a complete ranking would tie $z$ with both $x$ and $y$ while ranking $x$ strictly above $y$. For two acts $\mathcal M=\mathcal W$ and $\mathcal H=\mathcal K\cup\mathcal M$. For one act all rankings give the identity and $\mathcal H=\mathcal K$. For no acts all classes coincide.

## Canonical representatives

First apply the pair theorem. Let $P$ be the acts without loops. The table gives exact membership tests on $E_C$.

- Constraint requires no exclusions in the rows of $P$.
- Greatest requires the complement of $E_C$ to be a preorder.
- Filtered maximal requires that no act outside $P$ exclude one in $P$ and the reverse of $E_C$ restricted to $P$ be a strict partial order.
- Maximal adds $P=X$ to the preceding test.

Thus preorders correspond bijectively to $\mathcal G$, strict partial orders to $\mathcal M$, and pairs $(P,r\text{ on }P)$ to $\mathcal H$. For maximal choice two preorders have identical guidance iff their strict parts agree. Even observing every menu can leave ties indistinguishable from incomparability. See also [Dietrich and List on choice representation](https://personal.lse.ac.uk/list/PDF-files/WhatMatters.pdf).

## Priority and combination

**Lexicographic rankings.** For a finite list of preorders, pass to the next level only on a tie, meaning both $xRy$ and $yRx$ hold at this level. Incomparability stops the comparison. This gives a preorder. For two levels its relation is strict priority at the first level or first-level indifference followed by a weak second-level comparison. Transitivity follows since either strict first-level step makes the composite strict there, and two ties invoke transitivity at level two. Iterate. Single-level lists recover every preorder, so unrestricted lexical ranking adds no class. Complete inputs give precisely the complete preorders.

**Successive elimination.** Let $\mathcal E$ be finite nonempty compositions of maximal maps. Then

$$
\mathcal M\subseteq\mathcal E,\quad
\mathcal E\cap\mathcal H=\mathcal M,\quad
\mathcal E\cap\mathcal G=\mathcal W.
$$

Each stage preserves singletons and nonempty pairs, so the earlier proofs apply. The inclusion is strict for three or more acts. First eliminate by $x>y$ alone, then by $y>z>x$. Pair choices give the cycle $x>y>z>x$ while the triple leaves $z$. No strict partial order gives that cycle.

**Intersecting permissions.** Pointwise intersection of two greatest maps gives $G_{R\cap R'}$. For maximal maps it is maximal exactly when $r\cup r'$ is transitive. A rival defeats an act if either order defeats it, and pairs force this very union as the only possible strict relation. This operation makes a new code. Conjunction of theories instead requires one code satisfying both.

## Information restriction

Write $\mathcal M[v]$ for guidance of the form $C(s,\mathcal X)=M_{r(v(s))}(\mathcal X)$. This is exactly $\mathcal M$ at each situation together with constancy of the entire menu map on each view class. Recover $r$ by the pair test. The same argument works for all five projected classes. Consequently the classification theorem holds with a common view restriction.

For any class with two distinct maps, $\mathcal A[v]\subseteq\mathcal A[w]$ iff equal $w$ implies equal $v$. If this fails, assign distinct maps to the two separated $v$ values. The [general implication test](information.md) explains the reversal.

For the original proposal with observable value, require $R(s,a)=\bar R(v_a(s))$ and $C(s,a,\mathcal X)=M_{\operatorname{strict}(R(s,a))}(\mathcal X)$. This entails the projected test. The converse for a **given** $R$ fails. At two equally observed situations let the same pair of acts be tied in one and incomparable in the other. Maximal guidance agrees on every menu while the rankings fail to factor. Under greatest choice, by contrast, guidance on pairs recovers the actual preorder whenever that bridge holds.

The [finite counts](information.md#how-many-different-maps) are an application of the canonical representatives.

## One decision under several possible codes

A view $i$ leaves a nonempty set of situations $S_i$ possible. A person needing permission in all of them has safe guidance $C_i(\mathcal X)=\bigcap_{s\in S_i}C_s(\mathcal X)$. This also models simultaneous compliance with several systems.

**Intersection of choices takes the union of exclusions.** A single rival in a single situation suffices to defeat the act. Unions preserve the loop normalization. For greatest choice the result is greatest for $\bigcap_s R_s$. For maximal choice let $r=\bigcup_s \operatorname{strict}(R_s)$ in the better-to-worse direction.

1. Safe guidance is itself maximal for some preorder iff $r$ is transitive. It is irreflexive, and pairs force precisely $r$ as the strict part.
2. Safe guidance equals maximal choice for the **intersection of the given preorders** iff $y\succ_s x$ anywhere entails $yR_t x$ everywhere. Indeed a strict comparison of the intersection must be strict somewhere. Conversely a strict witness survives in the intersection exactly under that condition. Strict preference in one situation and incomparability in another can separate the tests even when $r$ is transitive.
3. There is a maximal rule contained in safe guidance on **every menu** iff $r$ has no finite directed cycle. When one exists, the greatest such rule by inclusion uses the positive transitive closure $r^+$. Any safe strict order must contain $r$ by pairs, hence $r^+$ by transitivity. Conversely $r^+$ is a strict partial order exactly in the acyclic case, and adding defeats only removes choices.

For example, let one code rank only $x$ over $y$, another only $y$ over $z$. Safe choice permits both $x,z$ on their pair. Every safe maximal rule must exclude $z$ there. A third code ranking $z$ over $x$ makes any such rule impossible. On finite nonempty menus an acyclic relation always leaves a survivor. With infinitely many acts, an endless improving chain can still leave a menu empty.
