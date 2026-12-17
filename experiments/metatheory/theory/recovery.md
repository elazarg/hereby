# 3. What conduct reveals about claims

Two records each give rise to one obligation. Do they give rise to the **same** obligation? An amount alone rarely settles identity. We first show what can be learned by observing releases. We then bound the remaining ambiguity by comparing records.

## Observations and assumptions

In the [hearing model](cases.md), each candidate explanation holds its reading, grounds and decision rule fixed across the tests. Those grounds can vary between explanations. We assume no additional restrictions from a particular instrument. Start each test afresh. Let $F(B)$ be the claims live after a warranted, recognized constitutive ruling on the admitted record $B\subseteq I$. Treat claims as identified across comparisons. Let $I$ and the claim set $D$ be finite.

After the ruling allow every subset $W$ of a fixed finite set $\Lambda$ of release acts. Claim $c$ has a **release profile** $\lambda(c)\subseteq\Lambda$. Each act removes exactly the claims it can release. The acts are recognized, commute and have no other effects. Earlier credits are absent. All claims have the same debtor and any unit qualifies for every remaining claim. Credit is exclusive and can be assigned after the releases.

Our observation is whether $b$ units suffice, for every $b\ge 0$. Equivalently, we know the minimum

$$
n(B,W)=\sum_{c\in F(B):\ \lambda(c)\cap W=\varnothing} w_c .
$$

This observes a part of guidance. Offer the debtor a menu of all allocations of at most $b$ units and ask whether any permissible action exists. Full compliance and exclusive credit give the displayed threshold. Varying the record compares possible hearings. A release changes actual force after the hearing.

## What releases identify

**Proposition.** Two accounts give identical observations iff, at each tested record, their total demands agree separately for each release profile.

For $L\subseteq\Lambda$ put $f_L(B)=\sum_{c\in F(B):\lambda(c)=L}w_c$. Then

$$
n(B,\Lambda\setminus S)=\sum_{L\subseteq S} f_L(B).
$$

Recover $f_\varnothing(B)$ first and subtract the contributions of proper subsets in increasing order of size. This also proves sufficiency. When every claim requires one unit and profiles are known, arbitrary live sets are identifiable exactly when profiles are pairwise distinct. Otherwise two singleton stocks with the same profile coincide on all tests.

For example, suppose $c$ alone was live before a hearing but the judge affirms only $d$, another one-unit claim. A declaratory ruling keeps $c$ and a constitutive ruling awards $d$. Both record the same answer and require one unit. A release available only for $c$ separates them. If the profiles agree, no such test can distinguish these rulings.

## What withdrawals identify

Suppose claim $c$ has nonempty alternative grounds $G_c\subseteq I$. Each item in $G_c$ suffices on its own, so $c\in F(B)$ iff $G_c\cap B\ne\varnothing$. Allow every record. Now the observations determine **the total demand for each pair of grounds and release profile**. For $m(A,L)$ the demand of claims with $(G_c,\lambda(c))=(A,L)$,

$$
f_L(I)-f_L(I\setminus Q)=\sum_{A\subseteq Q}m(A,L).
$$

A claim disappears exactly when $Q$ removes every supporting item. Apply the same subset inversion again. Conversely these coefficients give the entire table $n$. With unit claims they recover the multiset of ground sets paired with release profiles. This determines that part of the description up to renaming the claims.

Separate comparisons can miss the pairing. Let statements $i,j$ each support a different one-unit claim and let $e$ release just one. Swap which claim $e$ releases. With both statements admitted all release tests agree. With no releases all withdrawal tests agree. Admit only $i$ and then exercise $e$. The required amounts differ. The [size bound for joint tests](../research/identification.md#how-large-must-a-joint-test-be) shows how much of this experiment suffices when total demand is bounded.

## How many claims can change?

Now allow grounds that require several items together. Fix one release profile and take unit claims. The counts $f=f_L$ are known on a finite family of records $\mathcal B$ ordered by inclusion, containing $\varnothing$ and $I$. Assume $f(\varnothing)=0$ and restrict attention to the $f(I)$ claims present at $I$. Each persists when items are added. We seek explanations by sets $A(B)$ of these claims satisfying

$$
|A(B)|=f(B),\qquad B\subseteq B'\Longrightarrow A(B)\subseteq A(B').
$$

