# Investigation and foresight

An investigation asks what one can find out by acting. Foresight asks what one can anticipate before acting. Both can be studied by varying policies on the same histories.

## What can a search establish?

Fix finite initial possibilities $S$, available inquiries, possible replies and a deadline. A policy $\pi$ selects the next inquiry or stops using only the record available so far. Use one edge of $U$ for each permitted evolution of the evidence and the investigator's state. Include delay, nonresponse and destructive inspections when possible. Let $I_\pi(s)$ collect all possible final views arising from $s$, including an explicit timeout if necessary. A view can retain the entire transcript or just what remains [accessible](capacity.md). Require a nonempty set of results on each input.

For acceptable findings $A(s)$ a guaranteed answer is attainable exactly when some feasible $\pi$ satisfies

$$
\forall i\in\bigcup_s I_\pi(s),\qquad
\bigcap_{s:\ i\in I_\pi(s)} A(s)\ne\varnothing .
$$

This assumes unrestricted final responses on the view. Apply the [dependence test](constructions.md#1-dependence-on-a-view) after fixing the inquiry. For a binary fact with a unique correct answer, the final records possible under truth and falsity must be disjoint. If inability to answer is acceptable, include it explicitly in the targets. If the issue is what happened **before** the search, evaluate it on the original history even if inspection changes the object.

**Adaptive versus fixed inquiry.** A file contains three bits $b,x_0,x_1$. The relevant fact is $x_b$. A query reveals any one bit and all eight files are possible. With two queries, first learn $b$, then ask for $x_b$. No fixed pair suffices. If it omits $b$, take unequal $x_0,x_1$ and vary $b$. If it omits $x_j$, fix $b=j$ and vary that bit. Thus access to the same collection of sources and the same budget can support different findings depending on when requests must be fixed.

## Which reports can be simplified?

Use the [policy comparison](../theory/realization.md#how-much-must-the-actor-see). The initial view is free. At each later step the actor may request any of a fixed finite list of reports, each a total function of the unchanged situation. Each request costs one. The actor remembers the replies. The common final menu and the acceptable sets are fixed through the investigation.

**Adaptive extension.** For initial views $v,u$ the following are equivalent.

1. They agree on which pairs of situations with incomparable acceptable sets are distinguished.
2. For every nonempty file, menu and list of further reports, the least worst-case number of requests needed to guarantee an acceptable act is the same, allowing infinity.

Taking no further reports gives necessity by the chapter theorem. For sufficiency first suppose $u$ merges classes of $v$. Acceptable acts within the menu are $B_s=L(s)\cap M$. If any $B_s$ in the file is empty neither view can succeed. Otherwise take a single merged class. Sets from different old classes inside it are comparable. If all its situations have a common act, stop immediately.

If there is no common act, take a minimal obstruction $K$, an inclusion-minimal family with empty intersection. Its members have pairwise incomparable sets, so they lie in one old class $D$. Every situation outside $D$ in the merged class accepts **every act accepted anywhere in $K$**. Indeed if its set were contained in one member of $K$, comparability with all members and their pairwise incomparability would put it inside every one. This contradicts its nonemptiness. Thus it contains all of them.

Use the old inquiry tree for $D$. At each leaf choose an act safe also for the newly possible situations. Such an act exists. Otherwise a minimal obstruction at the leaf would have to lie inside one old class. Inside $D$ the old leaf works, and outside $D$ the preceding paragraph supplies a common act. New replies absent from the old tree can stop immediately with an act from any member of $K$. Totality makes every requested report available. The worst-case depth cannot increase. A finer initial view can always simulate a coarser one, proving equality. For arbitrary $v,u$ apply this proof twice to the common refinement $(v,u)$.

The same replacement works for a particular requested report inside a tree. At a node asking for it, treat its reply as the initial view on the remaining file and apply the proof to the continuation. A repeated request for a known reply can be omitted. This preserves optimal depth, although the leaf actions and the tree achieving it can change.

**How many values must remain?** For one report, make a graph on its realized values. Join different values if some situations giving them have incomparable acceptable sets. The smallest alphabet of a recoding preserving the comparisons above is the chromatic number. Each edge requires a distinction, and any proper coloring preserves all required distinctions. This differs from [sending just enough for one task](communication.md#exactly-how-much-must-be-communicated). There need not be a unique coarsest partition. For three distinct reports giving $\lbrace a\rbrace,\lbrace b\rbrace,\lbrace a,b\rbrace$ the third may merge with either of the first two but the first two must stay apart.

**Missing moves break the extension.** Keep those three acceptable sets. Initially distinguish the third situation from the first two. A single request tells the first two apart but is unavailable in the third. With the initial view, ask only in the first two and stop in the third. Erasing the initial view preserves the comparison on incomparable pairs, yet leaves no safe first move. A guaranteed reply saying “no information” would change this example. Likewise [restricting a file while recomputing](belief.md#when-does-restricting-the-file-change-knowledge) $L$ from what remains changes the problem.

## Which search is worth making?

Under a specified probability model let $i$ be the initial information, $I_\pi$ the eventual view, $c_\pi$ the cost and $\ell(s,x)$ the loss of response $x$. For an inquiry that only reveals information about a fixed world, compare feasible policies by

```math
\mathbb E\!\left[c_\pi+
  \min_x\mathbb E[\ell(s,x)\mid i,I_\pi]\ \middle|\ i\right].
```

Assume finite choices, retention of $i$ and unchanged final options. Free additional evidence weakly reduces this minimum expected loss because one can reuse the old decision. Improvement is strict iff no single act minimizes conditional loss at every positive-probability final view. A common optimizer gives equality. Otherwise the best constant act has a positive gap somewhere and no negative gaps. With costs, loss of time or altered futures, compare the full outcomes under each policy. A standard requiring investigation is a separate restriction on [guidance](models.md).

## Foreseen, foreseeable and actual

At a decision point fix action $x$ and outcome event $H$. Write $Y_x(s)$ for the outcome in scenario $s$ if $x$ is taken, including any fixed continuation policy. Use [intervention outcomes](causes.md#why-does-an-official-decide-that-way) when the question concerns consequences of acting. Define $P_x=\lbrace s\mid Y_x(s)\in H\rbrace$. A model of the person's anticipation can instead use a subjective prediction $\widehat P_x$, which may be wrong.

| Question | One precise test |
|---|---|
| Did the outcome occur under the chosen act? | $s\in P_x$ at the actual scenario |
| Was it possible or inevitable on the available information? | The information cell meets $P_x$ or is contained in $P_x$, respectively |
| Did the person foresee a risk? | The issue was considered and subjective probability $\mu_i(\widehat P_x)$ reached a specified threshold |
| Could they have determined the outcome in time? | Some inquiry within their capacity separates $P_x$ from its complement |
| Would a specified standard have flagged the risk? | A designated inquiry and reference distribution assign probability at least $\tau$ to $P_x$ on the resulting record |

Represent consideration by the issues actually evaluated in the deliberation history. A forecast recorded before action can witness consideration. Determining an outcome is stronger than identifying a risk. A standard can also require consideration of an issue the person missed. These distinctions matter for the [epistemic condition on responsibility](https://plato.stanford.edu/entries/moral-responsibility-epistemic/).

**Return to guidance.** For one act let the full-information standard allow it exactly outside $P_x$. On an information cell $K$ the most permissive rule guaranteed to respect that standard allows it iff $K\cap P_x=\varnothing$. An expected-risk rule may allow it even when the intersection is nonempty. If two possibilities share a pre-act record and differ on $P_x$, neither actual outcome can establish that the earlier record settled the matter. Learning the result later changes the investigator's view, leaving the earlier view fixed.
