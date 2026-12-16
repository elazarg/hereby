# What can a document do?

Separate an **instrument** $d\in D$, a **version** $v\in L$, a **copy** $c\in C_0$, and an **event** $e\in E$ such as issuing, filing, serving or relying on it. Use maps

$$
C_0\xrightarrow{\ \lambda\ }L\xrightarrow{\ \delta\ }D,\qquad
L\xrightarrow{\ \tau\ }\text{Texts},\qquad
\mathrm{current}_s:D\rightharpoonup L .
$$

Require $\delta(\mathrm{current}_s(d))=d$ where defined. This single-current-version model suffices for amendment and withdrawal. Two instruments can share wording. A surviving copy can be accurate and obsolete. A version can be issued twice. The distinctions draw on [Akoma Ntoso’s document identities](https://docs.oasis-open.org/legaldocml/akn-nc/v1.0/csprd01/akn-nc-v1.0-csprd01.pdf#page=10) and [Smith on document acts](https://researchconnect.buffalo.edu/en/publications/document-acts/).

## Independent functions

Let $s$ include a history. A single version can have several of these functions.

| Function | Mathematical contribution |
|---|---|
| Expression | A [reading](readings.md#interpretation-across-documents-and-systems) $r$ supplies a meaning $\iota_r(s,v)$, for example a proposition, standard, assignment or plan. |
| Attestation | A provenance claim $(i,v)$ is correct iff a matching execution event by $i$ occurs in the history. An attester asserts that proposition. Crediting it to a principal uses [agency](roles.md#who-acts-for-whom). |
| Evidence | Admit $(c,q)$ to the record for issue $q$. The [fact finder](adjudication.md) tests what follows from the record. |
| Notice | Delivery adds $v$ to the recipient’s inbox. Receipt, access, and learning $q$ are distinct observations. |
| Constitutive instrument | An effective issue or filing implements the [assignment](institutions.md#exact-updates) carried by $v$ on specified positions. Execution can be required from a set of parties jointly. |
| Register or archive | A register has a current entry $z_s(j)$ for key $j$. An append-only archive has a sequence $l_s$ with $l_s$ a prefix of $l_t$ on every edge. A custodian preserves that invariant. |
| Credential | Exercise of a specified power requires presentation of a copy satisfying a stated identity or control condition. |

For example, on views $v_a$ and facts $w:S\to\Omega$, learning $q$ along $s\to t$ requires that the set of facts compatible with $v_a(s)$ meet $\Omega\setminus q$ and that the set compatible with $v_a(t)$ lie inside $q$. A duplicate delivery may teach nothing. Authentic execution and false assertions coexist whenever the signer states $q$ at a history with $w(s)\notin q$. An authentic but unauthorized act also need have no institutional effect.

**Which identity matters?** A role whose result on copies is $f:C_0\to Y$ can use just the text iff $f$ is constant on fibers of $\tau\circ\lambda$. Apply the [dependence test](constructions.md#1-dependence-on-a-view) at fixed context to each observation. Two separately issued promises with identical words can create two releasable claims, while two copies of one promise create one. Index duties by issuing occurrence to count these. Identifying them by text would make a release of just one unrepresentable.

## Which meaning does the instrument carry?

Fix version $v$ and a finite sample $Q$ of questions, each with given facts, admitted record and positive weight. In this deterministic example each candidate $r$ induces $h_v(r)\in\prod_{q\in Q}Y_q$, the answers obtained by applying its meaning to that sample. For a finite nonempty menu of readings take $A_{\mathcal R}$ to be the minimizers of a chosen score.

- Textual fit counts weighted disagreements with independently supplied public usage on the sample. Choosing usage at issuance or at application gives two temporal variants.
- Intentional fit counts disagreements with the issuer’s recorded intended answers. A collective issuer may need an [aggregation model](organizations.md#from-a-profile-to-a-single-act).
- Purposive assessment sums expected losses from the answers under a specified objective and consequence model.

These are finite comparisons motivated by [theories of legal interpretation](https://plato.stanford.edu/entries/legal-interpretation/). For several instruments intersect their sets of acceptable readings in the common domain $\mathcal R$. Combine with [system fit](law.md#interpretation-as-selection-among-entire-systems) through the [same relation](readings.md#interpretation-across-documents-and-systems) $\Gamma$.

**When does priority matter?** For any two scores, choosing the best by the first and breaking ties by the second agrees with the reverse order on a given menu iff the two sets of minimizers intersect. If they intersect, both orders select exactly the intersection. Otherwise the selections lie in disjoint sets. Thus the orders agree on every menu iff no pair of readings is ranked strictly in opposite ways. Necessity uses the pair. For sufficiency, among the first score’s minimizers take one best on the second. Any strictly better second score would have to be strictly worse on the first. Ties on one criterion can still make the criteria used alone disagree.

## Does the entry report or create the position?

Fix possible upstream determinations $x\in X$ and a recording process with possible entries $z\in K(x)\subseteq X$. Observe the pair (entry, position). Two theories give

$$
E(x)=\lbrace(z,x)\mid z\in K(x)\rbrace,\qquad
P(x)=\lbrace(z,z)\mid z\in K(x)\rbrace.
$$

In $E$ the entry is evidence. In $P$ the entry constitutes the position. **The theories agree on all pairs iff $K(x)\subseteq\lbrace x\rbrace$ for every $x$.** Compare second coordinates. When only entries are visible they always agree. Allow an erroneous entry or an independent correction to distinguish them. A mixed institution can use $P$ for priority and $E$ for the underlying transaction, on two separate coordinates.

## Copies and exclusive power

Fix a nonempty set of copies of one version at a situation. Give each copy a holder $h(c)$ and let $P$ be the parties able to exercise one particular power. Consider three demands.

1. Every holder qualifies by possession alone, so $\operatorname{im}h\subseteq P$.
2. At most one party qualifies, so $|P|\le1$.
3. Two holders may simultaneously possess copies.

No model realizes all three at such a situation. In fact the first two are jointly feasible iff $h$ is constant. To allow copying, one alternative is a distinguished active copy $c_s$ and $P=\lbrace h(c_s)\rbrace$. Another sets $P$ by a register independently of possession. These agree exactly while the recorded party holds the active copy. This isolates a reason to distinguish copying information from transferring control, a distinction also used in [UNCITRAL’s model of transferable records](https://uncitral.un.org/sites/uncitral.un.org/files/media-documents/uncitral/en/mletr_ebook_e.pdf#page=18).
