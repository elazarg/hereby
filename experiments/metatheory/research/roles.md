# Persons, positions and offices

An individual can testify about an event, decide a claim for an organization, receive a benefit and owe a duty. The [participation model](participation.md) relates these roles within one matter and across matters. Splitting them also allows a beneficiary who cannot act and an office whose occupant changes. The starting points are [Hohfeldian relations](https://plato.stanford.edu/entries/rights/), [Kurki’s incidents of legal personhood](https://academic.oup.com/book/35026/chapter/298855652) and [institutional roles](https://plato.stanford.edu/entries/social-institutions/).

## Who stands in what relation?

Use $A$ for possible parties, including collective parties. Only parties who act need act sets $X_a$. Each situation $s$ carries a set $\mathcal D_s$ of triples $(a,b,L)$, read as a duty of $a$ to $b$ to act in $L\subseteq X_a$. In a [force model](kinds.md#one-frame-four-observations) take the image of the directed duty tokens of $V(s)$ under their terms map. This set of triples identifies tokens with equal terms. Preserve the tokens themselves for [separate releases or exclusive credit](performance.md#which-claims-can-be-covered).

- A claim is the same entry with coordinates $(b,a,L)$. Reversing twice is the identity. Retain a separate beneficiary $c$ if performance is owed to $b$ for $c$'s benefit.
- Put $P_{ab}=\bigcap\lbrace L\mid(a,b,L)\in \mathcal D_s\rbrace$ with empty intersection $X_a$. When duties combine conjunctively, $a$ is at liberty **against** $b$ to do $x$ iff $x\in P_{ab}$. Here an implied claim to $L$ means $P_{ab}\subseteq L$. Thus $b$ has no implied claim to abstention from $x$. A duty to another party can still rule it out. Explicit grants of leave require a separate relation.
- After closing each family of duties under supersets and arbitrary intersections (including the empty one), the inverse is exact. The family is precisely $\lbrace L\mid P_{ab}\subseteq L\rbrace$. Without closure, a single duty to do both things and two separate duties can give the same $P_{ab}$ but allow different releases. With $P_{ab}=\varnothing$ the closed reading implies every duty toward $b$. Keep the individual entries to study conflicts.

For powers, let $z_b(s)$ list the institutional positions of $b$, including procedural ones, and let $T(s,e)$ be the successors counted for a move by its credited actor. For a target $Y$ in the space of $b$'s positions, define

$$
\mathrm{Pow}_s(a,b,Y)\iff z_b(s)\notin Y\ \land
\exists e\text{ credited to }a,\quad
\varnothing\ne T(s,e)\subseteq z_b^{-1}(Y).
$$

This version asks for the power to secure a change conditional on recognition. To guarantee both recognition and the change by attempting the act, require also $T(s,e)=U(s,e)$. Switching the parties gives $b$'s liability to that exercise. Negation gives $a$'s disability and, on reversing, $b$'s immunity with respect to that power. A possible change on only some successors gives a weaker power. Neither definition asks whether the act was [permitted](institutions.md#permission-and-power).

**Standing** in a simple procedural model is power, via a filing on issue $q$, to put a specified decision maker under a new duty to answer $q$. A claimant may have this power without a claim on the merits. Someone else may have it for a claim belonging to an incapable party. Formally vary the filing edges while keeping $\mathcal D_s$ fixed, or vary the underlying duty while fixing the filing edges and response duty. Access to the filing channel is another question.

## Who acts for whom?

Let $H$ be individuals, $O$ offices, $h_s(o)\subseteq H$ their current occupants, $b_s(o)\in A$ the party represented, and $G_s(o)$ a set of authorized act labels. Individuals can be parties via a map $H\to A$. A simple [agency](https://www.law.cornell.edu/wex/agency) model credits an occurrence $(i,o,x)$ to $b_s(o)$ exactly when

$$
i\in h_s(o),\qquad x\in G_s(o).
$$

This tests attribution. One may separately require jurisdiction, an accepted instrument, or joint action before the move takes effect. Personal responsibility can remain with $i$ even when the resulting duty belongs to $b_s(o)$. An organization can persist as that party through complete turnover. A holder might be unable to perform the act, while an outsider can obstruct it. This separates formal competence from [actual control](organizations.md#from-a-profile-to-a-single-act).

**Delegation.** At one situation fix initial scopes $B_o$ and delegation edges $o\xrightarrow{L}p$ limited to $L$. In the model where any received competence may be passed on within these limits, take the least family containing $B_o$ with $G(o)\cap L\subseteq G(p)$ on every edge. Then

$$
G(p)=\bigcup_{o_0\to\cdots\to o_r=p}
\left(B_{o_0}\cap\bigcap_{j=1}^r L_j\right).
$$

Include length zero. Extending paths proves closure. Induction on length proves minimality. Thus losing a delegation removes $x$ exactly when it destroys the last path carrying $x$ from a seed. Circular delegation alone confers nothing. This is [generation from a basis](law.md#two-answers-about-authority) on office–act pairs. To distinguish exercise from subdelegation, carry separate labels for each.

## What is lost by forgetting the parties?

For distinct $b,c$ give $a$ a single duty with the same performance $L$ owed to one of them. Conduct guidance agrees in both models, even on every menu. If only the creditor can release it, the credited release events distinguish them. If every event ignores creditor identity and one observes only performances, projecting out the creditor is exact for those observations. The [test for organizations](organizations.md#when-is-the-organization-one-actor) makes this last condition precise over histories.
