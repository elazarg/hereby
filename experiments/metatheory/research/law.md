# Which systems count as law?

An answer has to specify what facts can distinguish an office from a club. If their frames and maps agree up to renaming, every isomorphism-invariant test gives the same answer. Calling one standpoint $\ell$ cannot break that symmetry. The [family of normative systems](kinds.md#normative-systems-generated-from-force) includes several candidates for law. This note first studies one institution with authorized officials. [Commands](authority.md#a-command-model) and [plans](plans.md#adoption-and-revision) give alternatives with different inputs. They can admit several legal systems, or none.

## A public institution

Fix a nonempty population $A_0$, offices $O$ with [occupants](roles.md#who-acts-for-whom) $h_s(o)$, and an externally specified jurisdiction $J_o(s,M)\subseteq A_0$ for each $o\in O$ and possible voluntary membership list $M\subseteq A_0$. Require $\bigcup_{o\in O}J_o(s,M)=A_0$ for every $s,M$. This candidate test of public authority excludes a club that loses jurisdiction over anyone who resigns. It is a substantive choice. Without data on jurisdiction that distinction is unavailable.

Choose two disjoint classes of official events, enactments and rulings. Each lists an issuer $i$, office $o$, subjects and a set $D_e\subseteq N$ of alternative grants of competence. Count an event as within jurisdiction when $i\in h_s(o)$ and its subjects belong to $J_o(s,M)$ for the current membership list. Here is one deliberately strong institutional model $\mathsf{Inst}$.

1. For each official event, $T_\ell(s,e)=U(s,e)$ if it is within jurisdiction and $V_\ell(s)\cap D_e\ne\varnothing$. Otherwise $T_\ell(s,e)=\varnothing$. Take $T_\ell$ empty for other events in this model.
2. Some effective enactment changes force, and some ruling is effective. Every effective ruling [settles its issue](institutions.md#finality-and-fallibility). An incorrect ruling can still settle it.
3. Rank by [violations](violations.md) of the live standards and take maximal guidance. This fixes $R_\ell,C_\ell$ given $V_\ell$. The same institutional comparison can instead use full compliance throughout.

All clauses, including [inertia](kinds.md#one-frame-four-observations), hold simultaneously. A frame giving an unauthorized edge a forced change of law has no model under these assumptions. This matters when combining accounts. A private filing that directly creates a duty to answer, as in the [standing model](roles.md#who-stands-in-what-relation), is incompatible with clause 1 if the filing is outside both classes of official event. To admit such powers one can apply clause 1 to official acts alone and give filings their own recognition condition.

### What this excludes

Without compulsory coverage, an effective ruling and an enactment changing force, this particular test fails. If legal custom changes force just because practice or acceptance changes, such a change on an unofficial edge violates clause 1 and inertia. A static custom or one adopted by an authorized act need not conflict. The social test below fixes the founding basis. It gives later drift in official acceptance no independent power.

### Two tests for legal custom

Use the [practice and attitude samples](practice.md#practice-and-attitude-as-one-construction). Fix the population, samples and thresholds independently of proposed force. Write $P$ for the practiced standards. Two choices of $J$ give different accounts.

- **Public application.** Require the coverage condition above. For each standard take a finite nonempty sample of decisions by occupants acting within jurisdiction at the time. Put $n\in J_{\rm pub}$ iff the fraction citing $n$ as a ground reaches the specified threshold. This borrows the public offices from $\mathsf{Inst}$ without requiring an enactment. A club with jurisdiction over members alone cannot supply these offices by calling its rules law.
- **Acceptance as law.** Take the legally relevant community as primitive. Put $n\in J_{\rm legal}$ iff the specified fraction of that community's respondents treat $n$ as legally required or permitted, as appropriate. This account needs no common office. It leaves the community's legal status unexplained. Allowing arbitrary groups would admit the self-describing club.

In either case set $V=P\cap J$, rank by violations, require full compliance and recognize changes of $(P,J)$, supplying both endpoint observations. This satisfies inertia. With practice held fixed, the two force maps agree iff the tests agree on every practiced standard. Either test can pass alone. Requiring **both tests for admission** gives $P\cap J_{\rm pub}\cap J_{\rm legal}$. Conjoining the two exact force equations instead gives no solution at any disagreement on a practiced standard.

### Mixed sources

A **mixed** alternative takes disjoint stocks of official and customary tokens, runs the two force and recognition tests on their respective stocks, unions the two forces and recognition relations, then computes value and guidance once on the union. Inertia holds since an edge ignored by both preserves both stocks. Grants drawn from the official stock keep this construction independent. Letting a custom confer official competence instead couples the two tests. The original $\mathsf{Inst}$ applied to the union would still forbid independent customary change.

## Two answers about authority

Label each event by $H_e\subseteq N\times N$. A pair $(n,n')\in H_e$ records that $n$ authorizes production of $n'$ through that event. For a candidate $T$, define a relation $D_T$ on situation–standard pairs.

- On a recognized edge $s\xrightarrow e t$, put $(s,n)\to(t,n')$ for every $(n,n')\in H_e$. Use identity pairs for transmission of existing standards.
- On an unrecognized underlying edge, connect $(s,n)$ and $(t,n)$ in both directions for every $n$. This enforces inertia.

Let $`\mathrm{cl}_T L`$ denote all pairs reachable in zero or more steps from $L$. For fixed $T$ this is the least closed family containing $L$. Write $`F_\ell`$ for the graph of $V_\ell$.

### Generation on histories

**Presupposed authority.** For the generative version take a forest of finite histories. Every noninitial situation has exactly one incoming labeled edge and finite depth. Eligible founding pairs $B_0$ lie in $S_0\times N$ for the roots $S_0$. For a specified nonempty basis $L\subseteq B_0$ take

```math
\mathsf{Basis}_L=\lbrace\ell\in\mathsf{Inst}\mid F_\ell=\mathrm{cl}_{T_\ell}L\rbrace.
\qquad
\mathsf{Gen}_{B_0}=\bigcup_{\varnothing\ne L\subseteq B_0}\mathsf{Basis}_L .
```

The first fixes what is presupposed. The second hides the choice of a basis. At fixed $T$, two bases generate the same force iff each is contained in the closure of the other, by monotonicity and idempotence.

**Existence and uniqueness for the generation equations.** Write $g(s,e,F)$ for the grant and jurisdiction test of clause 1 with current force $F$, false for other events. There is exactly one force and recognition pair satisfying clause 1 and generation for a fixed basis. It is given by

```math
\begin{aligned}
V(r)&=\lbrace n\mid(r,n)\in L\rbrace &&(r\in S_0),\\
V(t)&=\begin{cases}
H_e[V(s)] & g(s,e,V(s)),\\
V(s) & \text{otherwise}
\end{cases} &&(s\xrightarrow e t).
\end{aligned}
```

Here $H_e[F]=\lbrace n'\mid\exists n\in F,\ (n,n')\in H_e\rbrace$. Only listed pairs transmit standards on a recognized edge.

For any **fixed** recognition relation, do this recursion using membership of the edge in that relation. Its graph contains the seeds and is closed, including the backward implications on unrecognized edges where the sets are equal. Conversely every pair it produces is reachable by forward steps, by induction on depth. Thus it equals the closure. Now the gate at a parent uses only that parent's already determined force. Induction proves existence and uniqueness with the gate restored. Clause 3 determines value and guidance. Clause 2 can still reject this unique candidate, for example when no ruling is effective. For the inverse problem, the [joint force theorem](force.md) shows when facts about rulings, rankings and permission constrain the very same seeds.

**When can histories be merged?** On a graph with initial vertices from which every vertex is reachable, fix each initial force. If every edge must implement the displayed update exactly, a solution exists iff all finite paths from initial vertices to a common endpoint compute the same final force. Include paths of length zero. Every solution agrees with path evaluation by induction. Conversely use the common value at each vertex and extend a path by one edge to verify its equation. Thus the solution is unique when it exists. This is the [dependence test](constructions.md#1-dependence-on-a-view) with endpoint as view.

Such an exact solution also solves the simultaneous closure equation with those initial seeds. Its graph is closed and each pair traces back along some finite path. The converse can fail. Let two recognized paths from the root introduce different duties at a shared endpoint, with no outgoing edges there. The least closure contains both duties by union, though neither path computes that union. Keep the histories separate if their [future effects](interfaces.md#how-much-state-does-a-code-need) must be distinguished.

### Can a legislature bind its successors?

[Hart, chapter VII](https://bpb-us-e1.wpmucdn.com/blogs.cornell.edu/dist/5/5699/files/2015/06/HartHLATheConceptofLawCh7-216f8oy.pdf#page=13) contrasts continuing legislative omnipotence with self-embracing power, including the power to limit future competence. To model one aspect of this distinction, fix a legislature, a finite list of duties $D$ and a set $E$ of legislative acts, all available and recognized, with deterministic effects. Write $A(w)$ for the duties after the sequence $w$. Define the outcomes attainable by one further act

$$
K(w)=\lbrace A(we)\mid e\in E\rbrace .
$$

**Continuing power** over this agenda means $K(w)=2^D$ for all $w$. A **power to bind successors** exists if some $e$ at some $w$ makes a previously attainable outcome permanently unavailable, so $Y\in K(w)$ but $Y\notin K(wev)$ for every continuation $v$. Temporary incapacity need satisfy neither test.

The [condition from a permanent basis](force.md#basis-and-persistence), $A(v)\subseteq A(wv)$, protects positive results of repeating an entire sequence. In particular each $Y\in K(\epsilon)$ is contained in some $Y'\in K(w)$, by repeating the same act. Extra duties can prevent exact recovery of $Y$. This condition and continuing power are independent. Take $D=\lbrace d\rbrace$.

- **Entrenchment.** Start with the permanent grant $g$ alone. Under three events it transmits itself and respectively $d$ (enact), nothing extra (repeal), or both $d,z$ (entrench). The silent $z$ transmits itself and $d$ on every event. The duty transmits nothing. The condition holds by transmission. Repeal initially clears the duty, yet after entrenchment no act can clear it.
- **Toggle.** Give the legislature acts setting the duty on and off, plus an act $t$ reversing its current status. Both outcomes remain attainable everywhere. Starting empty, $A(t)=\lbrace d\rbrace$ and $A(tt)=\varnothing$, violating the condition.

Thus a temporary founding standard can encode ordinary dependence on history even when legislative power never shrinks. The full institution above also allows lapsed grants and final rulings. Its gate need not recognize every attempted act, so the permanent basis argument cannot simply be applied to it.

### Why unrestricted generation can fail

On a general graph the same equations are simultaneous constraints. Even the generation part can have **no solution**. Take one in-jurisdiction edge $t\to s$ requiring grant $b$, with $H_e=\varnothing$ and sole seed $(s,b)$. If ignored, the edge carries $b$ backward to $t$, enabling itself. If recognized it leaves $t$ without $b$, disabling itself.

**Initial seeds alone do not repair merging histories.** Add a root $r$ with sole seed $(r,g)$ in place of $(s,b)$. Two edges out of $r$ require $g$. The one to $s$ carries just $(g,b)$ and the one to $t$ transmits nothing. Both must be recognized. This recreates exactly the contradiction at $t\to s$. If merging is essential, retain the simultaneous test or specify how incoming histories are reconciled. Unfolding the graph into histories keeps the two copies of $s$ distinct.

**Why restrict the basis?** The [seed theorem](constructions.md#3-generation-from-a-basis) at fixed $T$ reduces free generation to closure and restricted generation to $F=\mathrm{cl}_T(F\cap B_0)$ with $F\cap B_0\ne\varnothing$ for nonempty seeds. An isolated circle of authorizations can pass closure and fail generation. The restricted version captures a distinction suggested by [Kelsen’s basic norm](https://plato.stanford.edu/entries/lawphil-theory/).

### Social recognition on histories

Return to the forest and eligible initial seeds. Use [observed official acceptance](practice.md#practice-and-attitude-as-one-construction) to select $L_{\rm off}\subseteq B_0$. For example, require at least a fixed fraction of officials to endorse the founding criterion as a public standard for their decisions. Fix a nonempty finite sample of conduct $(s,a,x)$ and a threshold $\theta\in(0,1]$. Let $c(\ell)$ be the fraction of sampled acts violating no live conduct standard. Set

```math
\mathsf{Social}=\lbrace\ell\in\mathsf{Basis}_{L_{\rm off}}\mid c(\ell)\ge\theta\rbrace
```

when $L_{\rm off}$ is nonempty, and $\mathsf{Social}=\varnothing$ otherwise. Testing actual compliance avoids counting a least-bad violation as obedience.

Thus $\mathsf{Social}\subseteq\mathsf{Gen}_{B_0}\subseteq\mathsf{Inst}$. Both inclusions can be strict. [Hart’s social rule](https://plato.stanford.edu/entries/legal-positivism/) motivates fixing the basis by practice. The mathematics gives no general inclusion of Hart’s jurisprudence in Kelsen’s. In particular $\mathsf{Social}$ need not specialize a *different fixed* $\mathsf{Basis}_L$.

### One frame separating the answers

One public officer has jurisdiction over the whole population. The only edges are an enactment $0\to1$ and a ruling $1\to2$. Both require grant $g$. Each transmits all live standards. The enactment also carries $g\to n$, the ruling $g\to d$, with $d$ its answer token. The only conduct constraint is $n$, requiring act $x$ of a subject with menu $\lbrace x,y\rbrace$. A spare token $h$ has no conduct effect.

Allow $(0,g),(0,h)$ as founding pairs. Officials endorse only $(0,g)$ and the subject does $x$ at 1. With both edges recognized the successive force sets are

$$
\lbrace g\rbrace,\quad\lbrace g,n\rbrace,\quad\lbrace g,n,d\rbrace.
$$

This satisfies $\mathsf{Social}$. Adding $h$ at all three situations satisfies the existential basis account and fails $\mathsf{Social}$. Adding $h$ only at 1 and 2 satisfies $\mathsf{Inst}$ but cannot be generated from any allowed basis. The three systems have identical guidance, value and recognition. Only force distinguishes them.

**The classes can still be distinguished by conduct.** Change just the content of $h$ so it requires $y$. On the full menu at times $0,1,2$, write $xy$ for permitting both acts. The three witnesses now give

| Witness | 0 | 1 | 2 |
|---|---|---|---|
| Official basis | $xy$ | $x$ | $x$ |
| Add $h$ from the start | $y$ | $xy$ | $xy$ |
| Add $h$ only at 1 and 2 | $xy$ | $xy$ | $xy$ |

With both $n$ and $h$ live the two violation sets are incomparable. The social basis is fixed. Every generated candidate with an effective enactment needs $g$ at the root, leaving just the first two possibilities. The last row satisfies the bare institutional test. Thus both inclusions can stay strict after hiding force, even with recognition and value also hidden.

## Law and morality as a pair

Fix the standards $D\subseteq N$ under comparison, for example substantive duties. Let $`\mathsf{Bound}_D`$ be the pair theory $`V_\ell(s)\cap D\subseteq V_m(s)`$ everywhere. It allows moral obligations without legal force. The [sources test](kinds.md#sources-and-moral-limits) studies the case $D=N$ at fixed $m$. [Obligation to obey](authority.md#does-valid-law-bind-this-person-morally) asks a further question about the grounds of those moral duties.

**Moral impact.** Designate institutional event labels $J$. We model the creation of new obligations. Start with pairs $(t,n)$ with $n\in D$ such that for some $s,e$,

$$
e\in J,\quad t\in T_\ell(s,e)\cap T_m(s,e),\qquad
n\in V_m(t)\setminus V_m(s).
$$

Propagate each seed along underlying edges while $n$ remains in moral force at both ends. This includes unchanged moral force on unrecognized edges. Require $F_\ell\cap(S\times D)$ to equal the resulting closure. Both systems must still satisfy inertia. If two histories merge, existence of one sustaining path suffices. The closure lies in moral force by induction, so this theory specializes $`\mathsf{Bound}_D`$. A morally and legally live obligation in $D$ at a root with no incoming edge witnesses strictness. Adding $\ell\in\mathsf{Inst}$ imposes the public institution test as well.

Moral recognition of a new obligation already follows from moral inertia. Legal recognition of the initiating event is a separate condition. This version cannot detect reinforcement of an old obligation. That would need more observations than the before and after sets.

**Projection theorem.** On a rooted tree of finite histories, hiding an unrestricted $m$ leaves exactly the systems with no initially live token in $D$ and with additions of such tokens only on $J$-edges. An added token in $D$ cannot have propagated from the unique parent, so it must be a seed. Conversely choose $V_m(s)=V_\ell(s)\cap D$ and $T_m=U$. Inertia ensures every legal addition is recognized by $\ell$. Every live token in $D$ traces back to its latest insertion. Thus hiding morality erases the bare bound but leaves an observable origin condition in the impact account.

**Restricted projection.** With the [fixed duty code](kinds.md#three-kinds-on-the-same-frame), no moral addition ever occurs. Impact then requires exactly $V_\ell(s)\cap D=\varnothing$ everywhere, relative to the other legal requirements. The same holds for the loss-minimizing kind when the whole table is constant. In the three-state example a change of losses can instead support the addition of $n$. Take candidate codes $\varnothing,\lbrace n\rbrace$ with total losses $(0,1)$ at 0 and $(1,0)$ thereafter. This forces $n$ into moral force at 1 and recognizes that change. Thus the unrestricted projection does real work.

**Can impact and institutional law coexist?** On that tree, if $D=N$, the answer is no. Impact leaves the root empty. Without a live grant no event can be recognized under the public institution test. Inertia then leaves every child empty. Induction rules out every effective ruling. This obstruction disappears if the impact thesis is about substantive duties alone. In the three-state example take $D=\lbrace n\rbrace$, designate the enactment, and give the moral system just $n$ from situation 1 onward with $T_m=U$. The founding power $g$ is outside the comparison. Both accounts now hold.

### Impact seen through permissions

Now also hide legal force, value and recognition. Retain the rooted history tree, edge designations and one actor's guidance on all menus. Take $D=N$, fixed conduct contents $P_n\subseteq X$, full compliance, unrestricted morality and no further restrictions on legal force or recognition. The exact image consists of

$$
C_s(\mathcal X)=\mathcal X\cap Q_s,\qquad
Q_{\rm root}=X,\qquad Q_s\subseteq Q_t\ \text{on every }s\xrightarrow e t\text{ with }e\notin J,
$$

where each $Q_s$ must be an intersection of some of the $P_n$, allowing the empty intersection.

Necessity follows from the projection theorem. Removing standards can only enlarge the intersection. Conversely put $V_\ell(s)=\lbrace n\mid Q_s\subseteq P_n,\ P_n\ne X\rbrace$. Intersecting these contents recovers $Q_s$ because all nontrivial factors of any realizing intersection are included. This force starts empty and can only decrease along undesignated edges. Take $T_\ell=U$ and use the projection theorem to supply morality.

This conclusion depends on the guidance rule. Under maximal choice two conflicting duties requiring $x$ and $y$ permit both on their pair. Dropping the second duty leaves only $x$ permissible. The pair of duties can be introduced together on a designated edge and the second dropped on an undesignated one.

## Interpretation as selection among entire systems

Fix $m$ and a family $\mathcal K$ of institutional systems $\ell$, for example the [generated class](law.md#generation-on-histories). Fit the public record by retaining the candidates agreeing with all specified observations of force, guidance and decisions taking effect. Compare fitting candidates by inclusion of their disagreements with moral force,

$$
W(\ell,m)=F_\ell\mathbin{\triangle}F_m .
$$

Let $A_{\mathcal K}$ consist of those whose $W$ is minimal by inclusion. This is [maximal choice](models.md#five-classes) on a menu of whole systems. No new choice operator is needed. The restriction comes from the fixed observations, the comparison and requiring one interpretation across cases. The use of symmetric difference is one explicit measure of justification. [Interpretivism](https://plato.stanford.edu/entries/law-interpretivist/) does not prescribe it.

A [document test](documents.md#which-meaning-does-the-instrument-carry) may independently select readings $A_{\mathcal R}$. Keep each $\ell\in A_{\mathcal K}$ with its witnesses $r\in A_{\mathcal R}$ satisfying the [shared interpretation relation](readings.md#interpretation-across-documents-and-systems) $(r,\ell)\in\Gamma$. Restricting the fitting family to compatible systems **before** minimizing gives a different rule. If the unique best system is incompatible, the first rule leaves no pair while the second can select a runner-up.

In a finite nonempty fitting family a system minimizing $W$ exists. If one candidate matches moral force exactly, precisely the exact matches survive. Otherwise an interpretation can be selected despite exceeding the moral bound. In the three-state example, take empty moral force and the two generated candidates. Both exceed the bound, and the candidate without $h$ alone survives. Conversely a candidate satisfying the bound can lose to an exact match. Hiding an unrestricted $m$ leaves the fitting family unchanged, since each candidate can be paired with its own moral copy.
