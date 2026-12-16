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
