# Practice and acceptance

Here we study restrictions on force $V:S\to 2^N$, leaving value, guidance and recognition free. Every such map extends to a [system](kinds.md#one-frame-four-observations) by recognizing every edge. For the general dependence classes see [sources and moral limits](kinds.md#sources-and-moral-limits).

## Practice and attitude as one construction

Here is a concrete way to supply the data. At $s$ take a finite nonempty sample of occasions and participants. For each proposed standard $n$ record binary observations. A column passes when the fraction of ones reaches a fixed threshold in $(0,1]$. Different columns can sample different groups. The tests below specify the observations, without inferring an attitude from mere conformity.

| Column | A one records |
|---|---|
| Practice | Observed act $d_a(t)\in P_n(t,a)$, or profile $d_G(t)\in P_n(t,G)$ for a joint standard |
| Criticism | The respondent endorses criticism of a specified departure from $n$ |
| Legal acceptance | A respondent in the designated community identifies $n$ as legally required or permitted, as specified by the question |
| Official acceptance | An officeholder deciding within jurisdiction cites $n$ as a ground of decision |
| Conditional motivation | The respondent selects conformity when both peer conformity and peer approval are expected, and departure when either expectation alone is removed |

Here $d_a(t)$ is the act observed on occasion $t$ and $d_G(t)$ is the observed profile. Each column is a binary array indexed by the sample and $n$. For the last column one entry is the product $b(1,1)(1-b(1,0))(1-b(0,1))$, where $b$ is the observed binary choice in each condition. Other measurements with the same pass sets give identical restrictions.

Let $P(s)$ collect standards passing practice, and $J(s)$ those passing a chosen attitude test. One exact specification is $V(s)=P(s)\cap J(s)$. Changing the column gives models of etiquette, [two forms of legal custom](law.md#two-tests-for-legal-custom) or conditional social motivation. For a system-level test let $n$ denote a whole proposed code, sample its subjects for compliance and officials for acceptance of its public standards. This uses the same construction with a different unit of observation.

A coordination account can use another test derived from [profile preferences](comparison.md). For a proposed recurrent profile $z$, require at every situation reachable by a chain of equal individual views within $G$ that the observed profile be $z$ and that $z$ and some alternative are strict equilibria. This is the [common-knowledge version](belief.md#what-the-group-knows) on partition views. The [convention model](kinds.md#three-kinds-on-the-same-frame) adds guidance and recognition to this force condition. A record of approval contributes no equilibrium condition by itself. A [dynamic account](causes.md#how-does-a-convention-persist) can instead ask which deviations will spread. The [social recognition account](law.md#two-answers-about-authority) uses these observations to select founding standards and tests public compliance separately.

**Output inclusion differs from theory inclusion.** With observations fixed, adding a conjunct can shrink $P(s)\cap J(s)$. The two exact theories of $V$ are either identical or incompatible. If the test gives only an upper bound on $V$, shrinking the bound specializes the theory. For a lower bound the implication reverses.

## Eliminate a hidden attitude

Suppose only practice is observed. Fix $v:S\to I$ and allow any hidden response $J:I\to 2^N$. Define

$$
\mathcal A_v(P)=\lbrace V\mid \exists J,\ \forall s,\ V(s)=P(s)\cap J(v(s))\rbrace.
$$

**Elimination theorem.** Membership is equivalent to

$$
V(s)\subseteq P(s),\qquad
v(s)=v(t)\ \Longrightarrow\ V(s)\cap P(t)\subseteq V(t).
$$

Necessity is immediate. For sufficiency take $J(i)=\bigcup_{s:v(s)=i}V(s)$. The implication prevents this witness from admitting anything extra. This is a [bounds and implications theory](information.md) with upper bound $P$ and edges between equal-view occurrences of the same practiced standard.

Consequences follow without introducing any new predicates.

- With a separate attitude at every situation the theory is exactly $V\subseteq P$. Any positive number of unrestricted hidden endorsements collapses to this same bound.
- For fixed $P$, $\mathcal A_v(P)\subseteq\mathcal A_w(P)$ iff $w(s)=w(t)$ implies $v(s)=v(t)$ whenever $P(s)\cap P(t)\ne\varnothing$. A violating pair is separated by endorsing a shared standard at just one $v$ value.
- Requiring two representations of the **same** $V$ conjoins their edges. For each $n$, membership is constant on connected components of the union of their view relations restricted to situations practicing $n$.

**Two approvals within one representation** behave differently. For $V(s)=P(s)\cap J(v(s))\cap J'(w(s))$, take the same union witness separately for each view. This works iff substituting both minimal witnesses recovers $V$. Every witness must contain these unions. With one universally practiced standard and two independent binary views, possible positive sets are precisely products of row and column subsets. A singleton works, but the union of opposite singletons does not. By [exact scope](information.md#removing-duplicate-descriptions) this theory admits no presentation by bounds and single-premise implications.
