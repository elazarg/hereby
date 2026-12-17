# 4. What a representation preserves

A register may tell a debtor how much to pay without showing which claims the payment discharges. Even a register that lists every claim can omit who may release it. [Chapter 3](recovery.md) fixed one family of experiments and asked what they revealed. Here we ask when a description can stand in for a given system.

## Choose what corresponds

A description $P$ supplies admissible points $h\in H$ and observations $b(h)$. A point might be a dated entry in a complete history. The target $\mathcal N$ has situations $s\in S$ and observations $o(s)$. These could include the [four maps](systems.md#a-frame-and-four-observations) evaluated at stated arguments, or just the amount due. Specify the comparisons before testing them.

An interpretation $\iota$ fixes which points correspond to which situations and how to read the observations in a common vocabulary. In the functional case write $p:H\to S$ for the correspondence and $d$ for the reading. For the specified current observations write $P\models_\iota\mathcal N$ when

$$
p[H]=S,\qquad d(b(h))=o(p(h))\quad\text{for every }h\in H .
$$

The first requirement is coverage. The second tests the answer at every representative. If the reading is free, a reading on realized observations exists iff $o\circ p$ is constant on each fiber of $b$. Give each observed value the answer of any representative. With a prescribed reading, verify the equation itself. Allowing the reading to consult hidden facts would change the test.

If neither side determines the other, compare pairs in a relation $J\subseteq H\times S$ instead. Require the equation on every pair and specify which projections of $J$ must be onto. Agreement on an overlap leaves the rest untested. A record compatible with two different rulings may still determine a set of possible rulings. Changing the target to that set changes the question.

The same interpretation must work jointly across the chosen observations. For example, a renaming of claims chosen anew after every release would defeat the [test of identity](recovery.md#when-is-identity-determined). A single named explanation that applies on several files might [require several distinct grounds](../research/support.md#does-a-named-reason-represent-a-single-ground). When comparing interventions, specify which edits or acts correspond and check their results too.

## Acts that count

Use a surjection $p$ as above, preserve current force and keep event labels fixed. Suppose the description has possible successors $U_H(h,e)$ and recognized successors $T_H(h,e)\subseteq U_H(h,e)$. To preserve every possible result **together with whether the act counted**, require

$$
p[T_H(h,e)]=T(p(h),e),\qquad
p[U_H(h,e)\setminus T_H(h,e)]=U(p(h),e)\setminus T(p(h),e).
$$

These equations permit every concrete step to project, and every target step to lift with the same recognition status from each representative. Induction gives both statements for finite paths. Conversely one-step paths suffice to test the equations. When the description satisfies inertia and target force is a function of concrete force, a lifted unrecognized step proves target inertia.

**Why both equations matter.** A holder files a release after the debt has already been paid. In one outcome it is accepted and in another rejected. Both leave the same empty balance. Collapse the two outcomes to $t$. The images of *all* outcomes and of *accepted* outcomes are both $\lbrace t\rbrace$. Taking these images for $U,T$ would certify that the attempt always counts. The second equation fails because rejection was possible.

**Exact test for a proposed summary.** At each event the two images on the left must be constant on fibers of $p$ and disjoint. Necessity follows from the equations. Conversely take their union as the possible successors and the first as the recognized successors. This gives the unique solution. Constancy tests whether the past still matters. Disjointness tests whether the chosen description of a result can record its status. See [how many distinctions are needed](../research/interfaces.md#how-many-outcomes-must-be-kept-apart).

Sometimes the question concerns only what an actor can secure. For a nonempty set $I$ of points the actor cannot distinguish, let $D(h,x)$ be all replies to act $x$ and let $q$ give the observed result of a reply. Retain

```math
W_I(x)=
\begin{cases}
\bot & \text{if some }h\in I\text{ admits no reply to }x,\\
\bigcup_{h\in I}q[D(h,x)] & \text{otherwise}.
\end{cases}
```

In this test an act must have a possible outcome throughout the class. A refusal or timeout can itself be a possible outcome. The act guarantees a goal $Y$ iff $W_I(x)\ne\bot$ and $W_I(x)\subseteq Y$. Include recognition in $q$ if the goal requires it. This summary is exact for **all** such goals. The whole result space tests availability, and for two available acts or descriptions with different sets, taking one of the sets as goal separates them. Two hidden points with respective replies $\lbrace 0\rbrace,\lbrace 1\rbrace$ can be replaced for this test by a single point offering both. Replacing one reply set by the empty set and the other by both results preserves the union but defeats every guarantee.

## When one situation admits several reports

One of three desks is closed. A slip names an open desk. Any two closures are consistent with the same slip, so the report cannot always identify the closed desk. Yet it always tells a courier where to go.

Formally let $p:H\to S$ be onto, with $S$ finite and nonempty. An actor sees $r(h)$ at a concrete point. The possible situations at each realized report form the family

$$
\mathcal E=\bigl\lbrace p[r^{-1}(z)]\mid z\in r[H]\bigr\rbrace.
$$

These sets cover $S$ and may overlap. The same situation can have different representatives with different reports. Compare two such families. Assume the facts and acceptable acts depend on the situation alone.

**Recovering a fact.** Join two situations if they occur together in some member of $\mathcal E$. A fact $a:S\to Y$ can be recovered from the report everywhere iff it is constant on each connected component. Indeed it must be constant on every member, and then equality propagates along paths. Conversely each report lies within one component. Thus two families allow recovery of exactly the same Boolean facts iff their component partitions agree. The indicator of a component detects a difference.

**Finding an acceptable response.** Fix $m\ge 1$. Two families agree on existence of a policy for every assignment of acceptable acts with at most $m$ available acts iff they agree on which sets of at most $m$ situations can occur together in one report.

A policy chooses one act for each report, acceptable at every situation in its set. If no policy exists, some report has no common act. Each available act then fails somewhere in that set. Choose one witness per act. A report on the other side containing all the witnesses gives the same failure. With no acts both sides fail. Conversely suppose a nonempty set $K$ of at most $m$ situations can occur together only on the first side. Offer one act per $s\in K$ and make that act fail only at $s$. The first side fails, while every report on the second side omits a witness and therefore admits an act.

The slip gives the three pairs of possible closures. Withholding the slip gives a single class containing all three. Both arrangements recover only constant facts about the closure and agree on every task with at most two acts. Choosing an open desk separates them with three. Each slip does establish a fact, namely that the desk it names is open. Which fact the courier can establish depends on the slip.

## How much must the actor see?

Now fix one task and vary the menu. Assume each view is a function of the situation itself, so its classes form a partition. Fix finite situations $S$, acts $X$ and sets $L(s)\subseteq X$ of acceptable acts. These can be permissions, acts guaranteeing a goal, or their intersection. In this comparison a common menu $M$ restricts each set to $L(s)\cap M$. A file $F$ is any nonempty subset of $S$ still under consideration. Restricting the file leaves $L$ fixed.

A policy using a view $v$ must select one act per observed value that works on every compatible situation in $F$. By [chapter 2](cases.md#which-answers-can-be-combined) the test is nonempty intersection within each observed class.

**Theorem.** Two views $v,u$ give the same verdict on existence of a policy for every file and menu iff

$$
v(s)=v(t)\iff u(s)=u(t)
\quad\text{whenever }L(s),L(t)\text{ are incomparable by inclusion}.
$$

**Necessity.** For an incomparable pair choose one act exclusive to each side. With just those two situations and those two acts, a policy exists precisely when the view separates them.

**Sufficiency.** Suppose the test fails for $v$. Inside a single observed class take an inclusion-minimal nonempty family of situations whose acceptable sets have empty intersection with the menu. A singleton defeats every view. Otherwise its sets are pairwise incomparable. If one contained another, deleting the larger would preserve failure. Thus $u$ also puts the entire family in one class and fails. Interchange the views for the converse.

This theorem compares **views**, even when a single failure needs more than two witnesses. With all three acts available, the sets $\lbrace a,b\rbrace,\lbrace b,c\rbrace,\lbrace a,c\rbrace$ meet pairwise but have no common act. Separate any one situation and a policy exists. Two different separations can both work here yet differ on a smaller menu.

In particular a report distinguishing $\lbrace a\rbrace$ from $\lbrace a,b\rbrace$ alone can be dropped for all these existence tests. It still tells the actor when $b$ is an option. The [inquiry result](../research/inquiry.md#which-reports-can-be-simplified) extends the theorem to adaptive requests for total, fixed reports. It also shows why a request that can fail needs a separate account of availability.
