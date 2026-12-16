# Joint guidance

Fix a finite nonempty group $G$ on the [frame](kinds.md#normative-systems-generated-from-force) and nonempty finite act sets $X_a$. Regard a nonempty set $P=C(s,G,X_G)$ as the full-menu guidance for the group. Each hypothesis below constrains this same projection of a system. We quantify over individual instructions and incentives as representation witnesses.

1. **Independent permissions $\mathcal I$.** $P=\prod_a B_a$ for sets $B_a\subseteq X_a$. Equivalently $P=\prod_a\pi_a(P)$ since every covering product contains all the projections in its respective factors.
2. **Public instructions $\mathcal I_m$.** For at most $m$ common messages, $P=\bigcup_{i=1}^m\prod_a B_a(i)$. Each message allows independent choices from its sets. Thus the fewest messages equals the minimum cover of $P$ by products contained in it.
3. **Strict incentives $\mathcal Z$.** Give each person a preference represented by a real function $u_a$ on profiles. Require $P$ to consist of exactly the strict equilibria, the profiles $z$ satisfying $u_a(z)>u_a(z[a\leftarrow y])$ for every $a$ and every $y\ne z_a$ in $X_a$. The changed profile replaces just that person’s act.

The first two give $\mathcal I=\mathcal I_1\subseteq\mathcal I_2\subseteq\cdots$. Every nonempty finite $P$ is covered by $|P|$ singletons.

## The strict equilibrium test

**A set of profiles can be exactly the strict equilibria if and only if no two of them differ in just one person’s act.**

*Necessity.* If two such profiles were strict equilibria, the person who can switch between them would have to strictly prefer each to the other.

*Sufficiency.* Give everyone the same preference for fewer mismatches with the nearest conforming profile. Equivalently, maximize

$$
u(z)=-\min_{y\in P}\big|\lbrace a\in G\mid z_a\ne y_a\rbrace\big|.
$$

At a conforming profile every unilateral change increases the distance from zero. Outside $P$, choose a nearest conforming profile and correct any one mismatch. That person strictly improves. Thus precisely $P$ consists of strict equilibria.

**Consequence.** Under the same condition every nonempty product contained in $P$ is a singleton. Otherwise we could vary one coordinate alone. So independent permissions suffice only for a single profile, and exact public instructions require $|P|$ different messages. Incentives can support several meeting places while leaving the selection of one unresolved.

Consequently

$$
\mathcal Z\cap\mathcal I_m=\lbrace P\in\mathcal Z\mid |P|\le m\rbrace.
$$

For two people with $m+1$ possible meeting places each, the diagonal witnesses $\mathcal I_m\subsetneq\mathcal I_{m+1}$. In particular the overlap of $\mathcal Z$ and $\mathcal I$ consists exactly of singletons.

## All four possibilities with two couriers

Write $01$ for the first courier using gate 0 and the second gate 1. All four combinations of gates are physically available.

| Conforming profiles | Independent permissions suffice | Can be exactly the strict equilibria | Fewest public messages |
|---|---|---|---|
| $\lbrace00\rbrace$ | Yes | Yes | 1 |
| $\lbrace00,01\rbrace$ | Yes | No | 1 |
| $\lbrace00,11\rbrace$ | No | Yes | 2 |
| $\lbrace00,01,10\rbrace$ | No | No | 2 |

For the last row use “first courier at 0” and “second courier at 0” as the two instructions, leaving the other courier free.

Strictness matters. If we require only that nobody can strictly improve alone, the same distance construction makes **every** nonempty $P$ realizable. Conforming profiles can tie with neighbors and every outsider still has an improving move. The construction establishes possibility under unrestricted preferences. It leaves actual motives, shared expectations and authority open.

## Combining the accounts

Suppose a club designates gate 0, the couriers promise to meet at either gate, and each values meeting above all else. The club permits $\lbrace00\rbrace$, the promise allows $\lbrace00,11\rbrace$, and the strict equilibria are $\lbrace00,11\rbrace$. They agree that $00$ works. Replace the club designation by gate 1. Now $11$ satisfies all three. The promise and incentives need no revision.

If the promise instead specifies gate 0, changing the designation creates a conflict between two standards even though the couriers can still coordinate. A [power to release the promise](institutions.md#exact-updates) can resolve it. More accurate beliefs about where the other courier is going cannot.
