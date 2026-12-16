# From an event to an observer

An event can leave a trace without anyone intending to communicate. A speaker can convey a message about an event they never witnessed. A person at one date can leave a record for their future self. The same mathematics covers the recovery of information in all three cases.

## Observation, assertion and reception

An occurrence is an edge $h=(s,e,t)$ with $t\in U(s,e)$. A possible history can include many such edges. In a deterministic model the observer $p$ receives a signal $z_p(h)$, possibly the same null signal for many events and for no relevant event. For delayed observation let $z_p$ depend on the history up to inspection, including surviving traces and intervening changes. An event property $b(h)$ is recoverable from a signal iff it is constant on equal signals. A perceived signal can identify that something happened while failing to identify the actor.

A communication can have additional stages. With the history argument suppressed, write

$$
z\ \xrightarrow{\ \sigma\ }\ m\ \xrightarrow{\ L\ }\ y,
\qquad (y,r)\ \xrightarrow{\ d\ }\ x .
$$

The sender's information $z$ can include [belief and memory](belief.md). The sender selects a message $m$. The channel delivers $y$, possibly silence. The recipient uses other information $r$ to produce a response $x$. For uncertain transmission let $L(m)$ be a set of possible receptions or a probability law. A report, its delivery, opening it, and [admitting it for an issue](adjudication.md) can be different events.

For an assertion with content $P\subseteq S$ at the time of sending, truth is $s\in P$. One model of sincerity requires the sender's belief possibilities to lie in $P$. A message can be sincere and false. Fidelity of delivery concerns whether $y$ recovers $m$. Successful understanding concerns whether the recipient recovers the intended $P$, which may depend on context. Acceptance concerns the recipient's subsequent beliefs. Perfect transmission entails none of truth, sincerity or acceptance. An incidental trace needs no attribution of intent.

## Exactly how much must be communicated?

Fix finite sets of histories and possible answers. At history $s$ the sender has $z(s)$, the recipient has $r(s)$ and acceptable answers are $A(s)$. The sender sends one noiseless message $c(z)$ without knowing anything else. For a given $c$, some decoder succeeds everywhere iff for every realized pair $(m,i)$,

$$
\bigcap_{s:\ c(z(s))=m,\ r(s)=i} A(s)\ne\varnothing .
$$

This is exactly the [dependence test](constructions.md#1-dependence-on-a-view). A decoder must choose from each intersection and any such choices suffice. With noise use all histories that can give the received pair. The test also shows when no message can work, even if the sender transmits everything they know.

**Unique answers.** Write $A(s)=\lbrace a(s)\rbrace$. Join two sender signals by an edge if they occur with the same recipient information but require different answers. Allow a loop. A loop means impossibility. Otherwise the fewest messages is the graph's chromatic number. Endpoints of an edge must receive distinct messages. Conversely a proper coloring makes the required answer unique given color and recipient information. This is a finite, single-use version of [zero-error coding with side information](https://arxiv.org/abs/2211.03649). With multiple acceptable answers, pairwise checks can fail. The three sets $\lbrace1,2\rbrace,\lbrace2,3\rbrace,\lbrace1,3\rbrace$ intersect pairwise but share no answer.

**Timing.** A witness sees two binary features with all four pairs possible. Later a questioner selects one of the features. To answer either question from a previously sealed record requires four messages. Any two pairs differ at a coordinate the questioner might select. If the witness knows the question before encoding, two messages suffice. This is also a [memory lower bound](capacity.md) when the sender and recipient are the same individual at different dates.

## When only performance matters

For finite probabilistic signals suppose $y$ is obtained from $z$ by a fixed stochastic channel independent of the underlying facts given $z$. A recipient observing $z$ can simulate that channel and then any randomized response to $y$. Thus every attainable distribution of responses conditional on facts remains attainable, so optimal expected payoff cannot increase through this loss of information. This is the elementary direction of [Blackwell's comparison of experiments](https://tamuz.caltech.edu/teaching/info.pdf). The simulation presumes time, randomization and the ability to implement the response. A simpler display can help a [bounded recipient](capacity.md) even when it discards detail.
