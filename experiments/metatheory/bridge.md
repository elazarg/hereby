# From an admitted record to discharge

Here is one family of cases expressed in the objects of [Part A](kinds.md) and [Part B](composition.md). An official rules on several claims. One account takes the ruling to record an answer about pre-existing obligations. Another lets it determine what must now be performed. Which of these differences can a person detect through later releases and performance?

## A case in a normative system

For each account take an [admissible reading and system](readings.md#interpretation-across-documents-and-systems) $(r,k)\in\Gamma$. Compare two systems at a common reading, initial stock, record and recognized occurrence. Their successor stocks may differ. Use $\omega=(s,r,B)$ as the situation at the hearing. The judge sees the admitted record $B$ with the reading fixed. Suppress the index $k$. Let $D\subseteq N$ be finitely many identified claims, with terms, unit demands $w_c$ and the same identifiers across the comparisons. The live claims at any situation $u$ are $F(u)=V(u)\cap D$.

**Record to warrant.** All issues are in scope. The issue $q_c$ asks whether $c\in F(\omega)$ immediately before the ruling. Apply the reading’s [signed grounds](support.md#from-items-to-opposing-grounds) and the [single-sign policy](support.md#from-support-to-warrant) independently on each issue. Its answer set $D_{q_c}(B)$ contains the surviving sign if unique and the open answer $?$ otherwise. Thus, on the menu $\mathcal X=\lbrace +,-,?\rbrace^D$ of joint findings, set

$$
\widehat F(B)=\lbrace c\in D\mid +\in P_{q_c}(B)\rbrace,\qquad
C(\omega,a,\mathcal X)=\prod_{c\in D}D_{q_c}(B).
$$

The first set collects claims with positive support before resolving conflict. The second gives the judge's warranted acts. An opposing ground may defeat a supported claim. Neither expression assumes that the record is true.

**Ruling to force.** Let $e_x$ be issuance of the actual answer vector $x\in\mathcal X$, possibly unwarranted. Give each claim and answer pair a distinct token $n_{c,x_c}$ outside $D$. Let $O$ be exactly the set of these tokens for this docket, $O_x=\lbrace n_{c,x_c}\mid c\in D\rbrace$, and $A(x)=\lbrace c\in D\mid x_c=+\rbrace$. For each recognized successor $t\in T(\omega,e_x)$ put

$$
V(t)=\bigl(V(\omega)\setminus(O\cup D)\bigr)\cup O_x\cup F(t).
$$

Choose one of two rules for the last term.

| Effect of the ruling | $F(t)$ |
|---|---|
| Declaratory | $F(\omega)$ |
| Constitutive, with relief only on affirmation | $A(x)$ |

The second replaces the entire docket, including removing any earlier claim left open. This is a substantive assumption. Both rules [settle the issued answers](institutions.md#finality-and-fallibility) whenever the recognized successor set is nonempty. For $?$ this settles that the finding was left open. Every unrecognized successor preserves force. The rules give identical force on a recognized occurrence iff $F(\omega)=A(x)$.

**Force to performance.** At $t$ match delivered units to $F(t)$ by the [eligibility and credit rule](performance.md#which-claims-can-be-covered). Given an allowed actual allocation $M$, put $Z(M)=\lbrace c\in F(t)\mid h_c(M)=0\rbrace$. Full compliance requires $Z(M)=F(t)$ and an allowed allocation. Let a recognized performance take force to $V(t)\setminus Z(M)$, including for partial performance. Thus removing a discharged claim preserves the answer that settled the dispute. Review of a ruling and performance of an award have different effects.

**Realization as a [kind](kinds.md#normative-systems-generated-from-force).** Take a tree with a hearing, an optional sequence of releases and one delivery. Fix the initial stock and the institutional [gate](law.md#a-public-institution) for rulings, with separate recognition rules for releases and delivery. These updates and inertia determine force down the tree. For the judge take warranted vectors as permissible and for the debtor take fully compliant performances. In each role rank passing acts above failing acts, tie within each class, and intersect the passing acts with each menu. Supply the record and matching facts as inputs. This defines the comparison, guidance and recognition rules, even if the judge issues a forbidden answer.

**When can the middle steps be omitted?** With only positive grounds, a warranted finding and a recognized constitutive ruling, $F(t)=\widehat F(B)$. This realizes the [two-statement table](composition.md#one-example-across-the-models) as live claims. Dropping any hypothesis can break the equality. A superior opposing ground can defeat support. A judge can deny a supported claim in error. An unrecognized award cannot create an initially absent claim, and a declaratory award leaves the same gap. Under the declaratory rule a warranted finding can also be false about a live obligation.

## Which differences in force can later conduct reveal?

Fix the same finite set $\Lambda$ of available release acts in both accounts. Every subset $W\subseteq\Lambda$ can be exercised before delivery. Each claim $c$ has a release profile $\lambda(c)\subseteq\Lambda$. A recognized act $e$ removes exactly the live claims with $e\in\lambda(c)$. All these acts count, commute and change nothing else. Start with no earlier credits. Allow any number of units, each eligible for every remaining claim, with exclusive credit and assignment after the releases.

Observe only whether a given number of units suffices, for every number and every $W$. This gives the least sufficient number for a stock $F$ of live claims,

$$
n_F(W)=\sum_{c\in F:\ \lambda(c)\cap W=\varnothing} w_c .
$$

**Theorem.** The two accounts agree on all these tests iff they give the same total demand for each release profile, including the empty profile.

Write $m_F(L)=\sum_{c\in F:\ \lambda(c)=L}w_c$. Then

$$
n_F(\Lambda\setminus S)=\sum_{L\subseteq S}m_F(L).
$$

Recover $m_F(\varnothing)$ first, then subtract the contributions of proper subsets in increasing order of size. The formula also proves sufficiency. This is the same inversion used for [withdrawals of evidence](performance.md#what-can-be-recovered-from-withdrawals). Here release acts exercise powers and the remaining demand is measured directly.

In particular the declaratory and constitutive rules agree on every such question after verdict $x$ iff $m_{F(\omega)}=m_{A(x)}$. For unit claims ($w_c=1$) and arbitrary initial subsets of $D$, the tests identify the live set exactly iff the profiles are pairwise distinct. Distinct profiles recover each membership bit. Two claims sharing a profile give indistinguishable singleton stocks. With no release acts the tests recover only total demand.

**Example.** Suppose $c$ alone is live before the hearing but the judge affirms only $d$, an equal one-unit claim. Both accounts record the same ruling and require one unit. A release available only for $c$ leaves zero units required under the declaratory rule and one under the constitutive rule. With only a common release, no test above separates them. Asking which claim a matching delivery would discharge can still do so.

If authority to release varies with the history, or a unit can cover two claims, the premises of this test change. The [case comparison](composition.md) states how to specify another family of observations.

## Which evidence supports a claim that this person can release?

Combine the two experiments. Begin each comparison with a fresh hearing. Let each claim have nonempty [alternative grounds](performance.md#what-can-be-recovered-from-withdrawals) $G_c\subseteq I$, each sufficient alone. Assume the warranted, positive-only constitutive model above. Observe the least number $n(B,W)$ of units needed after admitting $B$ and then exercising $W$. Vary both subsets freely.

**Joint recovery.** The answers determine exactly the total demand $m(A,L)$ of claims with $(G_c,\lambda(c))=(A,L)$ for every pair. Indeed

$$
n(I,\Lambda\setminus S)-n(I\setminus Q,\Lambda\setminus S)
=\sum_{A\subseteq Q,\ L\subseteq S} m(A,L).
$$

A claim contributes to the difference exactly when removing $Q$ cuts every ground and the releases leave the claim intact. Subtract the contributions of smaller pairs in increasing order of the sum of their sizes. Conversely a pair contributes its demand to $n(B,W)$ exactly when $A\cap B\ne\varnothing$ and $L\cap W=\varnothing$.

Separate tests need not suffice. Let $i$ and $j$ each support a different one-unit claim. An act $e$ releases just one. Swap which claim it releases. With both statements admitted all release tests agree, and with no releases all withdrawal tests agree. Admit only $i$ and then exercise $e$. One system now requires a unit and the other none.
