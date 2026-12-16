# One person, several roles

In one incident the referee can both observe and decide. An assistant can observe another incident and report it to the same referee. The office is stable while the relationship between observer and decision maker changes. There are three questions here. Who took part? Which combinations of roles were allowed? [Which information could the decision use?](adjudication.md#when-the-judge-saw-the-event)

## Participation in a matter

A **role** describes a function such as observing, reporting, deciding or reviewing. An [office](roles.md#who-acts-for-whom) can carry several functions. A **slot** $j$ is one occurrence of a role, indexed by matter, stage and, if needed, seat. Give two observers two slots. A person who merely observes needs no office. For a finite set $J$ of slots write

$$
f:J\to H,\qquad
F_r(m)=\lbrace f(j)\mid j\text{ has role }r\text{ in matter }m\rbrace.
$$

Here $H$ is the set of people. An absent role contributes no slots. Holding a seat fixed across hearings uses equality of the two seat assignments. Keeping only the same set of panelists allows them to swap seats. A known past participant can be fixed by a singleton candidate set. For prospective assignments impose $f(j)\in H_j$ using the eligible pool for that slot. For an official slot this can require occupancy $f(j)\in h_{s_j}(o_j)$ at the situation $s_j$ of its performance. An actual history may violate eligibility. Holding two offices, exercising both in a matter and combining both functions in one act are distinct. To test the last, record the event $e_j$ as well and compare both performer and event.

Write $W,T,D,R$ for the sets of eyewitnesses, testifiers, decision makers and reviewers **in one matter**, suppressing $m$. These are local names for sets of people.

| Condition | Restriction |
|---|---|
| Some judge saw the event | $D\cap W\ne\varnothing$ |
| Every judge must have seen it | $D\subseteq W$ |
| Judges may also testify | No separation condition on $D,T$ |
| No judge may testify here | $D\cap T=\varnothing$ |
| No self-review | $D\cap R=\varnothing$ |
| The same panel must return, up to seat changes | $D_{\rm later}=D_{\rm earlier}$ |
| At least one returning member | $D_{\rm later}\cap D_{\rm earlier}\ne\varnothing$ |

To require a decision, add $D\ne\varnothing$. With one judge the first two tests coincide. On a panel they differ. Separation from testifiers allows an eyewitness judge who never testifies. Separation from **all** observers rules out that assignment, but allows a judge who testifies only as an expert. If $T\subseteq W$ is separately required, separation from observers implies separation from testifiers.

A continuing ban on holding two offices requires $h_s(o)\cap h_s(o')=\varnothing$ at every $s$. With simultaneous authorized participation it implies separate performers. Separation in each matter still permits a dual officeholder to perform different roles in different matters. Across dates, disjoint offices at each instant still allow one person to move from deciding to reviewing the same matter.

## Which identities have to differ?

A slot can carry several maps. Compare the person $f(j)$, office $o_j$, [represented party](roles.md#who-acts-for-whom) $b_{s_j}(o_j)$, or [source instrument](documents.md) $\delta(\lambda(c_j))$ when a copy $c_j$ is used. For any common map $p$ on slots, equality of $p(j),p(k)$ is an equivalence relation. Requiring different persons, different principals and different sources imposes three separate tests.

**When does one separation imply another?** Across all pairs, $p(j)\ne p(k)$ implies $q(j)\ne q(k)$ iff $p=g\circ q$ for some $g$ on the image of $q$. Take the contrapositive and define $g$ by representatives. For example, if each person acts for a single principal throughout, different principals imply different people. The reverse fails for two employees of the same principal. If one person represents two parties, even the first implication can fail. Different copies of one instrument likewise fail to establish different sources.

**Relations between participants.** For a relation $B\subseteq H^2$, the pairs to examine in roles $r,t$ are

$$
(F_r(m)\times F_t(m))\cap B .
$$

Requiring emptiness recovers separation for $B$ the diagonal. To compare people with parties use $B\subseteq H\times A$ and a set of parties in the second coordinate. For example, form $B$ from all pairs $(f(j),b_{s_j}(o_j))$ for earlier advocacy slots in which the office represented its client. Requiring $(D\times P_m)\cap B=\varnothing$ for the present parties $P_m\subseteq A$ excludes a judge who previously represented one of them. Pairing each advocate with the actual client matters. Taking all advocate–client combinations from a past proceeding would include opposing clients too.

Let $\eta:H\to A$ give personal party identities and let $L\subseteq H^2$ be the direct reporting relation from subordinate to supervisor. Two possible disqualifications are

$$
\eta[D]\cap P_m\ne\varnothing,\qquad
\exists r\in R,\ d\in D,\quad (r,d)\in L^+ ,
$$

where $L^+$ is reachability by one or more reporting links. These test judging one's own case and reviewing a superior, respectively. One can also require that neither participant supervise the other. With two distinct people and one reporting edge, all personal equalities stay fixed when the edge is reversed, while the directional test changes.

## Exact reduction for restrictions on who is the same person

Ignore names and relationships for a moment. Keep eligibility separate. Each $f$ partitions $J$ into blocks of slots performed by the same person. A restriction invariant under every renaming of people is exactly a set of allowed partitions realizable in $H$. Indeed two assignments with the same partition induce a bijection of their used names. Since $J$ is finite this extends to a permutation of $H$. Conversely permutations preserve the partition. This is the idea behind [user-independent assignment constraints](https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.IPEC.2015.66).

For a proposed partition $\pi$ put $H_B=\bigcap_{j\in B}H_j$ for each block $B\in\pi$. **An eligible assignment exists iff some allowed partition satisfies**

$$
\forall \mathcal B\subseteq\pi,\qquad
\left|\bigcup_{B\in\mathcal B}H_B\right|\ge |\mathcal B| .
$$

A block needs one common performer, and different blocks need distinct performers. Apply [Hall’s theorem](organizations.md#filling-the-offices) to the blocks. For two slots, requiring one performer intersects their pools. Allowing the same performer retains both partitions. Forbidding overlap retains only the separated one. This comparison is about staffing. Whether merging or splitting performers preserves the decisions requires a further [information test](adjudication.md#when-the-judge-saw-the-event).