These are precisely the possibilities with arbitrary nonempty positive grounds. For each claim take its minimal supporting records as sufficient conjunctions. Conversely such conjunctions preserve inclusion. An explanation exists for every increasing nonnegative integer table with these endpoints, by using $A(B)=\lbrace 1,\ldots,f(B)\rbrace$. Here increasing allows equality.

For a path of records in which consecutive records are comparable, charge zero for an upward step and the drop in count for a downward step. Let $d(B,B')$ be the least total charge from $B$ to $B'$. A path always exists through the empty record.

**Sharp bounds.** Across all explanations the possible values of $|A(B)\setminus A(B')|$ are exactly the integers

$$
\max(0,f(B)-f(B'))\ \le t\le\ d(B,B').
$$

The lower bound follows by counting. Upward steps lose no claims and downward steps lose exactly the drop in count. Every claim lost between the endpoints must be lost somewhere along the path. This proves the upper bound.

For attainability fix the target $B'$ and a proposed $t$ in the interval. Split the count at each record $P$ into

$$
g(P)=\min(t,d(P,B')),\qquad h(P)=f(P)-g(P).
$$

If $P\subseteq Q$, the two directed steps between them give

$$
0\le d(Q,B')-d(P,B')\le f(Q)-f(P).
$$

Truncating at $t$ preserves these inequalities. Thus $g$ and $h$ are increasing integer tables starting at zero. Give them disjoint sets of claims, using the first $g(P)$ and the first $h(P)$ labels in their respective sets at $P$. The $g$ part has $t$ claims at $B$ and none at $B'$. The $h$ part loses none because $f(B)-t\le f(B')$. This realizes exactly $t$.

**Example.** Five unit claims are live on the full record $\lbrace i,j,k\rbrace$. The records $\lbrace i\rbrace$ and $\lbrace j\rbrace$ each yield two claims. With only these counts and zero on the empty record, the two pairs could be disjoint. Now observe three claims on $\lbrace i,j\rbrace$. The path up to this record and back down costs one, so at least one claim must be shared. Exactly one can be shared, by taking pairs $\lbrace a,b\rbrace$ and $\lbrace b,c\rbrace$ within the triple $\lbrace a,b,c\rbrace$. Both can be shared by using the first pair twice.

## When is identity determined?

Identify comparable records with equal count, including all identifications forced by transitivity. Order the resulting classes by the comparisons inherited from the records, taking transitive closure. This is a partial order since count strictly increases on each step between distinct classes.

**Uniqueness criterion.** The entire assignment on the tested records is determined up to one common renaming of claims iff the resulting order is a chain.

Indeed $d(B,B')=0$ exactly when the class of $B$ is below or equal to that of $B'$. The bounds therefore characterize the inclusions $A(B)\subseteq A(B')$ forced in every explanation. On a chain, the sets must be nested, so numbering the claims by first appearance gives the same explanation up to renaming. For incomparable classes choose $B,B'$ with $f(B)\le f(B')$. The first-label explanation loses no claim along this comparison. The upper bound is positive and attainable. Losing a claim is invariant under renaming, so the explanations differ.

With items $i,j$, the counts $0,1,1,2$ on the empty record, the two singletons and the full record admit two explanations. One uses a separate claim for each item. The other uses one claim supported by either item and another requiring both. In contrast, counts $0,1,1,1$ force the very same claim at both singletons because each is comparable to the full record of count one.

Apply the criterion separately to each release profile. Claims in different profiles cannot be interchanged without changing their powers of release. The conclusion concerns unit claims and their behavior on the tested records. The data do not name the creditors, distinguish a two-unit claim from two otherwise identical unit claims, or determine the actual derivations used by a judge.

The [next chapter](realization.md) asks what a representation must preserve when we also care about recognition of the releases or a policy for the debtor.

[Research notes on identification](../research/identification.md) give the connection to order polytopes and difference constraints, the case of untested records, and the limits of combining pairwise bounds.
