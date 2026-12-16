# A rulebook that can take a step

Proposal for [the next language revision](../NEXT.md). [Lantern Paths](../../experiments/turns/README.md) runs now. The [first implementation](../../experiments/steps/README.md) uses a Lean contract with checked signatures, single steps and in-memory replay. The notation below and broader interfaces are design sketches. An ordinary book keeps its current semantics.

## Why separate evaluation from execution?

The evaluator already keeps all successful grounds. A firewall analogy captures the appearance of many conjunctions testing a snapshot. It misses the difference between **filtering an attempt** and **describing its consequences**. In the [filing example](../../experiments/filing/office.book), a prohibited filing can enter the register. Deleting the attempt loses evidence of a breach. In a strict board game an illegal move normally leaves the position unchanged. Each is a policy a client should be able to express.

[Artikis, Sergot and Pitt](https://cer.iit.demokritos.gr/publications/papers/2009/artikis-TOCL.pdf#page=6) distinguish institutional power from permission. [GDL-II](https://cdn.aaai.org/ojs/7647/7647-13-11177-1-2-20201228.pdf) supplies a useful separation between moves, state changes and percepts. Use one engine for checking relational clauses. Let a declared execution policy interpret specific outputs.

| Alternative | Strength | Why choose a narrower starting point? |
|---|---|---|
| Encode a whole trace as ordinary facts | Good for retrospective review and comparing uncertain accounts | The author must supply or generate hypothetical events to ask what can happen next. |
| Infer actions and updates from names | Minimal first demo. The original Lantern Paths runner could read an ordinary book. | It reserved `turn`, `winner` and a `next ` prefix. A change of wording can break execution. |
| Replace the language with a state machine | Every question has an execution context | Pure definitions and historical findings acquire artificial initialization and persistence choices. |
| **Bind checked relations to an optional execution contract** | Rules remain inspectable. Different policies can use the same findings. | Requires explicit checks on the contract, transition outputs and any information that leaves the engine. |

## 1. Describe the state in types

Each contract is attached to a checked source and a pinned catalog. Resolve symbol and role references to typed handles before running anything. Only the adapter for the prototype uses reserved strings. Keep source spans for diagnostics and rendering. Reject hidden dependencies on terminals, a selected move or the state being written while computing the current menu.

Proposed declaration for [Lantern Paths](../../experiments/turns/lantern.book):

```text
Execution "lantern"
  policy strict play
  initial reading "Opening"
  state "turn"      exactly one    replace from "next turn"    by "move"
  state "lantern"   exactly one    replace from "next lantern" by "move"
  state "dark"      set            replace from "next dark"    by "move"
  controller "turn" using "player"
  choice "player" may "play" concerning "move"
  finish "winner" using "player"
```

`by` selects the column holding the chosen move. Removing it must leave exactly the roles and domains of the state relation, or require an explicit bijective role map. One provider per state relation. State inputs must be complete in version one. All varying inputs must be classified as state, event payload, per-run parameters or observations. No accidental persistence of a prior event. The static board remains fixed.

**The book determines the next player, victory and what persists.** In the prototype, permission to play is explicitly selected as the legal move relation. In a game where it conflicts with a prohibition, the author must define a resolved legality relation or request a conflict error. An ordinary duty or permission in an unrelated book cannot authorize an engine operation.

Proposed runtime boundaries:

```text
compile(book, contract)                 → machine or diagnostics
start(machine, reading, fixed evidence) → checked state
inspect(state, perspective)             → choices, terminal result or unresolved reasons
step(state, event)                      → rejected | blocked | committed
replay(start, recorded events)          → states, outcomes, observations and audit
solve(machine, objective, limits)       → policy and certificate | counterexample | incomplete
```

Version one should use a Lean structure over the compiled signatures. The contract checker must validate the following independently of the source wording.

| Check | Failure to reject |
|---|---|
| Relation signatures | Move role omitted, same arity with swapped roles, or two writes to an exclusive state relation |
| Data flow | A controller depends on a future effect, a candidate move silently becomes evidence of an act, or an unclassified varying input persists |
| Input completeness | A transition depends on the absence of an uncovered tuple or an unfinished register |
| Runtime invariants | Multiple controllers in a sequential turn, competing terminal outcomes, or an empty menu without an explicit end |
| Observation policy | A private reason, a different set of available buttons or a cache key reveals an unobserved event |

The internal evaluation reads the full state. The public view applies the observation policy **before** returning choices, labels, diagnostics or supporting facts to a player. An auditor can have a different view. Version one is deterministic and fully visible. A game can be played without a solver.

## 2. Commit one event atomically

1. **Validate the request.** Bind actor, move identity and typed arguments. Reject an invalid request before constructing a domain event. A rejected UI request may be logged separately. A recorded event under review is a fact even if the act was prohibited.
2. **Inspect the prior state.** Derive the acting party, permitted or prohibited acts, institutional authority, and closing conditions from the same snapshot. A strict game requires a settled legal move. An office may admit a recorded filing regardless of permission. Record the precise reason for an unresolved decision.
3. **Evaluate effects.** Use the prior state plus the selected event and fixed evidence. Derive institutional classifications, violations, resulting duties and candidate updates. No update reads another update as an already installed fact. Dependencies among derived candidates follow the normal checked stages.
4. **Validate the entire successor.** Match each effect to its event. Require types, key constraints, coverage and cardinalities. A complete empty replacement clears a set. Missing coverage blocks a replacement. A complete empty replacement of a required singleton is an error. Keep the old state on any failure.
5. **Publish and record.** Commit all updates together. Return the effective result, changed state, observations and source grounds. Record the input state, event ID, policy, edition and evidence revision needed to replay. Recheck terminal and menu conditions on the new state.

Version one uses replacement sets only. Persistence is a rule, as in `Keep old squares dark`. Introduce keyed inserts and removals later as a checked lowering to replacement. Reject competing writes to one exclusive field unless a declared resolver settles the tie. Reordering the file must preserve the result.

| Input | Admission | Effect | Normative assessment |
|---|---|---|---|
| Sun plays B at the opening | Accepted | Lantern at B, F dark, Moon to move | Authorized by the selected move rule |
| Sun tries A from F | Rejected by strict play | No board change | No automatic finding of misconduct |
| Jo files for Cy after release | Recorded by the example registry | Filing registered | Prohibited act recorded |
| Same act under a policy withholding institutional effect | Recorded | No registration | Prohibition can still apply |
| Evidence about appointment missing | Preserve the report | Block only decisions requiring unsettled authority | Show the missing key and allow later review |

The last two rows are alternative design cases. The office fixture implements the third. For a blocked institutional decision, append the report to the evidence log independently and leave the last settled institutional state intact. A retry must reuse the event identity. Reject conflicting payloads under the same ID. A correction gets its own reference to the earlier event. Replaying the same imported event twice must never spend a voucher or discharge a duty twice.

## 3. Keep four different records

| Record | Example | Review requirement |
|---|---|---|
| Evidence and audit trail | A notice was reported Tuesday, corrected Friday | Append the correction with the reporter and affected occurrence. Preserve raw claims and prior decisions. |
| Current state | Which orders are open? Which squares are dark? | Sufficient to compute authorized future questions with the declared summary and fixed inputs. |
| History relevant to a rule | Prior repetitions, one-use authority, elapsed periods | Update explicitly from the previous summary and event. Test against full replay. |
| Actor information | What the filer saw, requested and remembers | Determine indistinguishable choices without exposing hidden records or the solver's state ID. |

Store effective time separately from the time the system learned a fact. An assessment can then ask what was effective on Tuesday as known on Wednesday, or recompute Tuesday using Friday's correction. [Bitemporal history](https://martinfowler.com/articles/bitemporal-history.html) motivates these two axes. The certification horizon of a register and the effective edition of a rule are additional inputs. Equal clock values settle no causal order by themselves. Record an ordering fact, apply an explicit tie rule or retain alternative orders.

Keep a stable event log and an immutable decision revision. [W3C PROV-O](https://www.w3.org/TR/prov-o/#qualified-terms) provides a vocabulary for associating an activity with an agent, role and evidence. For this engine the minimum explanation includes the source edition, instance, clause, substitution, input references, witnesses, scope certificates and chosen effect. Link the decision to its replacement when a correction changes the result. A reference to the latest database alone cannot reproduce it.

### When can two histories be merged?

For a deterministic contract, fix the edition, environment and observations of interest. Two histories sharing an execution key must agree on the current answers in scope, terminal outcome, controller and legal menu. Each matching event must give the same observable result and successor key. These conditions imply agreement for each finite continuation by induction on its length. For an audit of who acted first, keep the original paths even when execution can share a state. Never use an execution key as an actor’s information key.

The [repetition probe](../../experiments/limits/history.py) separates the two histories below.

```text
A B A B A    same choices now    B gives a third B and permits a claim
A D A D A    same choices now    B gives a first B and no claim
```

The current visit count is identical. The rule needs information about *other* positions. The [FIDE 2023 text, articles 9.2 and 9.6](https://handbook.fide.com/chapter/e012023) gives a real design target. Repetition depends on whose turn it is and move possibilities, including special rights. A claim based on an intended move needs a preview without committing the move. An automatic ending is a separate result. The four-square test covers only visits to the current square and a simplified claim policy.

Keep an explicit repetition key distinct from the full execution key. Adding history counters to the repetition key would make a repeated position look new. Omitting those counters from the execution key can grant or suppress a future claim. [Lamport and Merz on auxiliary variables](https://lamport.org/pubs/auxiliary.pdf) motivate retaining just the history a refinement requires. A summary that affects legal choices must be checked as part of the execution state.

## 4. Define what a solver is allowed to conclude

* **Finite, deterministic, perfect information.** First replay all 289 Lantern positions, 295 moves and 71 terminals. Verify all 78 plays including undo and the winning openings. Keep backward induction for acyclic games. Generate only the requested successor during ordinary play.
* **Cycles and draws.** A cycle alone determines no outcome. Require an objective and an explicit infinite-play policy. For a complete, finite, alternating two-player graph with disjoint win terminals, draw terminals and infinite play scored as a draw, grow each player's winning region from their win terminals. Add their nonterminal positions with some winning child and the opponent's nonterminal positions with all children winning. Require a nonempty menu at every nonterminal. The residual region admits avoiding defeat for both sides. Store a decreasing rank for win proofs and an avoiding choice for each side in the residual region. See [reachability games and attractors](https://logic.rwth-aachen.de/files/LS-WS19/chapter1-2up.pdf#page=11). A truncated search returns incomplete. It cannot certify a residual draw.
* **Private information.** Build on [Strategy.wins_iff](../../Law/Strategy.lean) and the [handoff experiment](../../experiments/handoff/README.md). An action must be uniform over the actor's indistinguishable histories. Define whether the actor remembers its own actions and reports. A choice list can itself leak a hidden fact. Either identical visible menus are required within an information set or the protocol exposes common attempts and models private acceptance separately.
* **Simultaneous choices.** Each actor selects from the same prior snapshot. Resolve the joint action once. If encoded by consecutive internal choices, the second participant must never see the first choice before committing. Test with two sealed bids and reverse the enumeration order.
* **Chance.** Require a declared finite distribution with nonnegative exact rational weights summing to one per chance node. Keep chance distinct from a list of plausible readings and from an adversarial choice. A guarantee across all outcomes and maximum expected payoff answer different questions. Require the caller to name the objective. Defer mixed strategies and equilibrium search to a separate solver.

[OpenSpiel's game interface](https://github.com/google-deepmind/open_spiel/blob/master/open_spiel/spiel.h) illustrates distinct operations for information states and joint actions. [Ludii's game logic guide](https://ludii.games/downloads/LudiiGameLogicGuide.pdf) suggests reusable movement descriptions. Put adjacency, connected regions, capture, occupancy and scoring in game libraries. Keep event identity, state replacement and evidence in the shared contract.

## 5. First implementation sequence

1. Extract the evaluation of one position from [Explore.lean](../../experiments/turns/Explore.lean) into an experimental Lean module. Add a typed contract and an adapter for the existing Lantern convention. Do not change the book parser. Prove or differentially check that a single step produces exactly the old outgoing edge and leaves unrelated positions untouched.
2. Bind the same interface to a fictional register. Replay the [four filing readings](../../experiments/limits/README.md) and add a separately checked rule for institutional validity. Verify prohibited but effective, prohibited and ineffective, and uncertain authority cases. Require equal results under consistent role and relation renaming. A second hard-coded runner fails this test.
3. Add a per-position execution path, history summary and draw outcomes. Cross-check the repetition fixture against all 24,091 prefixes. Demonstrate a game too large for the prototype's 4,096-state exploration limit by playing and replaying a bounded sequence without whole-graph enumeration.
4. Add observations and compare against the existing filing and handoff policies. Only then settle the syntax for the execution contract. Use an English and Hebrew reader exercise to test whether authors can predict what persists and which information each actor receives.

For full chess or Go, specify an edition and boundary first. Separate board legality, game termination and competition procedure. Require an independent move generator or replay corpus, illegal move tests, history-sensitive endings and source-to-rule traceability before claiming completeness. A playable prefix and a solved toy game each leave these obligations open.
