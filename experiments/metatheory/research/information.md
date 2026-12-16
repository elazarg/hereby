# Order theory for a restricted fragment

This appendix uses the [Birkhoff–Alexandrov correspondence](https://dpt-info.di.unistra.fr/~cronse/abb.html) between preorders and families of sets closed under arbitrary unions and intersections. We allow required and forbidden points. After removing them, the usual empty union and intersection are available on the remaining domain.

Encode selected observations by a subset $F$ of a typed domain $D$. For force alone use $(s,n)\in F$ iff $n\in V(s)$. For guidance use $(s,a,\mathcal X,x)$ with $x\in \mathcal X$, and for recognition use $(s,e,t)$ with $t\in U(s,e)$. Combine domains by tagging them. The results apply only when the proposed restrictions have the following form. Full systems need not do so.

## Bounds and implications

Given $L,H\subseteq D$ and a relation $R\subseteq D^2$, define a class of systems

$$
\mathcal B(L,H,R)=\lbrace F\mid L\subseteq F\subseteq H,\quad R[F]\subseteq F\rbrace.
$$

Here $R[F]$ is the forward image. A member contains every required point, avoids forbidden points, and is closed under the specified implications. Neither transitivity nor acyclicity of $R$ is assumed.

**Conjunction.** Take the union of lower bounds, intersection of upper bounds and union of relations. The identity follows by distributing the three conditions. Thus the following tests apply to any number of combined theories.

Write $p\leadsto q$ for reachability in zero or more steps. Define

```math
L_*=\lbrace q\mid \exists p\in L,\ p\leadsto q\rbrace,\qquad
H_*=\lbrace p\mid \forall q,\ p\leadsto q\Rightarrow q\in H\rbrace.
```

**Compatibility.** A model exists iff $`L_*\subseteq H`$. Every step out of a required point forces its endpoint. For sufficiency $`L_*`$ itself works. When consistent, $`L_*`$ and $`H_*`$ are respectively the least and greatest models. Both are closed under one more step, and any model lies between them.

**Specialization.** For a consistent first theory, $\mathcal B_1\subseteq\mathcal B_2$ iff

1. $L_2\subseteq L_{1*}$ and $H_{1*}\subseteq H_2$.
2. For each $(p,q)\in R_2$, either $p\notin H_{1*}$, or $q\in L_{1*}$, or $p\leadsto_1 q$.

The extreme models test the bounds. Each alternative ensures the implication. If all three fail, add $p$ and every point it reaches to $L_{1*}$. This is a model of the first theory containing $p$ but omitting $q$. An inconsistent first theory implies everything.

## Removing duplicate descriptions

For a consistent theory, delete the forced points $`L_*`$ and the impossible points outside $`H_*`$. On the remaining points, identify $p,q$ when each reaches the other. Reachability orders the resulting classes. Models correspond bijectively, preserving inclusion both ways, to upward closed subsets of this partial order. Project a model to its free classes. Inversely take all their members and restore $`L_*`$. An edge out of a selected class either stays in the selection or leads to a forced point.

This order is intrinsic. On free points the specialization test says $p\leadsto q$ exactly when every model containing $p$ contains $q$. Renaming, redundant edges and different presentations of equality contribute no new theory.

**Hiding observations.** Retain only $D_0\subseteq D$. The projected models form exactly

```math
\mathcal B(L_*\cap D_0,\ H_*\cap D_0,\ \lbrace(p,q)\in D_0^2\mid p\leadsto q\rbrace).
```

Here the ambient domain is $D_0$. Necessity follows by restriction. Extend any projected model by adding $`L_*`$ and every point reachable from its members. The upper bound holds and no extra visible point appears. Taking reachability before restriction matters since a hidden point can transmit an implication between visible ones.

**Exact scope.** A nonempty family of subsets of $D$ has such a presentation iff it is closed under arbitrary **nonempty** unions and intersections. Necessity follows directly. Conversely take its intersection as $L$, its union as $H$, and all implications true throughout as $R$. For $p\in H$ the intersection of all members containing $p$ is exactly the set of its consequences. Any proposed model is the union of $L$ and these intersections for its points, hence belongs to the family.

Fixed constraint guidance is in this fragment. Equate the membership of each available act with its membership on its singleton menu. By contrast, on three acts the weak comparisons recovered from a union of greatest maps can fail transitivity. Take preorders consisting of equality plus $xRy$ in one and equality plus $yRz$ in another. The pointwise union of their greatest maps forces $xRy$ and $yRz$ on pairs but omits $xRz$. The [pair test](models.md#canonical-representatives) rules it out. Hence for three or more acts there is no such presentation of the whole greatest class, even allowing extra hidden points.

**Inertia illustrates the boundary.** For fixed $T$, require both implications between $(s,n)$ and $(t,n)$ for every unrecognized edge and token. With variable $T$, even inertia alone can fail closure under intersection. Take a single edge $s\to t$ and one token. One model makes it live only at $s$ and recognizes the edge. Another makes it live at both points and ignores the edge. Their intersection changes force on an unrecognized edge. A preorder requirement on observed value likewise need not survive unions.

## Changing what can be observed

Let $E_v$ denote equality of observations under $v:S\to I$. For a set-valued response, [dependence on a view](kinds.md#what-can-determine-force) is the previous calculus with edges $(s,n)\to(t,n)$ whenever $sE_vt$.

Consequently a response $D(v(s))$ with $L(s)\subseteq D(v(s))\subseteq H(s)$ exists iff $sE_vt$ implies $L(s)\subseteq H(t)$. In fact its complete range at a realized $i$ is

$$
\bigcup_{s:v(s)=i}L(s)\ \subseteq\ D(i)\ \subseteq
\bigcap_{s:v(s)=i}H(s).
$$

If the response must be nonempty the upper intersection must also be nonempty. Taking it works. For a panel confined to a record, disjoint defensible answers in situations with that record preclude guaranteed correctness. For validity by sources, a mandatory inclusion anywhere must pass a moral upper bound everywhere with the same sources.

**Combining uncertainty with ranking.** Fix a nonempty information class and intersect its preorders, $R_\cap=\bigcap_s R(s)$. On a common menu,

$$
\bigcap_s G_{R(s)}(\mathcal X)=G_{R_\cap}(\mathcal X),\qquad
\bigcap_s M_{r(s)}(\mathcal X)\subseteq M_{\operatorname{strict}(R_\cap)}(\mathcal X),
$$

where $r(s)$ is the strict part of $R(s)$. Exchange the two universal quantifiers for the equality. Strict defeat in the intersection entails strict defeat somewhere, proving the inclusion. Two opposite rankings of two acts give an empty left side and both acts on the right. The [combined choice theorem](models.md#one-decision-under-several-possible-codes) gives the exact equality test and the greatest safe maximal rule when one exists.

## Can these standards generate the observed guidance?

Fix the [individual constraint bridge](../theory/systems.md#from-force-to-guidance) and a force theory $\mathcal B(L,H,R)$, for example one combining mandatory sources, a moral limit and authorizations. Use the force theory after including inertial equalities if recognition is fixed. This test prescribes full compliance and leaves value free. Given $C$, first check the [constraint test](models.md#canonical-representatives) at every $(s,a)$. Write $Q(s,a)=C(s,a,X_a)$ for the recovered sets.

Tighten the upper bound to

$$
H'=H\cap\lbrace(s,n)\mid \forall a,\ Q(s,a)\subseteq P_n(s,a)\rbrace.
$$

**Exact test.** A generating $V$ exists iff the tightened theory is consistent and its greatest model $H'_*$ generates exactly $Q$ on full menus.

This is the [joint force theorem](force.md#the-joint-test) with one type of fact, failure of a mandatory standard. All standards are mandatory here.

For instance, two standards can separately ban $x$ and $y$. If authorizing the first forces the second, guidance permitting $y$ while barring $x$ cannot be obtained from those two alone. The tightened bound excludes the second directly and the first by reachability.

## How many different maps?

Let $p_j$ count partial orders on $j$ labeled elements, $p_0=1$, and let $S(n,j)$ count partitions of $n$ labeled acts into $j$ nonempty blocks. On a finite act set the [canonical representatives of guidance](models.md#canonical-representatives) give

```math
\begin{aligned}
|\mathcal K|&=2^n,&|\mathcal M|&=p_n,&|\mathcal H|&=\sum_{j=0}^n\binom nj p_j,\\
|\mathcal G|&=\sum_{j=0}^n S(n,j)p_j,&|\mathcal W|&=\sum_{j=0}^n S(n,j)j!.
\end{aligned}
```

For $\mathcal H$ select the permitted subset and order it. For $\mathcal G$, mutual weak preference partitions the acts into indifference blocks. The quotient is a partial order, and lifting that order recovers the preorder. For $\mathcal W$ the quotient order is linear.

| Acts | $\mathcal K$ | $\mathcal G$ | $\mathcal M$ | $\mathcal H$ | $\mathcal W$ |
|---|---|---|---|---|---|
| 0 | 1 | 1 | 1 | 1 | 1 |
| 1 | 2 | 1 | 1 | 2 | 1 |
| 2 | 4 | 4 | 3 | 6 | 3 |
| 3 | 8 | 29 | 19 | 32 | 13 |
| 4 | 16 | 355 | 219 | 318 | 75 |

**How much of the observable class is covered?** For $n\ge 1$ each row of a normalized [exclusion relation](models.md#one-relation-on-acts) is either entirely filled or loopless with the other $n-1$ entries free. Thus $(1+2^{n-1})^n$ maps are pairwise. On three acts this is 125 out of $2^{12}=4096$ unrestricted maps, since there are twelve available act–menu pairs.

The [classification theorem](models.md#classification-theorem) gives the other two counts on three acts.

- The union of all five classes is $\mathcal H\cup\mathcal G$, of size $32+29-13=48$.
- The guidance formulas in the [three examples](kinds.md#three-kinds-on-the-same-frame) use $\mathcal K\cup\mathcal M$, of size $8+19-1=26$. With free standards every constraint is obtained by requiring one standard and every maximal map by the [violation representation](violations.md#free-choice-of-standards).

These are ranges of **local guidance formulas** as inputs vary. A particular frame with fixed standards, grants or sources can realize fewer. No count bounds all possible generative rules $\gamma$.
