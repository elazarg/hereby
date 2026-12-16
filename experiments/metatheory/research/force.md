# Which standards could explain all the observations?

One can observe conduct, rankings and the effects of acts without seeing the standards themselves. Here is a single inverse problem for that setting. It also applies when only founding standards are unknown.

## The joint test

Let $X$ be possible inputs, initially the pairs $(s,n)$ of situation and live standard. Let $A\subseteq X$ be the unknown set of actual pairs. Require $L\subseteq A\subseteq H$ and closure under a fixed relation $D$ of implications. This includes [source restrictions and inertia with fixed recognition](information.md#bounds-and-implications). Take $D$ empty if no implications are imposed.

Tag each observed fact by its kind, situation and arguments. Relate an input $(s,n)$ to a fact at $s$ when it supplies the witness in the last column. Let $E$ be the resulting relation into the set $Y$ of such facts.

| Fact | Reading | A single witness $n$ |
|---|---|---|
| $n$ is live | Force | That standard itself |
| $x$ fails a duty | Mandatory compliance | $n$ is mandatory and $x\notin P_n$ |
| $\neg xRy$ | Violation ranking | $y\in P_n$ and $x\notin P_n$ |
| $x\in \mathcal X$ loses under greatest choice | Greatest for that ranking | $x\notin P_n$ and some $y\in \mathcal X$ lies in $P_n$ |
| An occurrence counts | [Grant test](law.md#a-public-institution) | The act is in jurisdiction and $n$ is one of its alternative grants |

With those readings each stated fact holds exactly when some live standard witnesses it. Thus the entire output is the [relational image](constructions.md#the-calculation) $E_!A$. Let $Y^+$ be facts required to hold and $Y^-$ those required to fail. A missing observation contributes to neither. For instance observing $xRy$ forbids the corresponding negative comparison in the table.

**Theorem.** Form

$$
A_{\max}=[D^*]\bigl(H\cap[E](Y\setminus Y^-)\bigr).
$$

A solution exists iff $L\subseteq A_{\max}$ and $Y^+\subseteq E_!A_{\max}$. In that case $A_{\max}$ is the greatest solution.

Indeed $[E]$ excludes inputs producing forbidden facts. $[D^*]$ then excludes inputs requiring anything excluded. The result is closed and contains every solution. Its effects include those of every smaller candidate, so testing the remaining positive demands there is necessary and sufficient. Other requirements such as existence of a settling ruling must still be checked separately unless included in this form.

When there are no implications, every positive fact needs a surviving witness. The fixed-stock test for a ranking says exactly this. When there are no observations of conduct, the same formula yields the [upper bound for sources and morality](kinds.md#sources-and-moral-limits). Combining observations before taking the bound can change the result.

## Hidden origins

Let $Z$ be eligible seeds and $K\subseteq Z\times X$ relate each seed to all the force pairs it generates. If $A=K_!L$ for unknown $L\subseteq Z$, apply the theorem to $L$ with the composite relation “first $K$, then $E$”. Bounds on force can themselves be observed by the first row of the table. Any implications in the new theorem are now on seeds. Two cases justify using a fixed $K$.

1. **Recognition observed.** Use reachability in the [authorization graph](law.md#two-answers-about-authority) for the observed $T$. Include both positive and negative observations of the gate in the last row to check that the seeds really reproduce $T$. This also works on merging histories for the simultaneous closure model.
2. **Recognition hidden.** On a tree use the following criterion to determine when a single seed can be followed independently through each step.

### When recognition is hidden

Suppress the event. Let $G$ be its alternative grants, empty if out of jurisdiction, and $H(n)$ the outputs of standard $n$ on recognition. The actual one-step update is

```math
f(F)=\begin{cases}
F & F\cap G=\varnothing,\\
\bigcup_{n\in F}H(n)&F\cap G\ne\varnothing .
\end{cases}
```

**Exact local criterion.** A fixed relation on individual standards realizes $f$ on every possible incoming stock iff

$$
H(g)\cup H(n)=H(g)\cup\lbrace n\rbrace\quad(g\in G,\ n\notin G).
$$

Singletons force the images $H(g)$ and $\lbrace n\rbrace$. A pair forces the displayed equality. Conversely in any stock containing a grant choose one such $g$. With $H(g)$ already present, replacing each nongrant's transmitted set by its singleton leaves the union unchanged. With no grant the rule is identity. Hence the criterion suffices even for infinite stocks.

If it holds on every edge, compose the singleton relations along the unique paths from roots and include the roots themselves. This gives $K$ for the whole history tree. Failure on an unreachable pair need not matter for a restricted family of seeds.

**Limit.** Let $g$ be the only grant, $H(g)=\lbrace g\rbrace$ and $H(n)=\lbrace n,z\rbrace$. Neither singleton produces $z$ but the pair does. Among subsets of $\lbrace g,n\rbrace$ avoiding $z$ at the next step there is no greatest one. The history recursion is still deterministic. What fails is independent transmission. Similarly, adding a standard can turn a strict comparison into incomparability. Direct observation of maximal choices alone therefore needs a [different test](models.md#canonical-representatives) or a witness for the weak order.

## One event, three observations

At the root choose any subset of two grants $g,h$. Either authorizes the event. Both persist, $g$ also introduces a duty satisfied only by $x$, and $h$ a duty satisfied only by $y$. Other standards transmit themselves. There are two acts, the grants impose no conduct restrictions, and both duties are mandatory. The local criterion holds.

| Observation | What it demands of the root |
|---|---|
| The event counted | At least one of $g,h$ |
| At the child $xRy$ | Exclude $h$ |
| At the child $y$ fully complies | Exclude $g$ |

Every pair of observations is consistent. All three together are impossible. After the two exclusions the greatest remaining basis is empty and cannot witness recognition. Separate explanations of validity, ranking and permission would miss the contradiction.

## Which changes in conduct can authority generate?

Isolate [generation](law.md#generation-on-histories) with every act authorized. The permanent grant $g$ always survives. An event label $e$ supplies the whole input and every finite word $w$ over the finite alphabet of events is possible. The stock $F_w$ contains $g$, some of the duties $D$ and some of the silent standards $Z$, all finite. A silent standard can affect later force but restricts no act directly. Initially $F_\epsilon=\lbrace g\rbrace\cup L$ for some $L\subseteq Z$.

For each $d\in D$ let $y_d$ violate exactly $d$, and let $x$ always comply. Full compliance and minimal violation on the whole menu both reveal exactly

$$
A(w)=F_w\cap D=\lbrace d\mid y_d\text{ is forbidden after }w\rbrace.
$$

Two questions must be separated. With a fixed stock, can each standard act independently? With arbitrarily many silent standards, which restrictions on conduct survive?

### Fixed stocks and additivity

An arbitrary deterministic update has $F_{we}=\Phi(e,F_w)$. **Transmission** requires $F_{we}=H_e[F_w]$ for a fixed relation $H_e$ with $(g,g)\in H_e$. On the full powerset a function is a [direct image exactly when it preserves arbitrary unions](constructions.md#the-calculation), including the empty one. The loop on $g$ is the extra requirement that $g$ survive on its own. A varying [recognition gate](force.md#when-recognition-is-hidden) can destroy additivity.

**Exact test on partial data.** Given pairs of observed stocks $F_i\to G_i$ for one label, all containing $g$, the largest possible image of each standard $n$ consistent with the inclusions $H[F_i]\subseteq G_i$ is

$$
H_{\max}(n)=\bigcap_{i:\ n\in F_i} G_i .
$$

Use the whole stock universe for an empty intersection. A transmission exists iff $G_i\subseteq H_{\max}[F_i]$ for every $i$. Indeed every solution lies in this relation, which keeps $g$ and overproduces nothing on the observations. This is the [joint test](force.md#the-joint-test) with transmission pairs as unknowns.

### Does joint authority require a new standard?

Let events $a,b$ introduce duties $p,q$ respectively. Event $c$ introduces $d$ iff both are already present. All duties persist. This is monotone and needs no silent standard. Transmission without silent standards is impossible. Before $c$ the stock after $ab$ is the union of the stocks after $a$ and after $b$. Direct image preserves this union, yet neither $ac$ nor $bc$ yields $d$.

Exactly one extra standard $z$ suffices. In addition to identity pairs, let $a$ transmit $g$ to $p$ and $q$ to $z$, let $b$ transmit $g$ to $q$ and $p$ to $z$, and let $c$ transmit $z$ to $d$. Now $z$ is present exactly when both earlier acts have occurred. This realizes the conjunction by a single extra standard.

### How long can a duty remain dormant?

Repeat one event. Suppose the only duty first appears at step $k\ge 1$ and persists thereafter. We may choose the initial subset $L$ freely, counting its members among the silent standards. The exact minima are

| Update | Minimum | Reason |
|---|---|---|
| Deterministic | $\lceil\log_2 k\rceil$ | The $k$ earlier stocks have different remaining delays. Encode them by distinct subsets of $Z$, then hold the duty fixed. |
| Transmission | $k-1$ | The earliest appearance is the length of a shortest path from the initial stock to the duty. Its internal vertices are distinct and cannot be initial, so they are silent. A chain from $g$ with loops at $g$ and the duty attains the bound. |

At step four the difference is two versus three. Unrestricted history needs no silent standards because it can count directly. Constant present facts alone cannot explain a change.

**Several duties, only $g$ initially.** Transmission now gives increasing stocks since $F_\epsilon\subseteq F_e$ and direct image is monotone. For any increasing duty record starting empty, count the steps adding no duty up to the last addition, taking zero if there is none. This is the exact minimum for transmission and for arbitrary deterministic updates that only add standards. An unchanged stock would repeat forever, so each empty step consumes a fresh silent standard. Conversely form one layer per step from the duties first appearing then, filling each empty layer with one silent standard. Transmit from $g$ to the first layer and from each layer to the next, with identity pairs throughout.

## What survives a hidden stock?

Fix $A(\epsilon)=\varnothing$ and allow any **finite** $Z$. The continuation after $w$ is $A_w(v)=A(wv)$. Finite memory means finitely many such functions. For each duty let $L_d=\lbrace w\mid d\in A(w)\rbrace$.

**Automata correspondence.** Standards are states of a nondeterministic finite automaton with initial set $F_\epsilon$ and transitions $H_e$. For $L_d$ the only accepting state is $d$. The active subset after $w$ is exactly $F_w$ by the [powerset construction](https://www.cs.cornell.edu/courses/cs4810/2025sp/Handouts/Rutten.pdf#page=122). Finite memory is equivalent to regularity of every $L_d$ by [Myhill–Nerode](https://cs.stanford.edu/people/trevisan/cs154-12/notemindfa.pdf#page=3), taking the product over the finitely many duties.

For arbitrary deterministic updates, finite memory suffices. With $m$ silent standards the exact test is at most $2^m$ different continuations per present duty set. Equal stocks imply equal continuations. Conversely encode the continuations separately within each duty set, choosing the empty encoding at the root. The next one is determined by $A_{we}(v)=A_w(ev)$. This is the [smallest-state bound](interfaces.md#how-much-state-does-a-code-need).

### Basis and persistence

**With a free basis and no further persistence requirement, transmission realizes exactly the records with finite memory.** A record is realizable in a given cell iff every duty language is regular and belongs to the indicated [class](https://arxiv.org/abs/0908.2083).

| Besides $g$, what must persist? | Free $L$ | Only $g$ initially |
|---|---|---|
| Nothing | Any regular language | Left ideal |
| Every duty | Right ideal | Two-sided ideal |
| Every standard | Shuffle ideal | Shuffle ideal |

Membership in a left ideal survives adding any prefix. In a right ideal it survives adding any suffix. Thus the middle right cell requires $A(v)\subseteq A(uvw)$ for all $u,v,w$. A shuffle ideal permits inserting events anywhere. Over a finite alphabet [Higman's lemma](https://www.numdam.org/item/ITA_2002__36_4_359_0.pdf#page=3) makes regularity automatic in this last row. Each duty has a finite list of minimal triggering sequences. One must occur in order, allowing arbitrary gaps.

**Necessity.** With only $g$ initially, $F_\epsilon\subseteq F_u$. Applying the same monotone updates for $v$ gives $F_v\subseteq F_{uv}$. Persistent duties give $A(v)\subseteq A(vw)$. If every standard persists, inserting a step can only enlarge the stock and subsequent updates preserve inclusion. These implications hold for all updates monotone in the incoming stock. Thus relaxing transmission to monotonicity with the stated persistence leaves every cell unchanged once sufficiency is proved.

**Sufficiency.** Use a silent standard for each continuation $q$. On $e$ it transmits the standard for $q_e$, where $q_e(v)=q(ev)$, and the duties in $q(e)$. Give duties no outgoing pairs for now. Always keep $g$.

- For free $L$, start with the standard for $A_\epsilon$ alongside $g$. Let $g$ transmit only itself. Induction gives exactly $A(w)$. Thus **one additional, possibly temporary initial standard** suffices, with other silent standards available later.
- For $L=\varnothing$, let $g$ also transmit everything the initial continuation would transmit. A computation starts at every event. The resulting duties are the union of $A(v)$ over suffixes $v$ of $w$, equal to $A(w)$ by left closure.
- To keep duties, add their identity pairs. This unions earlier answers over prefixes of the word, leaving the result unchanged by right closure. To keep every standard, add all identity pairs. Paths may then skip any letters, giving the union over subsequences, unchanged by shuffle closure.

Over three labels, words starting with $a$ have right closure alone, and words ending in $a$ have left closure alone. Occurrence of a contiguous $ab$ gives both, yet inserting $c$ to form $acb$ breaks the trigger. Requiring only an $a$ before a $b$ permits arbitrary insertions. Left closure preserves positive results of a sequence. It need not preserve [the power to repeal](law.md#can-a-legislature-bind-its-successors).

### Can different founding grants act jointly?

To test additivity even with **arbitrarily many silent standards**, vary the basis while keeping the transmission rules fixed. Let $P$ be finitely many independently switchable founding grants. Observe $A_L$ for every initial stock $\lbrace g\rbrace\cup L$, $L\subseteq P$, with no initial duties or other initial standards. All events remain authorized by $g$.

**Theorem.** A common transmission model exists iff each record has finite memory, $A_\varnothing$ satisfies left closure, and pointwise

$$
A_{L\cup L'}(w)=A_L(w)\cup A_{L'}(w).
$$

Necessity follows by composing direct images. For sufficiency use the construction with $g$ alone for $A_\varnothing$. For each $p\in P$ use a separate copy of the free construction for $A_{\lbrace p\rbrace}$, with $p$ as its initial continuation standard. Share only the visible duties, which transmit nothing, and keep the grant $g$ in the first construction. The outputs are the union of the base response and the individual responses. The displayed law makes this exactly $A_L$, including for $L=\varnothing$.

Thus a duty appearing only when two founding grants are present together refutes independent transmission at **every** memory budget. In the [joint authority example](force.md#does-joint-authority-require-a-new-standard) the two inputs arrive as successive events, so the first can change how the second acts. A [gate](force.md#when-recognition-is-hidden) can also produce joint dependence. If grant $p$ is needed for recognition and only $q$ transmits $d$, that duty requires both. This last case drops universal authorization.

## When authorized histories differ

What if the same act counts under one founding basis and fails under another? In the example just above, $q$ alone never gets a chance to transmit. Recording “no duty after the attempt” as the effect of an **authorized** act would exclude a valid explanation.

Keep the finite alphabet $E$, duties $D$, permanent token $g$ and optional founding grants $P$. All acts can be attempted. Each label $e$ now has its own set of alternative grants $G_e$ and relation $H_e$. With incoming force $F$, the act counts iff $F\cap G_e\ne\varnothing$. It then transmits $H_e[F]$, with $(g,g)\in H_e$. Otherwise it leaves the stock unchanged. The sets of grants and relations are unknown and fixed across bases. We allow any finite number of silent standards, including grants.

Record only the word $v$ of acts that counted. At each such word observe both the duties and the labels that would count next, as one set $Y_L(v)\subseteq D\sqcup E$ from initial stock $\lbrace g\rbrace\cup L$. Let $K_L$ be the observed words. Require $\epsilon\in K_L$, no initial duties, and

$$
ve\in K_L\iff v\in K_L\ \text{and}\ e\in Y_L(v).
$$

The experiment supplies all these observations for every $L\subseteq P$. If starting with logs of attempts, first require that deleting rejected attempts preserves every subsequent observation. In this model rejection cannot affect the next grant test.

**What can a founding token contribute?** Use the full output set for an empty intersection. For $p\in P$ define

$$
Q_p(v)=\bigcap_{L:\ p\in L,\ v\in K_L}Y_L(v),\qquad
Q_g(v)=\bigcap_{L,u:\ uv\in K_L}Y_L(uv).
$$

The first intersection tests the **same word** wherever $p$ was present initially. The second tests **all occurrences as a suffix**, since the permanent token is present at every point where the suffix can start.

**Theorem.** A common model exists iff the partial observation maps have finite memory and, for every $L$ and $v\in K_L$,

$$
Y_L(v)=Q_g(v)\cup\bigcup_{p\in L}Q_p(v).
$$

For finite memory, complete each map with a distinct failure value off its domain and require finitely many continuations of each completed map.

**Necessity.** The current stock and a failure state suffice to read a word and reject invalid continuations. On a valid word, compose the direct images ignoring the gate. Reading out duties and enabled labels also preserves unions. The descendants of each $p$ can therefore contribute only outputs in $Q_p(v)$. Descendants of $g$ give outputs in $Q_g(v)$, since every valid prefix leaves $g$ present. Together these contributions account for all outputs. Conversely each intersection on the right is contained in the observed set on the left.

**Sufficiency.** Each $Q_p$ has finite memory by running the finitely many completed maps together, ignoring failures in the intersection. For $Q_g$ start from every reachable continuation of each map, again finitely many. Also $Q_g(v)\subseteq Q_g(uv)$ since the latter intersection imposes fewer tests.

For each founding token use a separate copy of the [continuation construction](force.md#basis-and-persistence) for its $Q$. Let the token itself be the initial state of the copy. For each state give it precisely the grants in its current output. On a counted act it transmits the next state and the duties of that next state. Duties have no outgoing pairs and grant nothing. At the root every copy has empty duty output. Keep $g$ as well on every transition from $g$.

After a valid word $v$, each chosen optional copy supplies $Q_p(v)$. The permanent copy supplies the union of $Q_g$ over suffixes of $v$, which is exactly $Q_g(v)$ by the inclusion above. The equation thus gives the right duties and next grants at the root and after each counted step. Induction gives exactly the required domains $K_L$, including all rejections. This proves sufficiency.

**Two consequences.** If all acts always count, the equation reduces to [additivity across bases and left closure for the permanent basis](force.md#can-different-founding-grants-act-jointly). In general, if the same word counts throughout from two bases, it also counts from their union, with the union of their outputs. A whole stock at the union is then the union of the two stocks by induction. This last check alone misses the effect of persistence. With no optional grants, an initially enabled act cannot disable itself, since its initial grant must be $g$.
