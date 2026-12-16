# Which standards generate a preference?

Fix a situation and an agent. Write $X$ for the acts, $P_n\subseteq X$ for the conduct satisfying standard $n$, and $V$ for the standards in force. The [frame](kinds.md#normative-systems-generated-from-force) distinguishes value from guidance. Here we study the bridge

$$
W(x)=\lbrace n\in V\mid x\notin P_n\rbrace,\qquad xRy\iff W(x)\subseteq W(y).
$$

This is a preorder. Ties mean identical violations. Incomparability means that each act violates something the other satisfies. Counting violations would collapse this distinction.

## Two readings of the same standards

Put $Q=\lbrace x\mid W(x)=\varnothing\rbrace$. Compare $C^0(\mathcal X)=\mathcal X\cap Q$ with $C^*(\mathcal X)$, the maximal acts under $R$.

**Agreement.** $C^0(\mathcal X)\subseteq C^*(\mathcal X)$ always, with equality if $\mathcal X\cap Q\ne\varnothing$. The empty violation set strictly beats every nonempty one. On a finite nonempty menu the converse holds since some violation set is minimal. On an infinite menu both answers can be empty. For $X=V=\mathbb N$ take $W(x)=\lbrace n\mid n\ge x\rbrace$ and $\mathcal X=X$.

For example, one act violates only the first standard, another only the second, and a third violates both. On this menu $C^0$ permits nothing. $C^*$ permits the first two. Add a fully compliant act and both select just that act.

Equality on **all** menus holds iff $Q=X$, by singletons. This explains the [intersection theorem](models.md#classification-theorem) without making compliance and ranking rival descriptions of the underlying standards.

## Free choice of standards

**Order representation.** Every preorder $R$ is a violation preorder by the [principal down-set embedding](https://users.utu.fi/harju/orderedsets/Mainorder.pdf#page=67) on its indifference classes. For each $z\in X$ introduce one standard

$$
P_z=\lbrace x\mid xRz\rbrace.
$$

If $xRy$, transitivity makes $x$ satisfy every standard $y$ satisfies. Conversely $y$ satisfies $P_y$, so $W(x)\subseteq W(y)$ implies $xRy$. The construction works on arbitrary sets. For a family $R(s,a)$, index standards by $(a,z)$, give them these contents at $s$, impose no constraints on other agents and keep all standards in force. This uses the frame's allowance for situation-dependent content.

**Corollary.** The projection of $R=R^W,\ C=C^*$ onto guidance, allowing free standards, is exactly the maximal class $\mathcal M$. Adjoin equality to any representing strict partial order and apply the theorem.

**Joint representation.** Given $R$ and a proposed set $Q$ of fully compliant acts, the pair is realizable iff

$$
Q=\varnothing\quad\text{or}\quad Q=\lbrace x\mid \forall y\in X,\ xRy\rbrace.
$$

If anyone complies, the greatest acts are precisely the compliant ones. The construction above realizes the greatest set. Adding one standard with empty content realizes the empty set without changing any comparison. This last step explicitly allows an unsatisfiable standard.

## A ranking and a permission threshold

Separate mandatory from aspirational standards. All live standards contribute to the ranking. Only the mandatory ones must be satisfied. Let $Q$ denote the resulting permissible acts before restricting to a menu. A threshold here can have several incomparable minimal acts or none.

**Joint representation with optional standards.** A pair $(R,Q)$ is realizable iff $R$ is a preorder and $Q$ is upper, meaning

$$
xRy,\quad y\in Q\quad\Longrightarrow\quad x\in Q .
$$

Necessity follows by inclusion of violations. For sufficiency there is a stock that depends on **the ranking alone** and works for every upper set at once. Take one standard per $z\in X$ with content

$$
U_z=\lbrace x\mid \neg zRx\rbrace.
$$

Then $W(x)=\lbrace z\mid zRx\rbrace$. By transitivity $xRy$ implies $W(x)\subseteq W(y)$, and the converse uses $x\in W(x)$. For any upper $Q$ designate just the standards with $z\notin Q$ as mandatory. Indeed

$$
Q=\bigcap_{z\notin Q} U_z .
$$

Each factor contains $Q$ by upperness and excludes its own index. The empty intersection gives $X$. This construction permits an impossible standard when a greatest act exists.

**Smallest stock for all thresholds.** $U_z$ is the largest upper set omitting $z$. Every live standard representing $R$ is upper. To realize $U_z$ by mandatory intersection, some mandatory standard must omit $z$. It must contain the whole intersection and cannot exceed $U_z$, so its content is exactly $U_z$. Two such contents coincide iff their indices are tied under $R$, by reflexivity and transitivity. After duplicate contents are identified, the unique least stock by inclusion therefore has **one standard per indifference class**. This is a minimum for supporting *all* thresholds at fixed force. A single observed threshold can need fewer.

**What the two observations determine.** With only the ranking and permission on menus visible, $(R,Q)$ is exact. Read $Q$ from singleton menus and recover guidance by $C(\mathcal X)=\mathcal X\cap Q$. Equivalently adjoin one benchmark $\star$ to the preorder, require $xR\star$ exactly on $Q$ and never $\star Rx$ for acts $x$. Include $\star R\star$. Transitivity across the benchmark is precisely upperness. Removing the benchmark and reading its column is the inverse. This construction does not recover the identities of live duties or the effects of releasing them.

## A fixed stock of standards

Now the contents $P_n$ are supplied independently of the desired ranking. Call $n$ **upper** for $R$ if $xRy$ and $y\in P_n$ imply $x\in P_n$.

**Exact test.** A given $V$ realizes $R$ iff

1. every $n\in V$ is upper for $R$, and
2. whenever $\neg xRy$, some $n\in V$ satisfies $y\in P_n$ and $x\notin P_n$.

The first clause preserves every required comparison. The second prevents every unwanted one. Both follow in reverse by expanding the subset definition. In particular, if $V$ is free, test just the family of **all** upper standards. It contains every possible witness and never destroys a required comparison.

**Shared force across agents and situations.** Suppose admissible force is described by [bounds and implications](information.md), including inertia for fixed $T$. For every $s$ delete from the upper bound every $(s,n)$ failing upperness for *any* agent there. If the tightened theory is consistent, take its greatest force. A solution exists exactly when that force passes all separation tests. Every solution survives the tightening, and every separator it uses survives in the greatest model. This and the [inverse test for full compliance](information.md#can-these-standards-generate-the-observed-guidance) are instances of the [joint force theorem](force.md#the-joint-test), which also allows simultaneous observations of recognized events.

For example, a stock with just one nontrivial standard cannot induce a strict chain of three acts. More generally a finite chain of $h$ acts requires at least $h-1$ standards, since each strict step adds a new violation. Nested initial segments of the chain attain the bound for a linear order.

## What guidance forgets

If $C=C^*$, menus of two recover exactly the strict part of $R$. Tying two acts and leaving them incomparable can therefore give the same guidance. With only $C$ observed and fixed standards, the separation test must succeed for **some** preorder with that strict part. Choosing just its reflexive closure can miss a solution. For instance, a stock permitting every act under every standard produces universal indifference and cannot produce incomparability.

With value retained, define $x$ to be better but optional relative to $y$ on $\mathcal X$ when $xRy$, $\neg yRx$ and $\lbrace x,y\rbrace\subseteq C(\mathcal X)$. This is impossible under maximality and also under $C^0$ with the same violation ranking. One model designates a mandatory subset of $N$. Evaluate by violations of all live standards, but require compliance only with the mandatory ones. With one aspirational standard satisfied only by $x$ and no mandatory standard, both acts are permitted and $x$ is strictly better.

## When is value determined by what the agent knows?

For fixed $a$, collect the ordered pairs separated by some live standard,

$$
D_a(s)=\bigcup_{n\in V(s)}(X_a\setminus P_n(s,a))\times P_n(s,a).
$$

Then $xR^W(s,a)y$ iff $(x,y)\notin D_a(s)$. Hence value depends only on $v_a$ exactly when $D_a(s)=D_a(t)$ for every pair of situations with $v_a(s)=v_a(t)$. The agent need not distinguish replacements of a standard by another with the same content. The weaker test for information-relative maximal guidance uses just the strict part of this ranking, recovered on pairs.
