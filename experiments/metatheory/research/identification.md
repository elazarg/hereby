# Identifying claims from performance

The [current account](../theory/recovery.md) fixes the hearing and release rules before trying to recover hidden claims. Which evidence rules may create a claim? Which combinations of records and releases can be inspected? Can several pairwise comparisons hold in a single explanation?

## How much work does the evidence rule do?

Fix a finite set of items $I$ and a finite set of potential claims $D$. Allow every admitted record $B\subseteq I$. Keep [warranted, recognized constitutive rulings](../theory/cases.md#what-the-ruling-changes), awarding exactly the affirmed claims. Vary only the grounds. Write $F(B)\subseteq D$ for the result.

| Allowed grounds | Exact class of maps $F$ |
|---|---|
| Alternative positive single items | Preserve unions including the empty union |
| Arbitrary nonempty positive conjunctions | Increasing under inclusion with $F(\varnothing)=\varnothing$ |
| Both signs with priority and possibly unconditional grounds | All maps |

For the first row take the [direct image](constructions.md#the-calculation) of $B$ under the relation “item supports claim”. Conversely read off this relation from singleton records. For the second, take the minimal records supporting each claim as its sufficient conjunctions. The rule requiring both of two items separates the first two rows.

For the third, create a ground for each claim $c$ and each $A\subseteq I$. Require every item in $A$. Give it sign $+$ iff $c\in F(A)$ and sign $-$ otherwise. Rank strictly larger premise sets above smaller ones under inclusion. At $B$ the unique maximal active ground for $c$ is its ground for $B$. Thus the [resolution policy](support.md#from-support-to-warrant) realizes the table. “Award on $i$ unless $j$” separates this class from the second. Without unconditional grounds the same construction realizes exactly the maps sending the empty record to the empty set.

This freedom has an identification cost. Fix a known universe of $n$ unit claims in one release profile. For **distinct** records with counts $a,b$, in the unrestricted row any integer between $\max(0,a-b)$ and $\min(a,n-b)$ can be lost from the first to the second. For a proposed loss $t$, take $a-t$ common labels, $t$ exclusive to the first, and $b-a+t$ exclusive to the second. These quantities are nonnegative and fit in $n$ precisely on that interval. Fill the other records independently. In the increasing row the [path bound](../theory/recovery.md#how-many-claims-can-change) can be tighter, even for incomparable records.

## How large must a joint test be?

Keep the [alternative single-item grounds](../theory/recovery.md#what-withdrawals-identify) model. Each claim needs one of a nonempty set $G$ of supporting items. Any act in its release profile $L$ removes it. As before, $n(B,W)$ counts the units needed after admitting $B$ and exercising $W$. Let $m=n(I,\varnothing)$ be total demand.

For an integer $t\ge 0$, suppose we observe

- the full-record baselines $n(I,W)$ for $|W|\le t$,
- all $n(B,W)$ with $|B|+|W|\le t$.

**Sharp bound.** If $m<2^t$, these observations determine the demand of every pair $(G,L)$. Thus with at most seven units, three items and releases in total suffice in each test besides the baselines. The bound concerns how much each test combines. There can be many tests.

Give each unit of demand a copy of the set $S=(I\setminus G)\sqcup(\Lambda\setminus L)$ of items that do not support it and acts that do not release it. Then

```math
n(I,W)-n(B,W)=\#\lbrace S\mid B\sqcup W\subseteq S\rbrace
```

with multiplicities. We therefore know how many copies contain each set of at most $t$ coordinates. Two explanations agreeing on these counts, after cancellation of common copies, form a **$[t]$-trade**. We use the minimum volume result discussed by [Ghorbani, Kamali, Khosrovshahi and Krotov, *On the volumes and affine types of trades*](https://arxiv.org/pdf/1810.02296#page=1).

Here is a direct proof. A nonempty difference at $t=0$ needs at least one copy on each side because totals agree. For $t>0$, choose a coordinate distinguishing two remaining sets. Split each side into sets containing that coordinate and sets omitting it, then erase the coordinate. Each part separately agrees across the two sides through size $t-1$. For the first part include the coordinate in each query, and for the other subtract those counts from the unrestricted ones. Both parts are nonempty, since their sizes agree across sides. Neither part acquires a common copy. Each side thus has at least $2^{t-1}+2^{t-1}$ remaining units by induction.

For sharpness, suppose there are at least $t+2$ coordinates including at least one item. Reserve one item that supports every claim and vary $t+1$ other coordinates. On one side use the even subsets of these coordinates as the sets $S$, and on the other the odd subsets. All other coordinates are absent from $S$. Each side has $2^t$ units and each test through size $t$ misses a coordinate whose toggle pairs the two sides. This gives identical baselines and test results, yet different pairs $(G,L)$. The varying coordinates can mix evidence and release acts. Extra units common to both sides preserve ambiguity.

If $I$ is nonempty and $|I|+|\Lambda|\le t+1$, the observations suffice at every volume. They supply all proper-subset counts and the full set occurs zero times because $G$ is nonempty. Subtract counts of strict supersets in decreasing order of size. The argument requires integer demand and individually sufficient items. For joint grounds a claim requiring all of a large file could be absent on every small record.

## Do the tested records determine the untested ones?

Use the increasing model with only nonempty positive grounds. Let $\mathcal B$ be the tested records, including $\varnothing$ and $I$, with one count table $f$ for one release profile. Assume it has an explanation. For any $B\subseteq I$ put

$$
l(B)=\max_{P\in\mathcal B:\ P\subseteq B}f(P),
\qquad
u(B)=\min_{Q\in\mathcal B:\ B\subseteq Q}f(Q).
$$

**The assignment on all records is unique up to one renaming iff** the [observed quotient is a chain](../theory/recovery.md#when-is-identity-determined) and $l(B)=u(B)$ at every untested record.

Every observed assignment extends by taking, at $B$, the union of assigned sets on tested subsets. This is increasing and preserves each tested value. Thus ambiguity on the observed family persists. If a bound differs, both $l$ and $u$ are increasing extensions of the count table. Their threshold explanations differ even in count at that record. Conversely the chain fixes the observed assignment up to renaming. Choose tested witnesses $P\subseteq B\subseteq Q$ attaining equal bounds. Their assigned sets coincide by inclusion and equal cardinality, forcing the assignment at $B$.

For example, on the tested chain $\varnothing,\lbrace i\rbrace,\lbrace i,j\rbrace$ with counts $0,1,1$, the single claim could require $i$ or accept either item. The untested record $\lbrace j\rbrace$ distinguishes them.

## Which bounds can be attained together?

Fix a target record $Y$. For all tested $P$, let $g(P)$ count claims present at $P$ but absent at $Y$. Write $n=f(I)$. A proposed integer vector is attainable exactly when

- $g$ and $f-g$ are nonnegative and increasing,
- $g(Y)=0$ and $g(I)=n-f(Y)$.

Necessity follows by partitioning claims according to presence at $Y$. For sufficiency take disjoint threshold explanations for the two tables. All the claims in the second part are present at $Y$ because $(f-g)(Y)=(f-g)(I)$.

Thus $g(P)=d(P,Y)$ realizes all upper bounds for a **common target** at once. The inequalities follow from the path proof, and $d(I,Y)=n-f(Y)$ by the direct downward step and the lower bound. Taking the ordinary threshold explanation for $f$ realizes every lower bound at once.

For **different targets**, all upper bounds need not be compatible. Take the empty record of count zero, three incomparable singleton records of count one and the full record of count two as the tested family. Any two singletons can have different claims. All three cannot have pairwise different claims.

For a symmetric measure, the largest possible size of $A(B)\mathbin{\triangle}A(B')$ is $2d(B,B')-f(B)+f(B')$. This is also the least path length when each comparable step is charged the absolute change in count. On every path the drops minus the rises telescope to $f(B)-f(B')$.

## Mathematical antecedents

The identification problem combines several known constructions. The following comparisons concern the mathematics, with no claim of priority.

- For $n>0$, the normalized count $f/n$ lies in an order polytope. Binary monotone triggers are indicators of up-sets. See [Stanley, *Two Poset Polytopes*, Theorem 1.2 and Corollary 1.3](https://math.mit.edu/~rstan/pubs/pubfiles/66.pdf#page=3). The least face containing the count identifies comparable points tied in value. The [marked version in Pegel, Propositions 3.2 and 3.12](https://arxiv.org/pdf/1610.01393#page=5) describes the resulting quotient with fixed endpoints.
- The threshold explanation gives a nested family of triggers. After reversing the order, [Mori, Lemma 2.1 and Theorem 2.5](https://arxiv.org/pdf/2307.08447#page=2) relate connected differences of nested ideals to simplex faces. Here consecutive distinct thresholds differ on one interior count level. Other differences are unions of successive levels. All such differences are connected precisely when each interior level is connected and neighboring interior levels are linked, the chain condition after contraction. The direct proof in the [current account](../theory/recovery.md#when-is-identity-determined) also supplies a competing **integer** explanation when uniqueness fails.
- For comparable $P\subseteq Q$, writing $g$ and $f-g$ as increasing functions gives the difference constraints $g(P)-g(Q)\le 0$ and $g(Q)-g(P)\le f(Q)-f(P)$. [Joswig and Loho, *Weighted digraphs and tropical cones*, Lemma 2](https://arxiv.org/pdf/1503.04707#page=5) prove tightness of the shortest path bounds for such constraints. Splitting the resulting integer tables into claims shows which bounds and intermediate values are realizable here.

An unresolved question for this model is which collections of pairwise losses can be realized simultaneously when the targets differ. The three-singleton example shows why testing each proposed loss in isolation will not suffice.
