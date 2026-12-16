# Memory, retrieval and capacity for a decision

Fix a person, a time, a task and available assistance. The question here is what performances are possible under those conditions. A person's actual choice, their [power to bind someone](roles.md), and a legal determination of capacity are separate observations. The distinction draws on [decision-making capacity](https://plato.stanford.edu/entries/decision-capacity/) and the [distinction between mental and legal capacity](https://documents.un.org/api/symbol/access?l=en&s=CRPD%2FC%2FGC%2F1&t=pdf#page=3). The examples are mathematical models of particular abilities.

## Where did information go?

Let $h$ be the sequence of local signals and acts so far. Include clock readings only when experienced. In a deterministic model let $m(h)$ be an internal store, $c$ a cue and $u(h,c)=r(m(h),c)$ the accessible information. The store evolves by $m(hz)=\delta(m(h),z)$ on an additional input $z$, including the act of retrieval if it changes the store. The same equations describe a searchable archive. In a case with changing personnel a record may persist across a change of individual.

- [Perfect recall](https://www.cs.cornell.edu/home/halpern/papers/sbfull.pdf#page=9) of this local history requires $h$ recoverable from the present state. A stored distinction can still be inaccessible to a specified cue.
- For a fact $b(h)$, retention means $b$ factors through $m$. Access under a fixed cue means it factors through $u(\cdot,c)$. The second implies the first. A store holding two bits with a cue exposing only the first separates them.
- With a set of cues, access to a fact by **one** suitable cue and access after a sequence of queries differ. Reading either bit once cannot settle parity. Reading both suffices if the first read preserves the second bit and the first answer is remembered.

Sending information to a later self is the [communication problem](communication.md#exactly-how-much-must-be-communicated) with memory as the message. A dated document or another witness can supply side information. If retrieval takes time or changes the available evidence, use an [inquiry policy](inquiry.md).

## How much memory is enough?

Fix an input alphabet and a required answer $a(h)$ at every finite history. It may itself be the vector of answers to all currently possible queries. Include an unavailable answer if the task calls for one. Define

$$
h\equiv k\quad\Longleftrightarrow\quad
a(hw)=a(kw)\text{ for every finite continuation }w,
$$

including the empty continuation. **The least number of states of a deterministic store with a fixed update and readout is the number of equivalence classes.** Equal stored states stay equal after every continuation and must give equal answers. Conversely store the class of $h$ and send it to the class of $hz$ on input $z$. This is well defined by applying the test to continuations beginning with $z$. The empty continuation gives the readout. This is the [Myhill–Nerode argument](https://web.stanford.edu/class/archive/cs/cs103/cs103.1256/guide_to_myhill_nerode) for the [smallest sufficient summary](interfaces.md#what-may-stay-hidden).

For example, before an inquiry asks which incident happened first, all files might display just “pending”. They cannot share a state if the same later query would require different answers. A static summary of the current display misses this lower bound.

## Capacity as a family of feasible tasks

For a task let $A(h)$ give acceptable responses on each test history. Let $\Pi$ be the set of feasible response policies under the stated memory, time, assistance and communication constraints. An example takes all stores with at most $k$ states, specified available cues and at most $b$ retrievals. Capacity in this model means

$$
\exists \pi\in\Pi\quad\forall h,\qquad\pi(h)\in A(h).
$$

Choosing a different strategy for each hidden history would grant access to the answer. For all policies on a given view this reduces to the [dependence test](constructions.md#1-dependence-on-a-view). Restricted policies add a genuine constraint. Compare two supports by inclusion of the tasks they enable. Neither a single success nor a single mistake identifies that set.

| Ability under examination | One task across variations |
|---|---|
| Understand | Match differently worded descriptions to the same specified consequences and distinguish changed consequences |
| Retain | Answer the same question after a specified delay and intervening signals |
| Apply to oneself | Identify which described consequences affect the person under varying role assignments |
| Weigh | Select a maximal option under the person's own stated comparison as options vary |
| Communicate | Convey each possible intended choice through the available medium so the recipient can recover it |

Supplying a readable summary can change retention requirements. An alternative output channel can remove an expression barrier. Neither intervention changes the person's preferences by definition in these examples. Requiring one feasible policy across several tasks is stronger than checking them separately when they compete for resources. No assessment of legal status or of the wisdom of the choice follows from this model alone.
