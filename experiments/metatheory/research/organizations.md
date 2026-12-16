# Organizations as parties, decision makers and processes

An organization may hold [positions](roles.md), produce collective acts, or coordinate a process without ever making a collective choice. Each model below can be used independently. A single organization can realize several of them by identifying the party, offices and acts that they share.

## Filling the offices

An office specifies a continuing function. A task may require several simultaneous performances, including two performances of the same function. Use a finite set $J$ of slots for these and a finite set $H_j$ of eligible people for each slot, drawn from the [current occupants](roles.md#who-acts-for-whom). An allocation assigns $f(j)\in H_j$ to each slot. A person can fill several slots. For required overlap, previous participation or disqualification, use the [general assignment test](participation.md#exact-reduction-for-restrictions-on-who-is-the-same-person). To separate conflicting functions impose $f(j)\ne f(k)$ on specified pairs. With a common pool of $r$ people this is exactly graph coloring with $r$ colors. Renaming people as colors gives the inverse correspondence.

When **all** slots must be independent, [Hall’s theorem](https://math.mit.edu/~fgotti/docs/Courses/C.%20Combinatorial%20Analysis/30.%20Matchings%20and%20Hall%27s%20Theorem/Matching%20and%20Hall%27s%20Theorem.pdf#page=1) gives the exact test

$$
\forall L\subseteq J,\qquad \left|\bigcup_{j\in L}H_j\right|\ge |L|.
$$

Necessity counts the distinct performers. For sufficiency induct on the number of slots, with zero and one immediate. If a nonempty proper subset is tight, staff it first. Removing its people preserves the inequalities on the rest by applying the original test to unions with the tight set. Otherwise give one slot any eligible person. Each remaining nonempty subset had at least one spare person, so induction applies.

The same office can have independent reviewers. Two different offices can have just one common occupant. Even distinct people can be controlled by the same principal. To require distinct principals instead, use the images of the eligible sets under the map to principals, assuming one principal per person here.

## From a profile to a single act

For participants $G$, let $\alpha:\prod_{a\in G}X_a\to Y$ combine their reports into an organizational act. Allow a distinguished result for no decision. Given a target $D\subseteq Y$, a coalition $L\subseteq G$ controls its attainment if

$$
\exists x_L\ \forall x_{G\setminus L},\qquad \alpha(x_L,x_{G\setminus L})\in D .
$$

A veto is control of the complement. For a binary decision requiring $r$ of $n$ independent yes votes, $1\le r\le n$, the minimum controlling and vetoing sizes are $r$ and $n-r+1$. Set all outsiders against the coalition to prove necessity. Unanimity gives each participant a veto and, for $n>1$, none unilateral passage. If one person casts several votes, calculate control on the underlying people’s actions composed with their assignment to slots. Counting slots can overstate independence.

**Can the result speak for one consistent party?** Let the admissible reports be a set $P\subseteq\lbrace0,1\rbrace^d$. For a fixed odd electorate, coordinatewise majority always returns an admissible report iff $P$ is closed under that operation. Take $P=\lbrace000,100,010,111\rbrace$. The reports $100,010,111$ yield $110$. If only the third coordinate is the act, majority on it gives zero. Majority on the first two followed by the unique admissible completion gives one. Thus the choice of what to aggregate matters even to an observer who sees only one bit. See [judgment aggregation](https://plato.stanford.edu/entries/social-choice/).

## When is the organization one actor?

Internal states $s\in S$ include personnel, documents and deliberations. Retain public states $p:S\twoheadrightarrow Z$ and external event labels $e$. Let $U(s,e)$ be possible next internal states, allowing internal work within a step. Write $p[B]$ for direct image. Does a single organizational transition relation $K$ predict **exactly** the public possibilities from every internal realization?

$$
K(p(s),e)=p[U(s,e)]\quad\text{exists iff}\quad
p(s)=p(t)\Rightarrow p[U(s,e)]=p[U(t,e)]\quad\text{for all }e .
$$

Necessity follows by substitution. Sufficiency defines $K$ by any representative, uniquely. Equivalently every internal path projects to a public path and every finite public path lifts from **each** representative of its start. Induct on length for lifting and use one step for the converse. The [one-step observation test](institutions.md#one-operation-on-observations) asks for a unique output where a move occurs. Here availability has to agree too, and several outputs are allowed. If every representative has exactly one successor per label, both tests coincide.

For instance, two hidden officeholders share a public state. One can only issue $x$, the other only $y$, and the holder persists. Taking the union of their moves at a single public state admits the spurious sequence $xy$. Remembering the holder repairs the model. If their available effects agree at each public state, turnover can be invisible. To preserve formal efficacy as well as behavior, apply the test separately to recognized and unrecognized moves if the distinction is observed.
