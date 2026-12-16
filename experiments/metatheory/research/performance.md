# Which commitment did the performance discharge?

Fix a situation $s$ and a reading $r$. Let $D\subseteq N$ be a finite set of claim tokens among the standards. Each $c\in D$ carries terms

$$
\tau(c)=(a_c,b_c,z_c,w_c,\delta_c)
$$

requiring debtor $a_c$ to deliver $w_c\ge 1$ integer units of kind $z_c$ to creditor $b_c$ by date $\delta_c$. The [directed duty](roles.md#who-stands-in-what-relation) and the claim describe the same token from opposite sides. Two tokens may have identical terms.

Write $F=V(s)\cap D$ for the live claims and $\widehat F(B)$ for the claims supported by an admitted record $B$. An edit of the record can change support alone. A [release](institutions.md#exact-updates) can change force alone. Using a finding to bring a supported claim into force requires a separate rule of change.

## Which claims can be covered?

Let $J$ be finitely many identified delivery units. Put $(u,c)\in E\subseteq J\times F$ when unit $u$ matches the parties and kind of $c$ and arrives by $\delta_c$. Other timing or substitution policies change $E$. An allocation $M\subseteq E$ credits units to claims. Define the outstanding quantity

$$
h_c(M)=\max(0,w_c-|M^{-1}(c)|).
$$

**Shared credit** allows any $M\subseteq E$. **Exclusive credit** requires $|M(u)|\le 1$ for each $u$. A proposed delivery with its allocation complies fully iff the allocation is allowed and every $h_c(M)$ vanishes.

**Actual credit.** For a submitted assignment $P\subseteq J\times D$, one policy uses $M=P\cap E$. Another keeps only pairs $(u,c)\in P\cap E$ with $P(u)=\lbrace c\rbrace$. One unit assigned to two eligible one-unit orders satisfies both under the first rule and neither under the second. Assigning it to either order alone satisfies exactly one.

**Discharge.** The satisfied claims are $Z(M)=\lbrace c\in F\mid h_c(M)=0\rbrace$. For a recognized performance event $s\xrightarrow e t$ with actual allocation $M$, one settlement rule removes exactly those tokens by setting

$$
V(t)=V(s)\setminus Z(M).
$$

An unrecognized event leaves force unchanged by [inertia](kinds.md#normative-systems-generated-from-force). Separate ruling tokens survive either way. For successive settlements use cumulative credits on the live claims and retain earlier assignments to prevent reuse of a unit under exclusive credit.

**Possible credit.** Suppose the allocation may be chosen with $F,E$ known. Shared credit suffices iff $|E^{-1}(c)|\ge w_c$ for every $c$. Under exclusive credit the minimum total shortfall is

$$
\min_M\sum_{c\in F}h_c(M)=
\max_{H\subseteq F}\left(\sum_{c\in H} w_c-\left|\bigcup_{c\in H} E^{-1}(c)\right|\right).
$$

At most one demand unit in $H$ can be covered per eligible delivery unit, so the shortfall is at least the displayed deficit for every $H$. The maximum $k$ is nonnegative by the empty subset. Add $k$ units eligible everywhere and give each claim $w_c$ slots. Any nonempty set of slots has enough neighbors by the inequality for the claims it touches. [Hall's theorem](organizations.md#filling-the-offices) supplies distinct units. Removing the added units leaves at most $k$ slots uncovered.

Choosing $M$ before the reading is known can require [one allocation that works across readings](readings.md#one-reading-or-several). Submitting a common $P$ for later assessment can allow different $M$ as eligibility varies.

## What can be recovered from withdrawals?

Take a finite set $I$ of statement tokens. For each claim let $G_c\subseteq I$ be its alternative, individually sufficient grounds. At a retained record $B\subseteq I$ use the [positive support](support.md#what-do-withdrawals-reveal) rule

$$
\widehat F(B)=\lbrace c\in D\mid B\cap G_c\ne\varnothing\rbrace .
$$

This is [additive transmission](force.md#fixed-stocks-and-additivity) from statements to claims. Only claims with $G_c\ne\varnothing$ can be detected. Apply the coverage test hypothetically to $\widehat F(B)$ in place of $F$, keeping the actual stock fixed. Suppose all units qualify for all supported claims and credit is exclusive. Ask for every integer $k\ge 0$ whether $k$ units could cover the supported claims. The smallest sufficient $k$ is $n(B)=\sum_{c\in\widehat F(B)}w_c$. It need not add across disjoint records because two statements can reach the same claim.

**Recovery theorem.** Allow arbitrary withdrawals of up to $t$ statements from $I$. The answers determine exactly the total $n(I)$ and the demand $m(A)$ carried by each nonempty ground set $A$ of size at most $t$, where $m(A)=\sum_{c:G_c=A}w_c$.

Indeed the demand lost by withdrawing $W$ is

$$
n(I)-n(I\setminus W)=\sum_{\varnothing\ne A\subseteq W}m(A).
$$

Subtract the terms on proper subsets to recover $m(W)$ for nonempty $W$ in increasing order of size. Conversely these numbers and $n(I)$ give every allowed answer. All larger ground sets contribute only through their combined demand.

**Representation.** For a proposed full table of nonnegative integer counts, some finite claim family realizes it iff $n(\varnothing)=0$ and all the recovered coefficients are nonnegative. Take $m(A)$ unit claims supported by the alternatives in $A$. The identity at $W=I$ ensures the reconstructed total is right, and the other identities give every entry.

**Sharp budget.** For nonempty $I$ and unit claims, $t=|I|-1$ suffices to recover the multiset of nonempty $G_c$ up to renaming the claims. Only $m(I)$ remains to be inferred from the total. For smaller $t$, a single claim with any $t+1$ alternative grounds survives every permitted withdrawal, and at least two such ground sets are possible.

With variable demands, two identical one-unit claims and a single two-unit claim can coincide on every test. With unrestricted shared credit and unit claims, all tests together reveal only $\bigcup_c G_c$.

**Joint grounds break recovery.** Let the statements be $i,j$. One unit claim per statement gives the same counts at all four records as one unit claim supported by either statement and a second requiring both. Exactly one statement retained supports one claim in both models. Determining which claim survived requires more information.

## When does timing matter?

For one account and a fixed sequence $x$ of integer outflows, receipts count negatively. Forbid borrowing. Write $n_x$ for net outflow and $p_x$ for the largest prefix sum, including the empty prefix. Feasibility with starting balance $b\ge 0$ means $p_x\le b$. At a handoff, concatenation gives

$$
n_{xy}=n_x+n_y,\qquad p_{xy}=\max(p_x,n_x+p_y).
$$

**The pair $(p_x,n_x)$ is the smallest summary for feasibility at every starting balance and after every continuation.** The formula proves sufficiency. The empty continuation identifies $p_x$. With equal peak $p$ and net outflows $n<n'$, start with $p$ and append a single expense $p-n$. Only the smaller net outflow allows it. With five credits a depositor can pay a fee of three if a deposit of four is refunded first. Reversing the order prevents payment. The sequences $(4,-4,3)$ and $(4,3,-4)$ have peaks $4$ and $7$.

**Simultaneous transfers.** With several accounts, one batch policy tests each sender against opening funds. For proposed nonnegative transfers $x_{ab}$, set $y_{ab}=x_{ab}$ if $\sum_b x_{ab}\le b_a$ and zero out that sender's transfers otherwise. Closing balances $`b'_a=b_a-\sum_b y_{ab}+\sum_b y_{ba}`$ are nonnegative and conserve the total by cancellation. A recipient starting empty cannot pass on a unit received in the same batch. Two successive batches can allow it.

## Does default leave a duty in force?

Suppose the live claims share a deadline. Take the final allocation $M$ and a stipulated set $Q\subseteq F$ excused from default. At a recognized deadline event $s\xrightarrow e t$, record the defaults

$$
\Delta(M)=(F\setminus Q)\setminus Z(M).
$$

Hold $F,Q$ fixed. For a nonempty family $\mathcal M$ of possible final allocations, [coverage](support.md#when-is-absence-established) establishes default of $c\in F\setminus Q$ exactly when $\min_{M\in\mathcal M}h_c(M)>0$. With one unit allocated exclusively to either of two unexcused unit claims, some default is certain yet neither claim is certain to be in default.

In two remedy models all original claims expire at that event, including any excused but unsatisfied claims. For each default $c$ fix fresh, distinct compensation and cure tokens $d_c,f_c$ due later. Set

$$
V(t)=(V(s)\setminus F)\cup\bigcup_{c\in\Delta(M)}R_c.
$$

Substitution uses $R_c=\lbrace d_c\rbrace$. Cumulative relief uses $R_c=\lbrace d_c,f_c\rbrace$. Both preserve the same breach history. For one default with each new token demanding one eligible unit, a single unit afterward covers only the substitution policy under exclusive credit. Shared credit can erase even this difference in feasibility while the claims remain distinct.
