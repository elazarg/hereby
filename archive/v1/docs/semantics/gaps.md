# Where does a concept change meaning?

Assessment of `main` at `c6dfb48`, 15 December 2026. The subject is the [book language](../../Law/README.md), including its public Lean interfaces. Earlier prototypes and the [alternative semantics](README.md) supply comparisons. The new tests are development examples written with the implementations in view.

**The strongest common abstraction is a relation with named roles, evaluated in a stated context. The weakest point is what another component may infer from the presence or absence of a tuple.** A missing tuple can mean that an output was renamed, a history ran out, or a complete search found no applicable clause. Those have different consequences for a negative premise.

**Follow-up.** The two substitution failures below are now regression tests. The current language also checks [coverage for negative premises](../../Law/README.md#contracts-for-negative-premises). [Positive books](../../Law/BookSupport.lean) have an optional derivation certificate. The [filing experiment](../../experiments/filing/README.md) adds an observation-dependent strategy query in Lean. The original cases and assumptions remain here for comparison.

The [two-actor follow-up](../../experiments/handoff/README.md) tests private observations, lost replies and a paid inquiry. The [shared operators](operators.md) recover the one-step strategy test and bounded procedure search under explicit assumptions. A client still has to justify who sees which facts and what the participants can assume about one another's choices.

[Trial 23](../../trials/23/RESULTS.md) tests these distinctions on a wider collection. A reviewer caught a missing inequality between two people who had different roles. Two additional probes, descent and Go liberties, required following links beyond a chosen depth. Neither recursive attempt passed the frozen layer checker. Both now run unchanged in the [live follow-up](../../experiments/induction/README.md), which also tests same-domain input pairs across the corpus. [Applicability conditions](../../experiments/applicability/README.md) now let an author state a limit once for an entire definition and test how it affects a concrete query.

The [language design review](../../experiments/composition/README.md) tests helper extraction across 89 books and reproduces two further failures involving register consumers and coverage across readings. It also examines which numerical expressions would remove the most workarounds.

## What counts as uniform handling?

Consider Ada's promise to Cy that she will refrain from transferring parcel P to Ben. The buyer, promisee and person with power to release the promise can all matter. Asking whether Ada can comply permits a smaller answer than asking who can release her.

For each proposed representation, specify a question, the context held fixed and the changes a client is allowed to make. Apply three tests.

1. **Rename or refactor.** Does a fresh name, an extracted helper, a translated page or a different provider preserve the answer under the same assumptions? Compare bindings and grounds too when the client needs them.
2. **Change one relevant fact.** Can two cases agree on the available summary but require different answers? If so, the client cannot recover that answer from the summary alone. This is the [recoverability criterion](../../experiments/semantics/Distinguish.lean).
3. **Remove a precondition.** What happens with missing evidence, a coverage gap, an empty family, or an incompatible provider? Check that each consumer can distinguish an unavailable answer from a negative answer where it matters.

The first test detects accidental differences. The second identifies distinctions worth preserving. The third locates assumptions that need enforcement. A policy choice such as counting reports separately can legitimately change an answer. Its author and scope should be visible.

## Two failures of substitution

These examples describe the original behavior at `c6dfb48`. [Boundaries.lean](../../experiments/uniformity/Boundaries.lean) now tests the repairs.

### 1. An ordinary name becomes a norm

A clerk must send a file when requested. The only two choices are to send it or abstain. Change just the result name in `fulfilled as "sent"`.

| Fulfillment name | Clashes if sent | Compliant choices |
|---|---:|---:|
| `sent` | 0 | 1 of 2 |
| `receipt recorded` | 0 | 1 of 2 |
| `[must not] send` | 1 | 0 of 2 |

[Definition.expand](../../Law/Book/Syntax.lean) copies the duty arguments into an ordinary result with the supplied name. [Action.ofAtom?](../../Law/Actions.lean) recognizes the resulting name and arguments as an encoded prohibition. [Audit and planning](../../Law/Audit.lean) both consume it. The author never wrote a prohibition. This is reachable through the ordinary book reader.

**Repair criterion.** Reserve action encodings wherever plain result names can enter, or distinguish actions structurally from named predicates. A fresh ordinary name must preserve the plan table or give a declaration error. Test both local and imported fulfillment, register effects and all five statuses. Keep the existing tests for target and time slots. **Current result.** The reader reserves all twenty action headers. The last row is rejected at declaration time.

### 2. A calculation can answer a different contract

In a custom Lean catalog, retain the shares calculation key and change its declared output from `executed` to `completed`. Ask for instructions missing from that output. In the second [shares reading](../../examples/shares.evidence), the trace contains `executed(gift)` and also marks the gift missing. The control using the installed contract records execution alone.

[calculation](../../Law/Book/Compile.lean) selects an evaluator from the global [calculation list](../../Law/Library.lean) by key. [Plan.initial](../../Law/BookRun.lean) exposes results under the declared names. The unchanged evaluator emits an undeclared hit. A negative test of the renamed output then succeeds. This affects custom catalog authors. The stock CLI uses the matching contract.

**Repair criterion.** Bind the evaluator to its contract in the supplied catalog or verify the complete contract against the registered one before role substitution. Reject undeclared, ill-typed or out-of-domain hits before making any negative inference. Include changes of slot order and omitted outputs in tests. Checking emitted hits alone cannot detect an evaluator that silently omits a valid row. That needs a specification of the calculation. **Current result.** The checker compares the complete registered interface before rebinding. Execution checks emitted tuples before exposing any output.

## Which concepts already compose?

The tests below call the installed book evaluator. They separate the information needed to **decide**, **explain** and **revise** a result.

### Support, witnesses and order

[Compare.lean](../../experiments/uniformity/Compare.lean) varies seven facts in the [association book](../../examples/panel.book). A claim, notice and jurisdiction are required. Either of two orders can be issued and in force. Its issue and force must concern the same order.

The test grounds the compiled positive clauses, keeps the clause label, assignment and conclusion as the source of each ground, then feeds the rules and true inputs to [Support.derive](../../Law/Support.lean) in both scan orders. **All 128 readings agree on the multiset of derived hits** with [Layers.run](../../Law/Layers.lean). Seven impose reimbursement. In one, two orders establish the obligation and the client derives one reimbursement hit.

This supports sharing the meaning of positive application. The comparison shares parsing, binding and grounding. It tests neither those operations independently nor a general equivalence theorem. The adapter rejects negative tests, comparisons, views, calculations, registers, final rules and inputs lacking closure. The original comparison used acyclic definitions. The live reader now uses the same support engine within a positive inductive definition.

[Law.Support.forward_iff](../../Law/Support/Ordered.lean) now gives set equality of applicable grounds for positive programs meeting the order condition. [Certificate.hit_iff](../../Law/BookSupport.lean) connects a successful per-reading replay of the book hits to finite support. Neither proves the translation into ground rules. Adding negative tests requires specifying which completed relation each negative premise observes.

### Who holds a claim, and what happens after breach?

The [transfer book](../../experiments/uniformity/transfer.book) implements the [promise example](rules.md) with two independently releasable promises. Only the named holder can release their own promise. Filing is effective exactly when the seller has transfer power. All other conditions are stipulated. This is a fictional policy.

| Promises | Release | Power | Compliant to file? | Title passes if filed? | Whose claim is breached by filing? |
|---|---|---|---|---|---|
| Cy | None | Yes | No | Yes | Cy |
| Di | None | Yes | No | Yes | Di |
| Cy and Di | Cy | Yes | No | Yes | Di |
| Cy | Cy | Yes | Yes | Yes | Nobody |
| Cy | None | No | No | No | Cy |

The test checks all 64 combinations of promise subsets, release subsets, power and filing. With two surviving promises the planner reports one failed action with two supporting bindings. The failure alone cannot tell a reviewer whose release would suffice. The live relation retains each holder. Ben is always the target of filing.

The first two rows expose a difference in what “grounds” means. The earlier [Questions.agree](../../Law/Questions.lean) query for grounds compares the prohibition tuple and rule label. It reports agreement. The planner's grounds include the binding of the holder. The test also checks that asking the earlier evaluator for the tuples of `breach against` distinguishes the rows. When the identity matters, expose it in the relation being queried.

**Design consequence.** Keep an occurrence, its actor and target, the parties to a legal position, and the person empowered to change it separately addressable. A particular library may equate two roles by rule. The test needs no universal rights operator. It assumes at most one promise per holder for this transaction. Two promises to Cy with different release terms would require another key.

### When should priority take effect?

The [archive book](../../examples/compatibility/archive.book) distinguishes a proposed permission from a prevailing one. The comparison adds two queue rules, one based on each. The four original readings give identical queue decisions. Raising the review hold above the permission changes only the fourth reading. Permission disappears, the proposal still exists, and only the first queue rule fires.

This separates three legitimate operations.

- [Fallback](../../Law/Review.lean) suppresses a redundant justification for the same result. Its theorem preserves the result set.
- [Highest rank](../../Law/Library/Priority.lean) selects all maximal candidates for a question. A later rule can depend on that selection.
- The [support experiment](../../experiments/support/Norms.lean) filters the answer to a final query. That cannot undo a consequence already drawn from the raw grounds.

Declare which relation each downstream rule consumes. A queue for review of proposals and a queue for implementing decisions have different purposes. Choosing a single global precedence rule would lose this distinction.

## Remaining gaps by concept

The last column gives a check an implementation should pass or a decision an author still owes the reader. These are design recommendations. Links identify the current mechanisms and evidence.

### Facts, uncertainty and scope

| Concept | Current guarantee or limit | Discriminating check |
|---|---|---|
| Proposition and judgment | A [record](../../Law/Alternatives.lean) binds one Boolean per supplied tuple. [Testimony](../../Law/Testimony.lean) adds source, dates and withdrawal. Its [support adapter](../../Law/Support/Testimony.lean) gives four evidence states. | Withdraw one of two independent attestations. Keep support from the other and distinguish a missing report from an explicit denial. A possible reconstruction alone supplies no testimony. |
| Negative condition | A missing queried raw fact errors unless declared complete. A finished [layer](../../Law/Layers.lean) tests membership. A negative guard on a derived result means lack of derivation. | Require an explicit denial, closed extension or coverage argument before translating lack of support into a substantive negative. See the history example below. |
| Account and vote | [Fields](../../Law/Fields.lean) form products. Listed readings can preserve correlations. [Across](../../Law/Across.lean) counts a tuple once per reading and books restrict majority to listed readings. | Duplicate a witness, then duplicate a listed account under a new name. Only the latter can change a majority. Require an account membership policy for decisions by vote. |
| Shared judgment | A joint reading keeps cases correlated. Separate summaries may erase that dependence, even if every pair of answers is retained. | Compare [one interpretation applied to two cases](composition.md) with two independent choices. Preserve the joint relation through comparisons where the interpretation is shared. |
| Quantifier and identity | [Anchors](../../Law/Anchors.lean) checks origins of hidden witnesses through helpers. Same-domain participants can still be exchanged by a mistaken author. | Swap buyer and holder, then move a witness across the reading boundary. Use asymmetric cases distinguishing one common witness from different witnesses per reading. |
| Empty and unresolved families | [Register.blocked](../../Law/Register.lean) stops all final decisions on one pending check. Testimony has `noAccounts`. Generic [pairwise agreement](../../Law/Questions.lean) is vacuous on an empty list, while `costReport` rejects it. | Keep no admissible reading, pending observation and settled zero support distinct at adapters. A more local gate needs a dependency argument covering negative guards and account selection. |

### Time, acts and consequences

| Concept | Current guarantee or limit | Discriminating check |
|---|---|---|
| Event identity and time | [Occurrences](../../Law/Library/Occurrences.lean) joins by act ID and purpose. [Time guards](../../Law/Relations.lean) compare numerical instants. [Opposition](../../Law/Audit.lean) compares exact typed values. | Two distinct events can share an instant. Two labels can denote one instant. Declare whether a norm addresses a specific label, an instant or an interval before normalizing dates. |
| Persistence and change | [History](../../Law/Library/History.lean) starts inactive and an end wins a tie. [Shares](../../Law/Library/Shares.lean) uses the opening balance of each batch. Earlier [event programs](../../Law/History.lean) fold an ordered list. | Reverse two simultaneous actions. Require an explicit order, tie rule or proof of order independence for each effect. Specify what later corrections reopen. |
| Intention, permission, duty and power | [Actions](../../Law/Actions.lean) distinguish five statuses. [Orders](../../Law/Library/Orders.lean) separately requires power, issue and current force. A name such as “may sign” in a plain relation carries no audit semantics. | Preserve a permitted but ineffective act and a forbidden but effective act. Change standing to release without changing the target of performance. |
| Fulfillment and breach | [Fulfillment](../../Law/Book/Syntax.lean) joins routes to a duty tuple. Planning assumes those routes exhaustive. A failed candidate is evidence about a hypothetical bundle. | Distinguish an unperformed duty before expiry, a violation after expiry and a separate remedy. Require grounds for the remedy and a time or closure condition for breach. |
| Direct clash and joint feasibility | [Trial 21](../../trials/21/RESULTS.md) separates typed oppositions within a stage from infeasibility over declared bundles. Express permission need not be exercised. | Preserve the notice example with zero clashes and zero compliant plans. Relaxing one row constraint need not simulate repeal of a rule that other rules depend on. |
| Feasibility and agency | [Planning](../../Law/Audit.lean) varies performance fields on one background. [Procedure](../../Law/Procedure.lean) seeks knowledge or a permitted endpoint. [Menus](../../experiments/trial/information.md) asks what action can guarantee success. | Give the actor a costly observation and a deadline. Vary whether the answer is visible and whether the actor still has enough resources to act. State who controls each choice. |

### Composition, accountability and reuse

| Concept | Current guarantee or limit | Discriminating check |
|---|---|---|
| Typed provider | [Imports](../../Law/Interfaces.lean) check declared roles and allow certain inputs to come from rules. [Columns](../../Law/Columns.lean) checks single-valued raw findings. A computed relation needs its own guarantees. | Substitute a provider returning two values for one key. Require the same cardinality and coverage obligations at each supported boundary. |
| Resource and quantity | [Balance](../../Law/Balance.lean) charges once per listed trigger and errors on overdraft. Shares rejects overdrawn sender batches and carries balances forward. | Keep total supply fixed while swapping recipients. Test identity, unit, allocation, failure policy and timing in addition to conservation. |
| Source and explanation | [Hits](../../Law/Relations.lean) retain a final clause, binding and conclusion. [Grounds](../../Law/Support.lean) name direct prerequisites. An across-reading tuple alone carries neither. | Remove a premise shared by two proofs, then one exclusive to the first. Recompute which conclusions survive. A common final label does not establish a common proof. |
| Authority and edition | [Surface recovery](../../Law/Hebrew.lean) fixes source syntax under one [edition](../../Law/Edition.lean). Global names limit repeated imports. Clause labels alone supply no applicability or amendment policy. | Replay a decision under the old catalog after a library change. Distinguish correcting evidence, amending a rule and reopening an earlier decision. |
| Disclosure and continuation | [Machines](../../Law/Continuations.lean) and [routes](../../Law/Routes.lean) test future replies under fixed menus. Matching current decisions can lose distinctions needed for corrections or review. | Add a permitted correction or a request for a reason. Recheck which states can be merged and which facts the receiving office may learn. |

## Three boundaries that matter today

[Boundaries.lean](../../experiments/uniformity/Boundaries.lean) also checks three differences that have defensible interpretations. Each needs a clear contract at the point of use.

- **History coverage.** In the original [mandate](../../examples/mandate.book) experiment, Tuesday and Thursday both passed an unguarded negative test even though coverage ends Wednesday. The current checker requires the matching `"covered"` guard. Only Tuesday passes. Use the positive inactive status when an established lapse is required.
- **Cutoff scope.** At day one, a day-two delivery in the raw file coexists with certified absence so far. A downstream rule reading raw facts can see that delivery. [Handoff.scan](../../Law/Handoff.lean) bounds the register question only. With insufficient coverage both downstream rules wait. An as-of decision over the whole file needs a visibility policy like the two clocks in [testimony](../../Law/Testimony.lean).
- **Performance evidence.** Direct `did send` data and an explicit fulfillment route through `did dispatch` give the same two plan outcomes. A derived `did send` alone appears in ordinary execution but planning rejects the query. The explicit route tells the planner what counts as complete performance. Accepting arbitrary derivations without such a commitment would be unsafe for absence tests.

## Original recommendations

1. **Protect names and calculation contracts.** Turn the two failing substitution examples into rejection or invariance tests. Preserve the positive controls. This is the smallest change with a direct effect on wrong answers.
2. **State what licenses negative use.** For each exported relation, identify the key, scope, producer, closure condition and whether a missing tuple means false, unsupported or pending. Start with history and register consumers. A small interface check may suffice before changing the language.
3. **Make the consumer's question explicit.** Keep candidate and prevailing positions separate, then trace prerequisites through projections and summaries. Test removal of one holder, report or source. Prove the positive fragment agreement before extending it to negation or defeat.
4. **Test a combined case.** A filing is owed to two people. One can release their claim. A delayed report affects what the filer knows. A single remaining credit buys either an inquiry or a filing. Ask for the outstanding positions, effect of a forbidden filing, available evidence and a guaranteed strategy separately. Vary the budget and the release independently. This would test whether the existing libraries compose without adding a general rights or procedure operator.

## Replay

Run from the repository root. The additional checks run after the numbered trials in `bash check.sh --live`. To run them separately, use the commands below.

```sh
bash experiments/check.sh
./lawbook run experiments/uniformity/transfer.book
```
