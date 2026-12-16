# Plans, policies and the possibility of guidance

A plan can settle some questions while leaving others open. Suppose there are finitely many agents and decision points. For each $a$, let $I_a$ be the information states at which $a$ acts. Include the menu in the view when it is observed. A **policy** chooses one act at each such point. A **plan** is a set of admissible joint policies

$$
P\subseteq\Sigma=\prod_{(a,i):\ i\in I_a}X_a .
$$

We assume at least one coordinate. The full product leaves everything open. The empty set is infeasible. Refinement is inclusion, joint compliance is intersection, and a plan contingently linking one office’s choice to another’s need not reduce to individual instructions. Histories, including past actions when observed, can supply the information states.

## Adoption and revision

Give each instrument $d$ a plan $P_d$, and let $D_s$ list the instruments adopted so far and still active. The current plan is $P(s)=\bigcap_{d\in D_s}P_d$. For a designated founding plan reserve an instrument that ordinary revisions cannot remove. One model inspired by [Shapiro’s account of legal planning](https://plato.stanford.edu/entries/legal-positivism/) uses the following transitions.

An office may replace $D_s$ by $(D_s\setminus L)\cup M$ when its [delegated scope](roles.md#who-acts-for-whom) contains the withdrawals in $L$ and adoptions in $M$. Otherwise keep $D_s$. A scope restricted to a set of coordinates can require each new $P_d$ to be a cylinder there, meaning membership depends only on those coordinates. A consistency condition, if imposed, rejects replacements with empty intersection. For a legal version take $N=D$, $V_\ell(s)=D_s$, and recognize exactly the accepted revisions by authorized public offices. Rejected events preserve force. Read each instrument here as having a fixed version or give each revision a fresh token. Personal and cooperative planning need no such offices.

**Hiding instruments loses revision behavior.** Adopting two distinct instruments with the same restrictive plan gives the same current plan as adopting just the first. Withdrawing the first restores full discretion only in the latter case. To express the whole dynamics on $P(s)$ alone, all realizations of each $P$ must offer the same successor plans for each revision, by the [organization theorem](organizations.md#when-is-the-organization-one-actor).

## Exact reduction to local guidance

Write $\pi_j$ for projection to coordinate $j=(a,i)$. Local guidance leaves $\pi_jP$ open. Reassembling independent instructions produces

$$
H(P)=\prod_j\pi_jP .
$$

**A plan admits exactly this local description iff it is closed under replacing any one coordinate of any member by that of another member.** Apply the [product criterion](constructions.md#2-joint-choice-and-independent-parts). Finiteness matters. Binary sequences with only finitely many ones pass every single replacement test but have the whole infinite product as their hull.

This is the [independent permissions theorem](comparison.md) with different coordinates. The same proof works for agents, dates, and hypothetical cases. For example

$$
P=\lbrace00,11\rbrace,\qquad Q=\lbrace01,10\rbrace
$$

have identical local guidance yet no common policy. Requiring one witness across cases can therefore make two locally identical theories incompatible. If both plans equal their hulls, joint feasibility reduces exactly to nonempty local intersections.

## Can a subject follow the rules?

Take a single act set $X$, finitely many situations $s$, a view $v$, and correct actions $L(s)\subseteq X$ determined, for example, by the rules applied on review. A policy obeying in every situation exists iff

$$
\forall i\in v[S],\qquad \bigcap_{s:\ v(s)=i} L(s)\ne\varnothing .
$$

Apply the [dependence test](constructions.md#1-dependence-on-a-view) with a deterministic record. It differs from [factoring guidance through the view](models.md#information-restriction). The sets $\lbrace x\rbrace$ and $\lbrace x,y\rbrace$ admit uniform obedience with no distinguishing signal. The sets $\lbrace x\rbrace$ and $\lbrace y\rbrace$ require information even though obedience is separately possible in each case.

**How much publicity is enough?** At one old view, allow a public message depending on the true situation. The fewest possible messages permitting obedience is the size of a smallest $B\subseteq X$ meeting every $L(s)$ there. The policy’s responses form such a set. Conversely send the index of an available member of $B$. Exact disclosure of the guidance would instead require one message per distinct $L(s)$. The gap can be arbitrarily large when all the sets share one act.

## Legality as conditions on rule governance

Here is a way to compare some [rule-of-law ideals associated with Fuller](https://plato.stanford.edu/entries/rule-of-law/). On a history let $j$ index a decision, $t_j$ its date, $g_j$ its public case features, $r_t$ the text available at date $t$, and $L_u(j)$ the set deemed compliant by the rule as of date $u\ge t_j$. Write $L(j)=L_{t_j}(j)$.

- Generality relative to chosen features requires equal $g_j$ at a date to yield equal $L(j)$. Public intelligibility in one model requires $L(j)=f(r_{t_j},g_j)$ for a single function $f$.
- Prospectivity in a strict version requires $L_u(j)=L(j)$ throughout. Stability over an interval requires a common rule for new decisions with the same features across dates there. Announced changes affecting only future decisions can preserve the former and break the latter.
- Consistency requires nonempty $L(j)$, practical followability the intersection test above. Congruence of administration requires actual official classification of each observed act $x$ to equal $[x\in L(j)]$.

These conditions can qualify a theory of validity by intersection or evaluate already valid systems. Those uses differ whenever a valid system fails one test.
