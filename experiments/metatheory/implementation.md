# Institutional functions and imperfect performance

A party can have a power it never exercises. An office can be filled and its function still fail. This note compares an ideal function with a possible implementation, independently of which standards are legally valid.

## A vocabulary of functions

Fix an input $x$ including the relevant prior state and request. An ideal is a relation $K:X\rightrightarrows Y$, written $K(x)\subseteq Y$. Include the resulting state in $Y$ when persistence matters. The following functions are distinguished by **what they take as input and what they change**. A function may belong to an individual, a group, or a process mediated by documents.

| Function | One specification of its output |
|---|---|
| Constitute an office, appoint, delegate | Insert an office in $O$, a pair $(o,i)$ in the occupancy relation, or a scoped edge in the [delegation graph](roles.md#who-acts-for-whom), respectively. |
| Propose, consent, enact | Store a proposed assignment $w$. Add a consenting party to its set $A_w$. Apply $w$ to force when the required set is contained in $A_w$ and the issuer has competence. |
| Initiate, represent, contest | Open a pending issue, credit a move to a [principal](roles.md), or add an alternative answer to the pending set. None settles the issue. |
| Investigate, testify, advocate | Refine a view $i$ to $(i,z)$ by a new observation, [report the observation](adjudication.md#when-the-judge-saw-the-event), or select from available submissions maximizing the represented party’s score for the induced decision. |
| Admit, find, adjudicate | Restrict the record to specified item–use pairs, return a [warranted finding](adjudication.md), or write an exclusive answer on the issue. |
| Review, rescind, remedy | Compare the old answer with a specified guidance set. Remove an answer token or restore a designated projection of the state to its reference value. |
| Record, certify, notify | Update an entry, assert a provenance proposition, or add an item to a recipient’s view as in [documents](documents.md). |
| Execute, enforce | Bring an observed performance into a prescribed set $L$, or impose a specified consequence conditional on observed nonperformance $x\notin L$. |
| Audit | For a recorded pair $(x,y)$ return the bit $[y\in K(x)]$ for a specified function $K$. |

These are examples of relations on coordinates, with untouched coordinates preserved. Use separate coordinates for institutional positions and physical outcomes. Setting a duty to perform, judging that it was breached and making performance occur can all succeed or fail separately. An office can bundle functions by composition or require a tuple of outputs satisfying all the corresponding relations.

## What can go wrong?

On required inputs let $K(x)$ be nonempty. Let $F(x)\subseteq Y\cup\lbrace\bot\rbrace$ be the observed possibilities of an implementation, using $\bot$ for failure to return a result. A reasoned refusal can be a regular output in $Y$.

- Safety requires $F(x)\setminus\lbrace\bot\rbrace\subseteq K(x)$.
- Guaranteed completion requires $F(x)\ne\varnothing$ and $\bot\notin F(x)$.
- Full discretion requires $K(x)\subseteq F(x)$. For instance an official always taking one of two permissible actions can be safe and reliable while leaving some discretion unrealized.

All three give equality. An implementation can be evaluated against several ideals, such as conformance with effective law and with a moral duty. Safe guaranteed performance against both is possible without other restrictions iff their output sets intersect at every required input. Choose the intersection itself as the relation.

**Composition.** For successive functions put $(L\circ K)(x)=\bigcup_{y\in K(x)}L(y)$ and propagate failure. If each stage is safe and guarantees completion on every input reachable under the ideals, their composite does too. The first output exists and is admissible, so the second exists and is admissible in the union. The converse fails. Two unintended bit flips implement the identity end to end. Observing the intermediate record exposes both errors. Keeping the shared state in $y$ matters if the second stage depends on the first performer’s identity.

## Can an independent reviewer repair the result?

Suppose the correct final outcomes are $K(x)$, and after the first stage the reviewer sees only $i\in I(x)$. Every required input yields at least one observation. The reviewer can replace the result by any member of $A(i)$, which may encode limited remedial powers. The largest safe response at each realized record is

$$
B(i)=A(i)\cap\bigcap_{x:\ i\in I(x)}K(x).
$$

By the [dependence test](constructions.md#1-dependence-on-a-view) for acceptable responses, safe guaranteed review exists iff all these sets are nonempty. Extra information or wider powers can only improve feasibility. If the correct result is unique and replacement unrestricted, the test reduces to constancy of that result across inputs sharing a record.

Take a binary entitlement $x$. A recording officer issues a [document](documents.md#does-the-entry-report-or-create-the-position) with bit $r$, possibly wrong. A second officer can replace it and direct performance.

- If the entitlement is fixed upstream, $K(x)=\lbrace x\rbrace$. When either origin can yield the same $r$, no reviewer seeing only $r$ can guarantee correction. Seeing the original determination suffices if both replacements are available.
- If entry creates the entitlement and the task is to execute it, the input now includes $r$ and the target is $\lbrace r\rbrace$. The same record suffices. Measuring fidelity to the upstream determination would reinstate the first test.

## Can the roles be combined?

For simultaneous slots $j$ requiring distinct people, compute the response set $B_{jp}(i)$ above using candidate $p$'s own observations and powers for task $j$. For a slot with no review requirement keep the whole eligible pool. If each task depends only on its own occupant, put

```math
H'_j=\lbrace p\in H_j\mid B_{jp}(i)\ne\varnothing
\text{ at every record reachable for this assignment}\rbrace.
```

**Independent, reliable staffing is possible iff every subset of slots has at least as many distinct candidates in the filtered pools as slots.** Any successful allocation must use these pools by the intersection condition. Conversely [Hall’s theorem](organizations.md#filling-the-offices) gives an injection, and the response sets give a policy for each occupant. This proves both directions without assuming that every authorized person can perform the task.

In the binary example, let both people be eligible to record or review. If only the recorder retains the original determination, either person can review their own work. The two slots can also be filled by different people. Yet no independent correct review is possible if the second person sees only a potentially erroneous copy. Here the reviewer’s information **depends on who filled the other slot**, so filtering independently is invalid. Giving each reviewer access to the original restores feasibility. A second copy of the same erroneous entry does not.
