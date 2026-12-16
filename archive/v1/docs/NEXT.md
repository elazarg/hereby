# What should the language remember?

See the [current semantic audit](semantics/limits.md) for the implementation status and [quantified questions](../experiments/quantification/README.md) for evidence bounds, explicit nonemptiness, nested reading questions and stage isolation.

Design proposal, 16 December 2026. The baseline is `a6fdb2f`. [Reproduce the four probes](../experiments/limits/README.md) · [Execution and game design](semantics/steps.md) · [Existing semantic studies](semantics/README.md)

**Keep the checked relational language. Add explicit identities and evidence requirements at its boundaries. Give actions a separate, optional interpretation as state changes.** The first implementation should let us trace which order a delivery satisfies, which missing receipt prevents a negative answer and which fact changes after an event. All three should be visible in the reader.

The [earlier agenda](DESIGN.md) asked which distinctions deserve language support. The following recommendations draw on working books and new probes. The [implementation report](../experiments/identity/README.md) covers the first two stages below. Keys, identified orders, grant IDs, roster questions, indexed evaluation and paged diagnostics are available. The static reader still uses exhaustive replay. An [experimental Lean execution contract](../experiments/steps/README.md) now drives both Lantern Paths and a filing registry. The text syntax, versioned replay and later stages remain proposals.

