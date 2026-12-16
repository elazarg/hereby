# Evidence, findings and adjudication

A decision is evaluated at the situation before issuance. [Its institutional effect](institutions.md#finality-and-fallibility) is evaluated along a successor edge. Neither fixes the other.

## When the judge saw the event

An eyewitness **observes**, a testifying witness **reports**, and a judge **decides**. These roles can be [assigned to the same person](participation.md). An observation can be mistaken. Reporting it is another act, and its admission for a particular use is a further question.

Fix one issue and a judging slot $j$ filled by person $p$. Write $u_p(s)$ for the person's available information and $v_j(s)$ for what may be used in that role. For example, let $B$ be the admitted record from other sources, $z$ the person's recollection and $b$ other private information. With $u_p=(B,z,b)$, consider three arrangements.

| Arrangement | Decision view $v_j$ |
|---|---|
| Judge may use firsthand perception directly | $(B,z)$ |
| Judge must rely on the record from others | $B$ |
| An observer supplies an admitted report $y$ | $(B,y)$, including the possibility of a report by the judge if permitted |

In the last row the judge receives $y$. Include it in their available information if needed. A policy respects the restriction on use if it gives the same response at equal $v_j$, holding the issue and menu fixed. A constant verdict could pass this behavioral test for several different reasons. The [retrieval model](capacity.md) separates stored from accessible information. Testing actual reliance requires a [causal or deliberative account](causes.md#why-does-an-official-decide-that-way).

A referee who sees an incident and rules on it exemplifies the first arrangement. An assistant who saw it can instead advise the referee, who retains the decision. See [IFAB Law 5](https://www.theifab.com/laws/latest/the-referee/) and [Law 6](https://www.theifab.com/laws/latest/the-other-match-officials/). No act of testifying to oneself is needed. The distinction also explains why a restriction on testifying as presiding judge and a disqualification for personal knowledge of disputed facts are different kinds of rule. Compare [US Federal Rule of Evidence 605](https://www.law.cornell.edu/rules/fre/rule_605) and [28 USC §455(b)(1)](https://www.law.cornell.edu/uscode/text/28/455).

**When can a separate witness replace direct observation?** Hold the other record $B$ and the underlying signal $z$ fixed across arrangements. Suppose the witness sends $y=g(B,z)$. A given direct decision policy $d(B,z)$ can be reproduced from the report iff on realized inputs

$$
g(B,z)=g(B,z')\quad\Longrightarrow\quad d(B,z)=d(B,z').
$$

Necessity follows because the judge receives identical inputs. For sufficiency choose any representative for each record and report. The proof also works for a set of warranted answers. The [communication model](communication.md#exactly-how-much-must-be-communicated) gives the minimum message size when the witness lacks the judge’s other record. With at least two possible answers, **every** direct policy survives iff $g(B,\cdot)$ is injective on the signals possible at each $B$. If two merge, a policy distinguishing them witnesses failure. A yes/no report of whether a ball crossed a line can suffice for that question while losing which player last touched it.

The converse matters too. Adding a person's own deterministic report to $(B,z)$ gives exactly the same information, even if making that report changes what is formally on record. If the judge and assistant saw different things, compare their actual views by the [dependence test](constructions.md#1-dependence-on-a-view). Either can contain information the other lacks.

Finally, a rule against overlap can exclude an assignment, make the act impermissible, or deny it institutional effect. For example, on a prohibited assignment one can remove the ruling from [guidance or recognition](institutions.md#permission-and-power) separately. These choices determine whether a disqualified judge can nevertheless settle the issue.

## What is proved?

For a fixed judge $a$ acting in this one capacity, write $v_a(s)=v_j(s)=i$ for the decision view. Below, “record” includes direct observation when the arrangement permits it.

One realization takes the admitted [source items](support.md) as this view. Two events can produce the same file and different facts. To vary the file at fixed facts use [scenarios](readings.md) as situations here, with projection to the underlying facts.

A fact map $w:S\to\Omega$ gives the circumstances in dispute. An issue $q\subseteq\Omega$ is true at $s$ iff $w(s)\in q$. Two dated files can describe the same circumstances. The facts compatible with the record are

$$
K(i)=\lbrace w(t)\mid v_a(t)=i\rbrace.
$$

An item is a candidate input to the record. If uses are restricted, take the view to record pairs of items and permitted purposes. Admission for $q$ means adding that item–purpose pair. An evidential update $s\xrightarrow e t$ preserves $w(s)=w(t)$ but can change $i$. A correction can restore possibilities, and even an admitted item can be redundant.

The [case model](../theory/cases.md) uses selected signs from a record to determine warrant. The following standards can instead use possibilities or weights.

A **standard of proof** assigns each record a set of warranted findings. On a fixed binary issue use menu $\mathcal X=\lbrace+,-,?\rbrace$ for affirm, deny and leave open. Specify when $+$ or $-$ is warranted, and return $\lbrace?\rbrace$ if neither is. Two examples on realized records are

| Standard | Affirm | Deny |
|---|---|---|
| Certainty | $K(i)\subseteq q$ | $K(i)\cap q=\varnothing$ |
| Threshold | $\mu_i(q)\ge\tau$ | $\mu_i(\Omega\setminus q)\ge\tau$ |

For the second take a probability distribution $\mu_i$ on finite $K(i)$ and $1/2<\tau\le1$. Let $D_q(i)$ denote the resulting set. The hypothesis that this standard fully governs findings is $C_\ell(s,a,\mathcal X)=D_q(v_a(s))$ for the designated issue. It makes a prediction about permission only. A finding is the answer label $x$ of an issued event. Its settlement can be represented by the corresponding answer token in force.

**Burden of persuasion.** In a binary dispute the rule for awarding relief can be a separate map on findings. Awarding only on $+$ puts the risk of an open finding on the applicant. Awarding unless the finding is $-$ puts it on the opponent. On a given set of possible findings these rules differ exactly when $?$ is possible. Hiding the finding can therefore identify denial for failure of proof with denial based on proof of the contrary. An answer outside the issue's scope is a [different status](support.md#when-is-absence-established).

Call an affirmative finding **false** if $w(s)\notin q$ and **unwarranted** if $+\notin D_q(i)$. Reverse truth for denial. Leaving open asserts neither proposition. At threshold $3/4$, a record giving $q$ probability $4/5$ can warrant a false affirmation. A true affirmation can be unwarranted at $1/5$. Either can settle a matter if the institutional system gives the event that power.

**Distinctions.** On finite supports with positive mass at every possible fact, threshold one equals certainty on all issues. Conversely a zero-mass possible fact separates them by taking its complement. For $\tau<1$, an affirmative threshold finding is guaranteed true on every represented situation exactly when the selected issues with mass at least $\tau$ all contain $K(i)$. If every subset is an issue, this amounts to $\min_{\omega\in K(i)}\mu_i(\omega)>1-\tau$. Omit the least likely fact to see necessity. Any proper subset omits at least that much mass.

**Accuracy versus resolution.** A judge constrained to the record can always answer correctly without leaving the issue open iff every $K(i)$ lies on one side of $q$. If it straddles $q$, every categorical answer is false somewhere with that record. Otherwise answer on the common side. This is the [dependence test](constructions.md#1-dependence-on-a-view). Changing a proof threshold alone cannot repair missing distinctions. A further [investigation](inquiry.md#what-can-a-search-establish) can change the available record.

## Precedent as a constraint on later guidance

Fix a menu $\mathcal X$ of later dispositions and hold the past and its effects fixed. For a later situation $s$, let $P(s)$ list the earlier cases in its history whose rulings settled the issue, come from a designated court, and match $s$ on a fixed case description $h$. Specify the court set and $h$ independently. Associate to each such case a set $A_p\subseteq \mathcal X$ of dispositions consistent with its holding. The narrow outcome model uses just the earlier disposition. A model of reasons needs additional data whenever equal outcomes can constrain later cases differently.

Set $H(s)=\bigcap_{p\in P(s)} A_p$, taking $\mathcal X$ for an empty intersection. Binding precedent requires $C_\ell(s,a,\mathcal X)\subseteq H(s)$. Refining $h$ to match on more features can only discard matches, so the restriction on guidance weakens. Different holdings with the same intersections on every later case are interchangeable for this test.

## Prediction and its relation to law

On a finite sample of past cases with the same menu, let $\pi_i(x)$ be the fraction of recorded decisions with disposition $x$ among cases with view $i$. Restrict to sampled views. This is an empirical prediction model. A theory identifying permissible outcomes with the support of the forecast asserts $C_\ell(s,a,\mathcal X)=\lbrace x\mid\pi_i(x)>0\rbrace$. It cannot represent a permitted outcome absent from the sample.

Now leave guidance otherwise unrestricted. A weaker bridge requires only that every predicted outcome be permissible. Together with binding precedent and dependence on the record it admits **exactly** the guidance sets satisfying

$$
\operatorname{supp}\pi_i\ \subseteq\ C_\ell(s,a,\mathcal X)
\subseteq\ \bigcap_{t:v_a(t)=i}H(t),\qquad i=v_a(s).
$$

Choose a single set between these bounds per record. This proves sufficiency as well as necessity. Two forecasts with identical support can give different probabilities. Conversely an accurate forecast of a known departure from precedent defeats this bridge while leaving the predictive and normative accounts separately consistent.
