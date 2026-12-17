# What can the record establish?

A statement can oppose a claim, fail to support it, or be missing from the file. The three can have different consequences. [Truth, warranted findings and institutional effect](adjudication.md#what-is-proved) are further questions.

## From items to opposing grounds

Fix a situation $s$ and a reading $r$. Let $I$ be a finite set of identified source items. A complete admitted record $B\subseteq I$ specifies which are available for use. Include purpose in the item if admission is restricted. Different items may assert the same thing. A completed record can contain false reports.

For a question $q$, take finitely many labeled grounds $h$ with sign $\sigma(h)\in\lbrace+,-\rbrace$ and required items $L_h\subseteq I$. Define the active grounds and raw support by

$$
H_q(B)=\lbrace h\mid L_h\subseteq B\rbrace,\qquad
P_q(B)=\lbrace \sigma(h)\mid h\in H_q(B)\rbrace .
$$

Neither side, either side alone and both sides are four possible answers. In a dispute about publication, the two signs might mean support for an express permission and support for a prohibition. This leaves actual [guidance](kinds.md#from-force-to-guidance) to a further policy.

Varying the grounds gives exactly the [monotone tests](authority.md#grounds-as-minimal-sufficient-facts) of $B$ for each sign. Reducing each family of $L_h$ to its minimal members loses no raw answer on any record. A test requiring the **absence** of an item can instead use the signed conditions there. The monotonicity results below require positive item tests, even for a ground whose conclusion is negative.

## Does a named reason represent a single ground?

Suppose an account reports, at each of finitely many points $s$, an admitted record $B_s\subseteq I$ and a bit $a_s$ saying a particular named reason applies. Keep fixed which items may be inspected. Requiring the same reason to have one conjunctive ground on every record is stronger than asking whether its conclusion admits some family of grounds.

**Single ground.** Put $G=\bigcap_{s:\ a_s=1}B_s$, taking $G=I$ for an empty intersection. A set $L$ of required items with $a_s=1\iff L\subseteq B_s$ exists iff $G$ is contained in **no** negative record. Necessity holds because every possible $L$ lies in $G$. For sufficiency use $G$ itself. If unconditional grounds are forbidden require $G\ne\varnothing$ as well.

**Any family of grounds.** A disjunction of such tests fits iff no positive record is contained in a negative one. Necessity is monotonicity. Conversely use the distinct minimal positive records as sufficient grounds. This allows an empty family and an unconditional ground.

On two singleton records and their union, a reason that always applies could be unconditional or could use either item. Include the empty record with a negative answer. The family still works, but a single ground is now impossible. An affirmative answer on a singleton followed by a negative one on the union refutes both descriptions. Read the test relative to the chosen evidence vocabulary. Adding a new item meaning “no objection” changes what can be represented.

## When can priorities ignore the identity of grounds?

One can keep all signs $S_q(B)=P_q(B)$ or select only the signs of maximal active grounds. With a strict partial priority order $\prec$, the second choice gives

$$
S_q(B)=\lbrace \sigma(h)\mid h\in H_q(B),\quad
\nexists k\in H_q(B)\text{ with }h\prec k\rbrace .
$$

For instance a scout reports a channel deep enough for passage, while a measurement puts it below the required depth. Both signs have support. Giving the measurement higher priority leaves only the negative sign. Giving both sources equal rank keeps both.

**Exact test.** Suppose both signs occur among possible grounds and every subset of grounds can be active. The maximal signs are determined by raw signs alone iff one of the following holds across **all** opposite-sign pairs.

- The positive ground has higher priority.
- The negative ground has higher priority.
- Neither has higher priority.

Indeed every opposite-sign pair has the same raw signs. Its maximal signs distinguish the three cases, proving necessity. In the first two cases all grounds on one side lose whenever the other is present. In the third case each present side keeps at least one maximal ground by finiteness. For restricted records apply the [dependence test](constructions.md#1-dependence-on-a-view) on the realized active sets only.

## From support to warrant

On the finding menu $\mathcal X=\lbrace+,-,?\rbrace$, one resolution policy warrants the unique selected sign when there is one and leaves the issue open otherwise. Thus

```math
D_q(B)=
\begin{cases}
S_q(B) & \text{if exactly one sign survives},\\
\lbrace ?\rbrace & \text{otherwise}.
\end{cases}
```

With only positive grounds, this warrants $+$ exactly when $+\in P_q(B)$. With both signs available, priority can defeat a supported sign. Silence and unresolved conflict both warrant $?$ under this policy. The [case model](../theory/cases.md) takes $D_q(B)$ as the judge's guidance. Whether issuing $x$ actually settles the issue depends on the recognized successors of $e_x$.

## When is absence established?

Write $\mathcal B=\mathcal B(s,r)\subseteq 2^I$ for the possible complete admitted records at fixed $(s,r)$. If the situation and reading already fix admission, use the singleton family. If either is unsettled, retain all compatible triples $(s,r,B)$. For each question specify the records on which its answer $f_q$ is defined. Extend it by a distinct tag $\mathsf{out}$ elsewhere. Answers can record raw support, selected signs, or decisions. The joint observation for questions $Q$ at fixed $(s,r)$ is

$$
\lbrace (f_q(B))_{q\in Q}\mid B\in\mathcal B\rbrace .
$$

An empty family means no compatible record. A tag means the question is outside its domain on that record. Two different answers on different records express uncertainty. Opposing grounds in a single record express conflict. Keep [one completion across questions](readings.md#one-reading-or-several) unless independent variation is intended.

Take a nonempty family wholly in scope. A binary answer is **determined** iff it is constant over the family. For the test $+\in P_q(B)$ a determinate no means no completion gives positive support. This alone cannot establish negative support. An explicit denial can even coexist with positive support.

A **coverage certificate** permitting reliance on a binary result $v$ is sound iff $f_q(B)=v$ on every compatible record. A missing certificate leaves open whether such agreement holds. If a certificate was proved using a larger family of records, it remains sound under every nonempty restriction.

**Exact bounds from itemwise information.** Let $L=\bigcap\mathcal B$ and $U=\bigcup\mathcal B$. For a monotone binary test $f$ on all records, $f(L)\le f(B)\le f(U)$ for every completion. Both bounds are attained for **every** such test iff $L,U\in\mathcal B$. Sufficiency is immediate. If $L$ is absent, every completion meets $U\setminus L$ while $L$ does not. If $U$ is absent, the test requiring all of $U$ fails on every completion. Both separating tests are raw support questions.

For example, suppose the possible records are $\lbrace i\rbrace$ and $\lbrace j\rbrace$. Either report suffices. The claim is supported on every record and the report count is exactly one, even though the itemwise bounds on that count are zero and two.

Priority can destroy even the bounds. Let items $a,b,c$ separately support $+,-,+$ in increasing priority. Among records between $\lbrace a\rbrace$ and $\lbrace a,b,c\rbrace$ the two endpoints select $+$ but $\lbrace a,b\rbrace$ selects $-$.

## What do withdrawals reveal?

Fix $B$ and one sign. Allow every edit $B\mapsto B\setminus W$ for $W\subseteq B$, keeping the question in scope and the grounds fixed. These are changes to a record for comparison. An actual retraction can require authorization and cause an [institutional update](institutions.md#exact-updates).

Let $\mathcal G$ consist of the distinct minimal item sets supporting the sign in $B$. For any family $\mathcal E\subseteq 2^B$ let $b(\mathcal E)$ be the inclusion-minimal sets hitting every member

$$
b(\mathcal E)=\min_{\subseteq}\lbrace W\subseteq B\mid
\forall L\in\mathcal E,\ W\cap L\ne\varnothing\rbrace .
$$

**Recovery.** The minimal withdrawals leaving the sign unsupported are precisely $b(\mathcal G)$. They determine $\mathcal G$ exactly by [blocker duality](sources.md#three-representation-results), $b(b(\mathcal G))=\mathcal G$.

Indeed the sign is absent after an edit precisely when every sufficient ground is hit. A set $S\subseteq B$ hits every minimal withdrawal iff it contains some $L\in\mathcal G$. Containment suffices by definition. Otherwise $B\setminus S$ hits every ground and contains a minimal withdrawal disjoint from $S$. Take minimal such $S$ to obtain the identity. This includes an unsupported sign (empty withdrawal suffices) and unconditional support (no withdrawal suffices).

**Sharp bound.** Given at most $m$ minimal grounds, withdrawals of size at most $m$ suffice. Each member of a minimal withdrawal must hit a ground missed by every other member, requiring distinct grounds. For $m\ge1$, two different collections of $m$ singleton alternatives from $m+1$ items both survive every smaller withdrawal and differ on a withdrawal of size $m$.

If either of two statements supports a claim, withdrawing one changes the active grounds while preserving support. Withdrawing both removes it. In the [case model](../theory/cases.md), observing the warranted finding after each edit gives the same recovery when only positive grounds exist. Observing an issued ruling alone supplies no such guarantee. Edits invalidating the record or changing coverage require separate tests.

**Which claim survives?** For [claims supported by individual statements](performance.md#what-can-be-recovered-from-withdrawals), the minimal grounds of claim $c$ are the singletons of its supporting statements. Asking whether **any** claim survives recovers only the union of these statements. Counting the units needed under exclusive credit can recover their grouping into claims, up to renaming, for unit claims with full eligibility and arbitrary withdrawals. Allowing joint grounds can defeat this stronger recovery while the theorem for a single sign still holds.