| If you want to… | Start with |
|---|---|
| See what quoted terms mean | [Term contracts](#1-give-a-term-an-inspectable-contract) |
| Model distinct obligations or performances | [Identity](#2-keep-the-right-identities) |
| Decide when a missing fact counts against someone | [Evidence](#3-make-evidence-requirements-compositional) |
| Run a larger book | [Evaluation](#4-scale-evaluation-without-changing-meaning) |
| Describe a complete process or game | [Steps, history and strategy](semantics/steps.md) |

## Four decisions from experiments

| Question | What we measured | Consequence |
|---|---|---|
| Can a duty tuple identify a commitment? | Five readings give identical promise traces. In one a statement repeats an order. In another it creates a second claim. | Let the author identify the claim separately from the action and its grounds. |
| Should the engine execute only permitted acts? | In the filing book, suppressing prohibited attempts removes two of four readings, including one with a successful required filing. | Keep attempt, permission, effect and violation separate. |
| Is the current board enough? | Of 20 keys using square and current visit count, 15 merge histories with different futures. A vector of visit counts passed on all 24,091 prefixes. | Specify what future questions a state summary must preserve. Keep the actual audit trace separately. |
| Can the present interpreter scale by raising limits? | With identical positive facts, 181 order IDs work and 182 exceed the binding limit. | Validate inputs once, drive joins from recorded tuples and keep an exhaustive reference path. |

The [measurements and their limits](../experiments/limits/README.md) concern selected examples. The [73-book trial](../trials/23/RESULTS.md) is useful for regression and contains many supplied judgments. Neither study establishes how much law is expressible or how easily people understand these books.

## 1. Give a term an inspectable contract

A quoted name is an identifier. Its meaning comes from the declaration, arguments, producing rules and permitted uses. For example, the original [jam book](../trials/23/fiction-classics/looking-glass.book) can relate yesterday, today and tomorrow. Its label cannot tell a reviewer who must perform. The [revised book](../experiments/promises/jam.book) can answer that question. The new [orders probe](../experiments/limits/orders.book) asks a further question about which performance discharges which claim.

For each named result, generate a declaration card from the checked source and linked plan. Include the following information when present.

| Reader question | Machine-readable answer |
|---|---|
| Where did this come from? | Fixed or varying input, calculation, imported definition with instance and bindings, or local clause |
| Which things have to match? | Formal roles, domains, actual substitutions, equality constraints, identity key and cardinality |
| What makes it true here? | Instantiated grounds with ordered premises, witnesses and evidence references |
| What would justify its absence? | Required coverage keys, roster, cut-off, stage and any blocker |
| What can it change? | A duty it creates, the performance it satisfies, a transition output it supplies or a query that reads it |
| What remains a judgment? | Inputs with no producer in this edition, who supplied them if recorded, and their stated scope |

The [reader](../experiments/instances/Reader.lean) now separates declaration dependencies from the successful ground applications in a reading. The [reports experiment](../experiments/reports/README.md) compares these views with explicit source attribution and withdrawal. The walk covers the initial stage and stops at calculations, negative results and aggregates. Remaining work includes later stages, downstream uses, hidden observations and source references for imported judgments. A missing source annotation and a missing fact have different consequences.

**Place new concepts by the distinction they preserve.** Syntax belongs to the language adapter. Identity, scope, variable binding and the rules for using incomplete information need checking across modules. Reusable inferences belong in libraries. A source or local book decides whether a declaration actually binds its maker, which calendar applies and whether an authorized exception prevails. Jurisdiction, subject, language and edition are separate dimensions. A Hebrew rendering must be able to express rules from another jurisdiction without importing Israeli law.

[Catala's account of legislative defaults and exceptions](https://dl.acm.org/doi/10.1145/3473582) motivates keeping source structure and exception targets visible. Adopt named alternatives and explicit conflict resolution where the source specifies it. Retain the current ability to report multiple grounds and opposing directives. A rule later in a file gains no implicit priority.

## 2. Keep the right identities

A common source of the firewall-like appearance is a long conjunction that reconstructs a missing object every time it is mentioned. Give that object an identity when a later question can distinguish two occurrences.

| Identity | Example | Can coincide with |
|---|---|---|
| Provision and edition | Rule 7 in the published edition | Many applications with different facts |
| Occurrence | Statement S, delivery R, appointment G | Multiple classifications for different purposes |
| Institutional position | Order A or B, mandate M | Multiple statements supporting a single position |
| Requested performance | Kim delivers one crate to Jo on Wednesday | More than one position, depending on allocation policy |
| Ground | A clause and the values for its witnesses in one reading | Other grounds for the same result |

The [commitment literature](https://www.lancaster.ac.uk/staff/chopraak/pdfs/contexts-ijcai-2015.pdf#page=3) makes the direction and content of an undertaking explicit. The [occurrence library](../Law/Library/Occurrences.lean) already separates an act from its classification by purpose. Combine those ideas before extending the [five action statuses](../Law/Actions.lean).

**First library revision.** Keep `Promises — dated delivery` for its existing single-performance contract. Add an opt-in order library with the following relations. These proposed signatures describe the data each relation carries.

```text
statement(S, provider, recipient, item, due, said)
undertakes(S, order)
claim(order, provider, recipient, item, due)
delivery(R, provider, recipient, item, actual)
credited(R, order)
discharged(order)
```

* Require one payload per statement and receipt ID, with all joins checked in the same reading. Require one consistent claim payload per order in this version. Two statements may concern one order. Two orders may demand equivalent actions. An amendment gets its own occurrence and a declared supersession rule.
* Derive `claim` from a qualifying undertaking and its statement. Retain the original grounds. Project to an ordinary duty for compatibility queries. Never try to recover the number of claims by counting duties or proofs.
* For a single-unit, exclusive allocation policy, check the receipt against the claim, the client’s timing test and a single valid credit. Report contested credits and block discharge on those credits. Absence of a discharge finding alone does not establish default. That needs the deadline, coverage of payments and allocations, and any excuses or extensions.
* A shared-performance policy can deliberately satisfy two claims with one act. Quantity allocation needs conserved amounts, units and a rounding rule. Leave both out of the exclusive policy. Do not impose global uniqueness on delivery verbs.

Represent keys initially with typed ID roles, ordinary predicates, the existing `with one` where its exact cardinality fits, and an explicit integrity check for conflicting payloads. A functional dependency on an existing ID differs from requiring exactly one row for every possible ID. Introduce a source-level key declaration only after a second library, such as grants and revocations, can reuse its diagnostics and semantics. Test duplicate evidence, same-time events, withdrawn findings, swapped parties, reused IDs and split performance.

## 3. Make evidence requirements compositional

[Query completeness research](https://www.inf.unibz.it/~montali/papers/razniewski-etal-BPM2013-qats.pdf) asks which answers are complete given the processes that produced the data. Here the unit is a grounded question within an edition, reading, stage, effective date and evidence cut-off. General completeness of a database is too strong. A bare Boolean answer is too weak.

Preserve [Answer](../Law/Query.lean) and its theorem about negative answers. Add an explanation alongside the answer. Keep four separate questions in the interface.

1. Is there support? A positive witness can be decisive even if other opportunities remain unknown.
2. Does the record license absence for this precise key? Preserve the certificate or the missing coordinates. Missing mandatory input is still a validation error.
3. Is the result available at this stage? A pending register is different from a completed search.
4. Does a separately declared contrary have support? A clash may coexist with support. Do not treat contradictory grants as mere silence or turn all conflicts into rejection.

### First query extension

Start with the explicit roster experiment [anyOn](../experiments/evidence/Transfer.lean). The question is existential **over identified candidates**. For offer A, inspect exactly the receipts that reached the intended buyer for that offer. The test keeps both offer and receipt. Apply the exception and timing tests to each receipt before projecting to an offer. The older flat timing rule missed [six positives out of 32 cases](../experiments/evidence/README.md).

Proposed query notation, outside ordinary negative premises:

```text
any "qualifying receipt"
over "acceptance.inspect"
holding "offer" = "A"
```

The compiler must resolve ordered role lists and domains, reject unknown or duplicated fixed roles, validate their values, and require the roster and test in the same stage. Version one accepts identical signatures and a total roster only. `Coverage.requireTotal` checks for conditional requirements. The author remains responsible for whether the roster really enumerates the intended opportunities. “Any test over this roster” can replace unrestricted existence only with a checked implication from every successful test to roster membership.

| Roster and tests | Answer and explanation |
|---|---|
| At least one success | Supported with its candidate and grounds, even if another candidate lacks coverage |
| No success, a missing coverage key | Uncovered with all missing keys, deduplicated by identity |
| All candidates settled and absent | Absent with roster and per-candidate evidence |
| Certified empty roster | Absent with the empty-roster certificate |
| Roster partial, stage unfinished or search interrupted | Reject the partial roster in version one, return pending for the unfinished stage and a separate resource error for interruption |

Keep the unrestricted projection conservative. The new query must never make `not revoked` legal by itself. Later, offer `every`, `nonempty and every` and counts over distinct keys. Specify empty-set behavior for each. Keep the order of quantifiers over persons, readings and dates explicit. Count bounds from independent unknowns can overstate what is possible when alternatives are correlated. An exact count over partial inputs still needs a proof or complete enumeration of the relevant alternatives.

**Proof target.** Absence implies a complete roster and absence of the fully instantiated test for every member. A supported result identifies a roster member satisfying the test. Adding an unused clause, renaming an instance or changing the order of candidates preserves answer status and the set of grounds up to the declared renaming.

## 4. Scale evaluation without changing meaning

**Implementation update.** [The engine study](../experiments/engine/README.md) covers the native client, indexed linear induction, explicit full evidence tables, witness alternatives and the register boundary. The design below records the starting point and release criteria.

[Rel.bind](../Law/Relations.lean) currently forms a Cartesian product. Each guard is checked eagerly, including on losing assignments. A fast join can hide a missing input, malformed number or unknown time that the current evaluator reports. [Soufflé's indexing work](https://www.vldb.org/pvldb/vol12/p141-subotic.pdf) and [query-directed evaluation](https://www.souffle-lang.com/magicset) address the search cost. They do not determine our error semantics.

1. Keep the reference evaluator. Add a separate planner for complete, finite, nonrecursive components first. Certify input completeness, canonical numeric values, clock coverage, role anchoring and view dependencies before pruning. Fall back when an obligation cannot be checked cheaply. Validate every external calculation before consuming its output.
2. For `double allocation`, group the effective credit relation by receipt and enumerate distinct ordered order pairs within each group. Preserve both assignments when they are two original grounds. Emit the same hit order as the reference or canonicalize both through an explicit versioned API. A single credit requires no unequal pairs.
3. Keep raw and selected relations distinct. Use indexes for positive joins, then anti-joins only on a settled layer with the exact coverage guard. Keep the existing [positive induction rules](../Law/Induction.lean) until the planner can reproduce cyclic support and all witnesses. Defer general mutual recursion, recursive counts and negation through a cycle.
4. Separate asking a question, explaining one binding and enumerating every failed binding. Emit a bounded page of attempts with a continuation and an explicit truncation flag. A partial page is never evidence of absence. Include edition, input revision, selected reading, clock and query in cache keys. Invalidate negative results when their coverage, roster or any producer changes.

**Release gate.** Compare accepted documents, complete traces, errors, coverage diagnostics, multiplicity and all three renderings in both languages. Include [composition regressions](../experiments/composition/README.md), wrong units in blocked branches, ties, unnamed aliases and the 181-ID fixture. The 182-ID case should now finish with the same results. Record candidate counts, peak memory and elapsed time separately. No speedup is claimed here.

## 5. Adoption order

| In order | Deliver and test | Stop or revise if |
|---|---|---|
| 1. Identity and query evidence | Optional order library, a second client for grant IDs, roster query with certificates, declaration cards | The same occurrence can acquire two incompatible payloads silently, or an uncovered result becomes a negative fact |
| 2. Evaluation | Indexed total fragment and paged explanations alongside the exhaustive reference | Existing errors or distinct grounds disappear |
| 3. Typed steps | [Execution contract](semantics/steps.md) for Lantern Paths and a filing office, plus replay | A rule name controls behavior, a forbidden filing vanishes, or playing one turn requires solving a game |
| 4. History and strategy | Repetition, draws, observation-dependent choices, then simultaneous and random events with separate solution contracts | A merged state changes future choices, a policy can see a hidden fact, or a budget exhaustion becomes a verdict |
| 5. Larger systems | Bounded board regions, capture and repetition, changes of authority, appeals and dated corrections | Supplying the decisive conclusion as evidence is still required |

The order reflects dependencies. The step experiment can run beside evaluator work while its inputs are small. New syntax should first have a typed implementation, two independent uses, a counterexample, English and Hebrew round trips, and migration tests for existing books. Preserve trial editions and mark every new semantics explicitly. A book with no execution declaration continues to answer questions about a record.

**Reader study before shortening the surface.** Give readers the original and revised order and jam cases in counterbalanced order. Ask them to identify the person who owes performance, the outstanding claim, the effect of one missing fact and an input that still embodies human judgment. Then ask them to change the rule so two claims can share a receipt. Compare answer accuracy, time, wrong edits, and whether the reader can name the decisive clause. Include both language adapters. Shorter text, fewer quotes and successful parsing are insufficient measures of comprehension.
