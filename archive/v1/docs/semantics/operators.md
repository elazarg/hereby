# What should reasoning libraries share?

**Share the way a question passes from one stage to the previous stage. Let the library specify what the stage means.** In the [handoff experiment](../../experiments/handoff/README.md), two people can each know a fact while one is unsure whether the other knows it. A registrar can also guarantee a filing by making silence informative. Neither question has an answer in a table of duties alone.

These examples justify composable operators in Lean. They give little evidence for adding modal keywords to the book language. Books already describe who owes a filing, when it counts and which reports are visible. The client must still say who controls a decision, which replies can occur and what an actor can observe. Those choices differ even between the two existing solvers.

## The common part

In [Law.Modal](../../Law/Modal.lean), a `Test Y` is a Boolean question on values of type `Y`. An `Operator X Y` takes that question and returns a question on `X`. This direction lets a caller start with the desired result and ask what would establish it.

```lean
-- outer : Operator X Y, inner : Operator Y Z, goal : Test Z
(outer.comp inner).eval goal x = outer.eval (inner.eval goal) x
```

Two laws survive composition. **Strictness** means the constantly false goal never succeeds. **Monotonicity** means a success still holds if the goal is weakened pointwise. The library supplies proofs when it defines a new operator. These two laws alone say nothing about who may act, whether a world is admissible, or whether an agent's beliefs are true.

| Operator | Input to the resulting test | When the test succeeds |
|---|---|---|
| `possible reach` | One state | Some reachable successor satisfies the goal. |
| `necessary reach` | One state | At least one successor exists and every successor satisfies the goal. |
| `bySignal worlds see` | One observation | The observation occurs and all matching worlds satisfy the goal. |
| `knows worlds see` | One world | The world belongs to the model and all worlds with the same observation satisfy the goal. |
| `r.force` | A family of possible worlds | Some enabled policy produces a whole successor family satisfying the goal. |

Both reachability operators fail on an empty list. Consequently negating possibility of failure would give a different answer from `necessary` at a dead end. Model a refusal, timeout or dropped message as an actual successor if it can happen. An empty successor list for a move means it is unavailable.

## Who knows what?

The observation belongs to the observer. The proposition belongs to the world. Keeping the world as the input to `knows` makes nesting meaningful even when the observers' signals have different types.

```lean
let office := knows worlds (registrar ack)
let clerk := knows worlds (fun w => (today w).signal)
let p := World.cyReleased
let a := (office.comp clerk).eval p actual
let b := (clerk.comp office).eval p actual
```

At a point in the model, `knows_at` identifies the result with asking `bySignal` about that point's observation. The latter implements the existing [strategy query](../../Law/Strategy.lean). The theorem `factive` proves that knowledge entails the proposition. A point outside the model fails even if its signal matches.

[The client](../../experiments/handoff/Check.lean) defines “both know” by conjoining two operators and proving the two laws. It also defines “knows whether p” as knowing p or knowing its negation. This second construction **fails both laws**. In the absence of a report Jo knows whether an always-false proposition holds. Weaken that proposition to “Cy released the claim” and Jo may no longer know whether it holds. The result is still an ordinary test, so the registrar can ask whether Jo knows the answer. Requiring every reasoning operation to meet the positive operator contract would exclude this useful question.

## Who chooses the next move?

[Round](../../Law/Modal/Intervention.lean) gives a signal projection, a finite menu and a list of possible successors for each world and move. A policy maps signals to moves. It must work at every world in a nonempty input family. The search collects **all** successors of the chosen moves before continuing.

```lean
-- A pointwise goal must hold after every reply.
(r.force.comp (necessary id)).eval goal worlds

-- Filing needs one further uniform choice over all final rows.
((relay p).force.comp (inquiry p).force).eval Law.Strategy.wins worlds
```

In the second query one registrar policy determines the entire family seen by the inquiry stage. One inquiry policy then determines the family of filing rows. Jo must be able to choose one successful filing per final observation. Solving the inquiry separately for each hidden delivery outcome would grant Jo information the protocol withheld.

The continuation determines what success on a family means. `force` alone makes no promise that an arbitrary test of a list checks every member. The following results are proved for the executable search.

- `force_iff` identifies success with existence of an enabled signal function producing a family that passes the continuation. Only reachable signals constrain the function.
- `force_comp_iff` shows that two successive choices admit one pair of policies fixed in advance, even when the two actors observe different things.
- `force_all_iff` specializes this to a pointwise goal and quantifies universally over every possible reply to the chosen move in every world.
- `witness_iff` and `witness_sound` ensure a plan is returned exactly on success and certify its availability, full outcome list and successful continuation.

## How far does this unify the existing solvers?

| Existing query | Connection | Boundary |
|---|---|---|
| [One observation and one choice](../../Law/Modal/Strategy.lean) | `Strategy.force_iff_wins` proves that using each row's successful moves as the enabled moves agrees with `Strategy.wins`. | The existing search for a common move in each observation class avoids enumerating complete policies. |
| [Bounded inquiry](../../Law/Modal/Procedure.lean) | `Procedure.advance` composes possible choice of an available question with necessary success after its replies. `reach_iff` proves equivalence to `Solvable` for both goals and every bound on live states. The existing `Procedure.exact` connects the same specification to `within`. | The reviewer sees the reply and has the entire remaining information state. The procedure must have records and each remaining step must have a nonempty reply alphabet. |

[Protocol preparation](../../Law/Protocol.lean) checks the initial conditions. The proofs show they persist across reachable replies. A test deliberately bypasses validation and supplies a step with no replies. The original universal test can succeed vacuously there. The composed operator rejects that step.

## Scope and open gaps

This is a finite query library. It leaves the book checker, grammar and legal statuses unchanged. The client specifies a shared plan, fixed stages and observation functions. Remembered actions or reports must be carried explicitly. Giving a signal an unjustified field can disclose a private fact. The library cannot determine which observations an institution actually permits.

With m menu entries and s distinct signals, the round search enumerates m to the power s assignments before filtering. It is a reference implementation for small models. A larger application would need to exploit structure or validate externally supplied strategies. There is no built-in probability model, unbounded iteration or general syntax for importing new logics into a book.

The handoff test can hide the choice of resend policy from Jo by combining the possible outcomes of two plans. Jo then loses the guarantee even with reliable delivery. A harder case would give the actors conflicting assumptions about which policies are possible. A book-level interface would need to say which evidence may determine those assumptions and how a failed guarantee should be explained.
