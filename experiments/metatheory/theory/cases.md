# 2. From an admitted record to discharge

Two statements promise the same delivery. They might repeat one undertaking or create two claims. If the record proves a claim, was it already live? If one delivery occurs, which obligations end? We compare accounts by holding fixed the facts, identities and actual acts while varying one rule at a time.

## What is held fixed?

Let $\Gamma\subseteq\mathcal R\times\mathcal K$ give the readings $r$ compatible with each [system](systems.md) $k$. A reading gives an instrument's answers on the cases it addresses. A system may impose additional requirements across instruments or cases. Tests of wording or purpose restrict the readings, and tests of institutional or moral fit restrict the systems. Retain the pairs passing both before forgetting either coordinate. Agreement on the instruction to deliver today may coexist with disagreement on who can release it tomorrow.

Fix a pair $(r,k)\in\Gamma$. A scenario $\omega=(s,r,B)$ can serve as the situation at a hearing. Here $s$ supplies facts and $B\subseteq I$ is the complete record admitted from a finite set of identified items. An item of evidence is a potential input to the judge's assessment of an issue. The judge observes $B$. A complete record may be inaccurate. An incomplete description of the hearing leaves several scenarios possible. A shared reading must stay fixed across questions about that reading.

Let $D\subseteq N$ be the finite set of claims at issue. A claim is an identified duty viewed from the creditor's side. Give each $c\in D$ a debtor, creditor, performance type, demand $w_c$ in positive integer units and a deadline. Two claims may agree in all these terms. The live claims at situation $u$ are $F(u)=V(u)\cap D$.

## Support and warrant

For each $c$ let $q_c$ ask whether $c\in F(\omega)$ immediately before the ruling. All issues here are in scope. Each has finitely many grounds. A ground has a sign $+$ or $-$ and becomes active when all its required items are in $B$. Write $P_q(B)$ for the signs of the active grounds on issue $q$.

One resolution policy retains the maximal active grounds under a strict partial priority order. Define $D_q(B)$ as the singleton consisting of the surviving sign if unique, or the singleton containing $?$ if both or neither survive. The judge's menu is $\mathcal X=\lbrace +,-,?\rbrace^D$. With independent findings,

$$
\widehat F(B)=\lbrace c\in D\mid +\in P_{q_c}(B)\rbrace,\qquad
C(\omega,a,\mathcal X)=\prod_{c\in D}D_{q_c}(B).
$$

The first set records positive support. The second gives warranted actions. Truth is evaluated on $F(\omega)$. An opposing ground can defeat a supported claim, and a warranted answer may be false.

**Why keep grounds?** Compare silence with two opposing grounds with neither prioritized that both require the same item. Warrant is $?$ on every record in both systems. With identical rules for value, recognition and actual effects, all four observations can agree even after any withdrawal. Yet the raw signs differ when the item is present.

Given the warranted answer, **one more bit per issue and record suffices to recover raw signs** under this policy. Record whether both signs were active. If so, the raw pair is known. Otherwise, any nonempty finite active family has a maximal member, so the answer recovers its unique sign, and $?$ implies silence. The example proves the bit can be necessary. It does not recover the individual grounds. The scope assumption matters. If out-of-scope issues carry no raw assessment and $?$ can also mean lack of jurisdiction, that answer can hide three states, namely lack of jurisdiction, silence and unresolved conflict. Recovering scope and raw signs then takes two extra bits in the worst case. Record scope and whether both signs were active in scope.

## What the ruling changes

Let $e_x$ be issuance of the actual answer vector $x\in\mathcal X$, possibly unwarranted. Give each claim and answer pair a distinct token $n_{c,x_c}$ outside $D$. Let $O$ be exactly the set of these tokens for this docket, $O_x=\lbrace n_{c,x_c}\mid c\in D\rbrace$, and $A(x)=\lbrace c\in D\mid x_c=+\rbrace$. For each recognized successor $t\in T(\omega,e_x)$ put

$$
V(t)=\bigl(V(\omega)\setminus(O\cup D)\bigr)\cup O_x\cup F(t).
$$

Choose one of two rules for the last term.

| Effect of the ruling | $F(t)$ |
|---|---|
| Declaratory | $F(\omega)$ |
| Constitutive, with relief only on affirmation | $A(x)$ |

The second replaces the entire docket, including removing any earlier claim left open. This is a substantive assumption. Both rules [settle the issued answers](../research/institutions.md#finality-and-fallibility) whenever the recognized successor set is nonempty. For $?$ this settles that the finding was left open. Every unrecognized successor preserves force. The rules give identical force on a recognized occurrence iff $F(\omega)=A(x)$.

Thus a ruling can settle a finding and still be unwarranted. Finality would further require the settlement to survive every recognized review path.

## What performance changes

Let $J$ be a finite set of delivery units and $M\subseteq J\times F(t)$ the actual credits. Each credited unit must match the specified parties, type and timing. Exclusive credit lets each unit count toward at most one claim. Shared credit permits more than one. Write

```math
h_c(M)=\max(0,w_c-\#\lbrace j\mid (j,c)\in M\rbrace),\qquad
Z(M)=\lbrace c\in F(t)\mid h_c(M)=0\rbrace .
```

Full compliance requires an allowed allocation and $Z(M)=F(t)$. A recognized performance with allowed allocation $M$ removes exactly $Z(M)$ from force. This leaves the ruling tokens intact, even after all awarded claims have been discharged. Use cumulative credits if performance occurs in stages.

**One realization as a kind.** Take a tree with a hearing, possible releases as in the [next chapter](recovery.md), then one delivery before the deadline. Fix the initial stock, recognition of rulings, the record and the matching facts. Use one debtor for the docket. Recognize deliveries exactly when their credits are allowed. Inertia handles unrecognized occurrences. With one of the two effects chosen for rulings, these conditions fix force along the tree. For the judge require warrant and for the debtor full compliance. Treat releases by the designated holders and all remaining acts as permissible. In each role rank passing acts above failing acts, tie within each class and intersect the menu with the passing acts.

## Which answers can be combined?

Suppose only positive grounds are available. A warranted, recognized constitutive ruling gives $F(t)=\widehat F(B)$. Compare the following two readings with this rule. Every supported claim requires one unit.

| Reading | Only statement $i$ admitted | Both $i,j$ admitted |
|---|---|---|
| $i,j$ support the same claim $c$ | $c$ | $c$ |
| $i$ supports $d$, $j$ supports $c$ | $d$ | $c,d$ |

Suppose the possible scenarios are the first reading with both statements and the second with only $i$. One unit with exclusive credit suffices in each. Storing possible readings and possible records separately also admits the second reading with both statements, changing that guarantee. Even given the correct joint possibilities, no advance assignment of the unit works in both. An actor who sees admission of $j$ in time can assign it to $c$ if $j$ is present and $d$ otherwise.

In general let $L(\omega)$ be the acceptable responses and $v$ the actor's view on a finite nonempty scenario set $\Omega$. There exists a policy that works throughout iff

$$
\bigcap_{\omega:\ v(\omega)=z} L(\omega)\ne\varnothing
\quad\text{for each }z\in v[\Omega].
$$

Necessity follows because a policy chooses once per view. For sufficiency choose one response from each intersection. That quantifier order distinguishes having enough resources from knowing how to use them.

The [next chapter](recovery.md) reverses the question. Assume performance requirements are observable. Which claims and powers can explain them?
