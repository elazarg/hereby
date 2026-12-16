# Which choices have to stay together?

Consider a finite nonempty set $Q$ of questions. They may concern different cases, rival amendments or withdrawals from one record. Fix finite nonempty answer sets $Y_q$. Use a **joint scenario**

$$
\omega=(s,r,B),\qquad B\in\mathcal B(s,r)\subseteq 2^I .
$$

Here $s$ supplies facts, $r$ is a reading of the governing text or practice, and $B$ is one complete [admitted record](support.md) of source tokens. A situation can specify the facts of several cases. Let $\Omega$ be the finite set of admissible scenarios, with any further shared choices made explicit. If empty, report incompatibility. Below assume $\Omega\ne\varnothing$.

## One reading or several

For each $\omega$ specify a nonempty set $Y_\omega\subseteq\prod_{q\in Q}Y_q$ of possible joint answers. Deterministic [record judgments](support.md#when-is-absence-established) give the singleton containing $`(f_q(B))_{q\in Q}`$ at fixed $s,r$. Include distinct tags for exceptional results such as conflict and inapplicability when observable. Set $`Y=\bigcup_{\omega\in\Omega}Y_\omega`$.

- A **shared reading** uses one $r$ for all questions. Any further shared choices must also agree across those questions.
- **Local discretion** within a scenario permits independent choices exactly when $Y_\omega=\prod_q\pi_qY_\omega$. Joint awards drawing on one fund may violate this.
- Where $Y_\omega$ gives acceptable responses, a **policy** must choose using the decision maker's view. With one common view a guaranteed acceptable response exists iff $\bigcap_\omega Y_\omega\ne\varnothing$. With other views use the [policy test](plans.md#can-a-subject-follow-the-rules). A family of possible judgments does not assign control of the choice.

For example, take two statements $i,j$ and two claims $c,d$ with identical terms. In reading $r_c$ either statement supports only $c$. In $r_d$ either supports only $d$. Starting at $B=\lbrace i,j\rbrace$, ask which claim survives removing $j$ and which survives removing $i$. These are edits of the same input, holding $r$ fixed. The possible pairs are $(c,c)$ and $(d,d)$. Answering separately admits $(c,d)$.

Assume each claim needs one unit and the same unit $u$ qualifies for either. Suppose the actual credit relation $M$ must be chosen before learning the reading. The only full [allocations](performance.md#which-claims-can-be-covered) are respectively $\lbrace(u,c)\rbrace$ and $\lbrace(u,d)\rbrace$. Neither works for both under exclusive credit. Knowing which claim survived would allow a contingent allocation.

## Interpretation across documents and systems

Let $\Gamma\subseteq\mathcal R\times\mathcal K$ specify which readings $r$ are compatible with which whole normative systems $k$. For instance, on a fixed sample of cases require the answer tuple $h_v(r)$ for version $v$ to belong to the set of joint answers allowed by $k$ on the same questions. Require agreement only where the document is meant to decide the issue.

Let $A_{\mathcal R}\subseteq\mathcal R$ pass the [document tests](documents.md#which-meaning-does-the-instrument-carry) and $A_{\mathcal K}\subseteq\mathcal K$ pass the [system tests](law.md#interpretation-as-selection-among-entire-systems). Impose both by retaining $\Gamma\cap(A_{\mathcal R}\times A_{\mathcal K})$ before projecting. At fixed $k$ use $\omega=(s,r,B)$ as above with eligible $r$. If $k$ varies, include it in the scenario, using one pair $(r,k)$ across the questions.

**When is matching answers enough?** Suppose $p:\mathcal R\to Z$ and $z:\mathcal K\to Z$ give equal reports on $\Gamma$. The intersection $p[A_{\mathcal R}]\cap z[A_{\mathcal K}]$ gives exactly the feasible common reports for every choice of subsets iff $p(r)=z(k)$ implies $(r,k)\in\Gamma$. Sufficiency follows by pairing witnesses. Necessity uses singleton tests.

In the [delivery example](composition.md#one-example-across-the-models) admit both statements and suppose exactly the supported claims are in force. Both readings require delivery. Releasing claim $c$ removes the last duty under $r_1$ and leaves $d$ under $r_2$. Select $r_1$ and a system requiring $d$ after the release. Matching only today’s instruction accepts this pair. If compatibility also requires the same duties after release, no pair survives.

## The finest independent partition

A partition $\mathcal P$ of $Q$ allows a fresh witness for each block. Its answers are

$$
Y^{\mathcal P}=\prod_{H\in\mathcal P}\pi_H Y.
$$

Refining a partition may add answers and can never remove them. If facts and record must stay fixed while a reading varies by block, apply this operation within each fixed $(s,B)$ and only then take the union. Applying it after union permits the facts and record to vary too.

A **minimal forbidden assignment** prescribes answers on some $J\subseteq Q$ that no member of $Y$ extends, though every proper restriction extends. Connect any two questions jointly occurring in such a $J$.

**The components form the unique finest partition giving exactly $Y$.** In fact a partition works iff each forbidden assignment minimal in this sense is contained in one block.

If a minimal assignment crosses blocks, its restriction to each block extends separately. Recombining those extensions introduces a forbidden answer. Conversely every tuple outside $Y$ contains a minimal forbidden assignment by finiteness. A block containing it rejects that tuple. The component partition imposes precisely the required identifications.

This refines the [product test](constructions.md#2-joint-choice-and-independent-parts). The two claim questions above must stay together. Even knowing all pairwise possibilities can fail for three questions. The four binary triples of even parity admit every pair but link all three. The partition measures which answers can be recombined. It does not identify the source of their dependence.

## Partial weights

A judgment about relative likelihood restricts a distribution $\mu$ on $\Omega$. Let $\mathcal W$ contain all distributions satisfying the stated judgments. A judgment $\mu(E\mid L)\ge t$ here requires $\mu(L)>0$ and $\mu(E\cap L)\ge t\mu(L)$. For a new [observation](belief.md#degrees-and-revision), condition each eligible distribution giving it positive weight. An empty family gives no probability assessment. To assess a zero-weight supposition one may instead supply an ordered list of distributions and use the first giving the condition positive weight. This convention still leaves the answer undefined if none does.

For $\mathcal W\ne\varnothing$ and a binary question with event $E$ determined in each scenario, the possible weights are $\lbrace\mu(E)\mid\mu\in\mathcal W\rbrace$. A threshold is guaranteed iff every member passes. At a strict threshold $t$ equal to the infimum, all weights exceed $t$ iff the infimum is unattained.

If a joint answer remains open, let $W\subseteq Y$ be the successful answers. Under fixed $\mu$ the least and greatest shares of success over unrestricted choices within scenarios are

$$
\mu\lbrace\omega\mid Y_\omega\subseteq W\rbrace,\qquad
\mu\lbrace\omega\mid Y_\omega\cap W\ne\varnothing\rbrace .
$$

Choose a failure wherever possible for the first bound and a success wherever possible for the second. These choices may be unavailable under a common policy. The bounds assume an explicit success test for every answer, including any tags. A share among applicable cases requires a specified applicability event of positive weight and conditioning on it.

## Which probability tables suffice?

Suppose the joint answer $y\in Y$ itself has a distribution. Fix any nonempty family of scopes $H\subseteq Q$, possibly overlapping. Retain only the marginal table on each $H$.

**Those tables determine the expectation of $f:Y\to\mathbb R$ for every distribution iff**

$$
f(y)=\sum_H f_H(\pi_H y)\qquad (y\in Y)
$$

for some functions $f_H$. Take indicators for probabilities. The equality is required only on jointly possible answers.

Sufficiency follows by summing expectations. Conversely the sums form the span of the indicators of local answers. If $f$ lies outside it, a vector $v$ on $Y$ orthogonal to that span has nonzero inner product with $f$. Its entries sum to zero since constants belong to the span. Perturb the uniform distribution by $\pm\varepsilon v$ for sufficiently small $\varepsilon>0$. Both distributions keep every marginal and give different expectations.

**A fixed threshold can require just as much information.** Fix binary $f$ and $0<t<1$. All distributions agreeing on their marginal tables agree on the verdict $\mathbb E[f]\ge t$ iff $f$ has the same additive representation. If the representation fails, $f$ takes both values. Replace the uniform distribution in the proof by one giving total weight $t$ to successes and $1-t$ to failures, positive on every answer. The perturbations now give opposite verdicts.

The same proof works for any nonempty family of maps $p:\Omega\to Z_p$ on finite nonempty $\Omega$. Their output distributions determine the expectation of $g$ for all input distributions iff $g=\sum_p g_p\circ p$ with only finitely many nonzero terms.

Thus even if all answers recombine freely, their probabilities can be dependent. With two binary answers the expected count follows from the individual probabilities $p,q$. The probability $z$ of both has the sharp bounds

$$
\max(0,p+q-1)\le z\le\min(p,q).
$$

Indeed $z,p-z,q-z,1-p-q+z$ are exactly the four cell weights. If release of a parcel and knowledge of a defect each have probability $3/5$, each exceeds half while their conjunction can range from $1/5$ to $3/5$. If the only admissible pairs are $00,11$, the conjunction already equals the first coordinate. Knowing the joint possibilities changes which weight judgments suffice.
