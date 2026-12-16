# Which parcels need another courier?

Read [the book](relay.book) from the first declaration through the evidence. A ferry goes one way. Bridges work in both directions. A trip needs a route to the stated address and two qualified couriers at the origin. An inspection may still be missing. Once the receipt register closes, the dispatcher can ask who could take over an overdue trip.

```sh
./lawbook run experiments/engine/relay.book at 3 3
./lawbook query experiments/engine/relay.book '"retry" for "P"' at 3 3
./lawbook query experiments/engine/relay.book '"quarantine" for "S"' at 3 3
./lawbook --he articles experiments/engine/relay.book
```

The first 3 is the observation time. The second certifies how far the register is complete.

| Question | Normal crossings | Ferry suspended | Wrong landing |
|---|---|---|---|
| Retry P? | Yes | No | Yes |
| Retry Q? | No | No | Yes |
| Quarantine S? | No | Outside scope | No |

P's receipt dated day four cannot prevent expiry on day three. Closing the ferry removes the route for P. A receipt for Q at B fails to match its address at C. The inspection of S is missing in one account, so the final decision asks for another check. R was damaged in every account.

The 25 clauses distinguish three kinds of identity. A path can have several proofs. A courier counts once per parcel, even when many paths exist. A replacement names an **ordered pair** of distinct couriers. Swapping those two people gives a different assignment.

## What to keep and what to replace

Keep the meaning of a checked book independently testable. The [exhaustive evaluator](../../Law/Layers.lean) provides an executable specification on small finite domains. A replacement can change search order internally. Its public trace still has to explain the same findings with the same labels, bindings, multiplicities and order. A successful larger run can exceed the reference evaluator's resource budget.

* **Evidence.** A missing input is an error on a full run unless closure licenses absence. A missing applicability guard leaves a negative answer unresolved. An unsettled register can block a stage. Conflating these outcomes makes faster evaluation unsafe. A [focused question](../impact/README.md) explicitly checks a smaller dependency set.
* **Plans.** [The compiler](../../Law/Book/Compile.lean) tracks dependencies of definitions and calculations. After settlement, independent earlier results retain their witnesses and coverage keys. The register event relation and its direct and indirect consumers stay private to the initial stage. This includes dependencies through coverage guards. The cutoff governs the register scan. An author reading original findings directly can still see future data. A global historical snapshot would require a time interpretation for each source.
* **Search.** [The index](../../Law/Indexed.lean) checks the possible reads of each call before joining. Signed evidence for an open relation must cover that set. Counting rows works only after checking arity, membership and uniqueness. Hash membership answers guards. Positive joins enumerate candidates and domain ranks restore witness order. [Grounding](../../Law/Induction.lean) is shared with the reference.
* **Recursion.** A recursive candidate waits on one exact tuple. A ready queue chooses the earliest enabled instance, just as the reference scan does. A tuple releases waiting instances once. Every enabled proof still appears in the trace. A cycle without a base never enters the queue.
* **Interface.** `lake build` builds the native client. The file reader normalizes CRLF, locates malformed whitespace and unpaired quotes, and maps uniquely identified clauses to their original headings. A heading can precede the offending term. The library still returns string errors. Full source spans need to survive translation, continuations, expansion and lowering.

## Which cells must be known?

Suppose the only records available are `edge(A,A) = Yes` and `edge(B,B) = No`. A rule asking `edge(x,x)` has both answers. A rule asking `edge(x,y)` is missing two. Declaring the whole relation complete to speed up the second rule would silently change the evidence.

The index counts one dimension per distinct role in a call. It counts supplied rows that agree at repeated positions. These counts must match, unless a Complete declaration already covers the table. Three consequences matter.

* A positive condition that happens to fail cannot hide an error in a different condition. This includes comparing two roles for equality in a separate test. Only binding the same role twice restricts that call.
* An aggregate still reads its entire column, even after passing a threshold. An earliest view may inspect other dates at the same key. The index validates these extra lookups against the signed record.
* A full run still checks every rule. A [focused question](../impact/README.md) explicitly restricts which result tuples are needed. Its enumerator follows the original domain order and discards incompatible prefixes. The limit on assignments then counts the requested results and their possible witnesses.

[Execution](../../Law/BookRun.lean) passes completed layers into calculations, installs all their validated outputs, and starts separate environments for the settled register and final decision. A completed relation with no successful rows still has known membership. If a later layer cannot use the index, that layer uses the exhaustive evaluator with the results already computed. Focused runs never publish a selected subset as a complete index.

## What does the hash join prove?

Consider two bindings, `(z=2, x=A)` and `(z=1, x=B)`. The next call asks for rows at `(x,y,y,z)`. A row `(A,c,c,2)` extends the first binding with `y=c`. A row `(A,c,b,2)` would give the same role two different values. A row `(A,d,d,1)` would change the bound value of `z`. Both fail. If the first row appears twice, the join retains both occurrences. A completed relation separately decides which tuples are distinct.

[Join.lean](../../Law/Indexed/Join.lean) checks three properties of the code that actually enumerates bindings.

1. `compatible_iff_extension` says a row passes the compatibility test exactly when some extension of the current binding grounds the call to that row. `scan_eq_ground` shows that the selected extension works with the ordinary evaluator's `ground` function.
2. `run_eq_scan` says the hash join produces the same list as trying each row for each incoming binding. This includes order, empty selections and duplicates. For any supplied limit it returns the whole list if it fits and requests fallback otherwise.
3. `Work.add` preserves the role set required by those theorems. Starting with a single empty binding, each intermediate table carries a proof that the planner knows exactly which roles have values. The same operation handles a role introduced from its domain.

## Can the planner change which witness comes first?

Suppose a rule lists the domains `x = [c,a,b]` and `y = [tail,head]`. A small table on `y` might drive the join. Even if that table visits `head` first, the reference product puts `(c,tail)` before `(c,head)` before `(a,tail)`. The first surviving witness matters to explanations.

[Order.lean](../../Law/Indexed/Order.lean) computes each surviving binding's position in that product. Here the position is twice the index of `x` plus the index of `y`, starting at zero. In general each step along a coordinate skips the whole product of the later domains. Lean proves that sorting by these natural numbers restores reference order. The implementation never has to construct the full product to find the positions.

[Plan.lean](../../Law/Indexed/Plan.lean) proves `candidates_eq_filter` for the planner the engine runs. Column names must be distinct, each domain must have distinct values, and every role used in a call must have a column. Whenever the planner succeeds, its output equals the exhaustive product filtered by grounding each supplied positive call and checking membership. Equality includes the order of roles within bindings and the order and multiplicity of the witnesses.

The proof counts how many partial bindings agree with each possible complete assignment. Starting from one empty binding, each call leaves that count unchanged if the tuple is present and drops it to zero otherwise. The guard evaluator and the join use the same hash set, so several proofs of one tuple cannot multiply later witnesses. Distinct assignments proving the same conclusion still give separate grounds. Sorting calls by table size and adding domain columns for roles absent from the positive calls preserve these counts.

## What can the engine skip?

Suppose a clause requires both `available(x)` and `edge(x,x)`. If the first table is empty, the join produces no candidates. The ordinary evaluator still asks about every diagonal edge. Silently skipping a missing answer would turn an evidence error into a successful empty result.

Three theorems connect this example to the code that executes a clause.

1. [`Footprint.covers_iff`](../../Law/Indexed/Footprint.lean) proves that the count check succeeds exactly when the signed table contains every tuple the call can read. It requires well-typed supplied rows and distinct values in each domain. Each assignment to the distinct roles produces a different tuple. Conversely, every well-typed tuple with matching repeated positions can be grounded. This is why counting compatible rows works without building the product.
2. [`Store.covers_viewed`](../../Law/Indexed/Store.lean) proves that a covered, well-typed read returns a Boolean, including when a view asks about other times. A Yes implies that the raw positive set contains the tuple. The join can therefore use raw positives and leave the final decision to the view.
3. [`evaluate_candidates`](../../Law/Indexed/Rule.lean) compares the ordinary clause evaluator on the planner's bindings with the same evaluator on the entire product. It proves equality of the returned hit array or error, starting with any earlier hits. Every skipped assignment fails a positive guard. The proof also requires that evaluating the rest of its guards cannot fail. A surviving assignment can still raise an error, which both executions report in the same order.

## Where does guard safety come from?

Consider a total of amounts indexed by receipt. A weight of zero contributes nothing to the sum, but the evaluator still reads every receipt at that weight. An unreported cell there must block pruning just like a missing positive amount. The proof covers both loops over the actual values they traverse.

[`evaluate_initial`](../../Law/Indexed/Rule.lean) discharges the assumptions of `evaluate_candidates` for an ordinary clause in the checked document that supplied the store. It requires successful input construction, membership of the rule in the document and successful ordinary selection. There is no additional premise about the outcomes of individual guards.

* [Validation](../../Law/Indexed/Validation.lean) extracts distinct domain values and well-typed facts from the record check. The program's call check connects each supplied value to the domain of the actual role, even when its name differs from the declaration.
* [Domains](../../Law/Indexed/Domains.lean) shows that each binding provides values from the correct domains. Rebinding a local role to an element of its column preserves that property. A count introduces one such role and a total introduces two.
* [Checks](../../Law/Indexed/Checks.lean) connects the runtime checks on whole domains to the evaluation of individual numbers, sums and dates. [Guards](../../Law/Indexed/Guards.lean) combines these facts with the evidence check to cover direct calls, reductions, equality, literals, comparisons and time windows.

[`evaluate_selected`](../../Law/Indexed/Rule.lean) also works with a previously populated store given distinct domains and valid signed data. `Store.Valid.add` and `Store.Valid.advance` preserve that invariant when installing a closed result and when extending input signatures without changing role declarations.

## From signed records to recursive layers

Suppose a recursive path clause precedes two direct edges. Firing the first edge may enable the earlier clause. The reference scan goes back to the beginning, so the newly enabled path can appear **before** the second edge. A FIFO queue can produce the right reachable pairs in the wrong order. Even two identical grounds at different positions must both appear.

The proof follows the actual evaluator through four steps.

1. [`inputs_lookup`](../../Law/Indexed/Lookup.lean) proves equality of lookup functions for every successfully indexed record. This includes explicit No, omissions under Complete and the exact error on an open cell. Even a raw lookup of an undeclared name now gives the record's `no finding for …` error. The source checker still rejects undeclared calls.
2. [`evaluate_selection`](../../Law/Indexed/Rule.lean) extends clause selection to recursive steps. Both evaluators bind the original variables, check external guards eagerly and keep the grounded positive self-call as a premise. A variable used only by that premise still ranges over its domain.
3. [`Queue.close_linear`](../../Law/Indexed/Queue.lean) proves the queue succeeds and returns the exact [finite support](../../Law/Induction.lean) trace when each ground has at most one premise. Ready positions are exactly the unfired grounds whose premises hold. Waiting positions are indexed by the full missing atom. Taking the least ready position simulates the first enabled occurrence in the reference scan. `close_eq` gives the trace equality for any successful queue run.
4. [`stage_eq` and `replay_eq`](../../Law/Indexed/Stage.lean) handle indexed evaluation and successful fallback. [`checked`](../../Law/Indexed/Compiler.lean) shows that compiled layers retain the original role declarations and input signatures. [`walk_eq`](../../Law/Indexed/Execution.lean) composes the layers. Each publishes its completed relations, including empty ones. Later membership sees a tuple once while the trace retains every witness.

The [public results](../../Law/Indexed.lean) concern a plan produced by `Layers.check .sorts`. Production comparisons start with an undisputed record that passes input validation, using the default, unfocused context.

| Question | Lean result |
|---|---|
| What if the reference product is too large to run? | `context_exhaustive` proves that a successful production run gives exactly the ordered hits and final lookup of the mathematical full product, including runs that fall back within a layer. `run_exhaustive` covers hits from the strict indexed runner. |
| What if evaluation fails? | If `Rel.bind` can enumerate every clause, `context_eq` gives equality including the first error or the entire trace and final lookup. `context_run` compares directly with `plan.run`. `run_reference` gives that comparison for a successful strict run. |

These theorems compare execution strategies on the same checked relational plan. They leave the interpretation of source text, applicability, external calculations and orchestration across register and reading boundaries to separate checks. The uncapped product removes the assignment budget for comparison. Other guard and calculation limits still apply.

## When can a focused answer be trusted?

Suppose a query asks whether A has **no** link to A. A focused run has computed a link from A to B. Reading the partial table as a complete one would make the negative premise succeed without checking A to A. [Selection.publish](../../Law/Layers.lean) now returns an error for a cell outside the request. This applies even if the cell belongs to a relation that has already produced other answers.

[`Certified.focus_eq_query`](../../Law/Focus.lean) proves that if both public calls succeed on a certified book without computed outputs, the lists of answers are equal. This covers every reading, clause label, witness binding, duplicate ground and missing coverage key. The assignment limit of the exhaustive client is irrelevant to the comparison. A focused question can still succeed when an unrelated finding blocks the full query.

* [Reads](../../Law/Focus/Reads.lean) establishes that successful guard evaluations keep their values when a partial lookup is extended. This includes both signs of a premise, earliest-time selection and all the reads of a count or weighted total.
* [Bindings](../../Law/Focus/Bindings.lean) and [rules](../../Law/Focus/Rules.lean) show that the restricted enumeration retains every binding capable of producing a requested ground and preserves their order.
* [Stages](../../Law/Focus/Stages.lean) treats a recursive definition as a unit. [Execution](../../Law/Focus/Execution.lean) proves agreement on requested grounds and on every successful lookup passed to a later layer. This argument works for arbitrary requests, including ones a caller assembled incorrectly. An incomplete request may fail.
* [Answers](../../Law/Focus/Answers.lean) carries the comparison through the actual coverage classifier. The planner keeps the target and all instantiated coverage keys by construction. [Compiler](../../Law/Focus/Compiler.lean) derives the layer and evidence checks from the book certificate.

This is a guarantee about answers. It leaves open whether the planner always finds a sufficient selection within budget. Local and imported calculations can inspect earlier traces as well as lookups. Extending the theorem to these producers requires specifying which parts of the trace each can observe. The [impact experiments](../impact/README.md#scope-of-a-focused-check) exercise books with calculations separately.

## A real loss of information

Suppose one alternative supplies evidence for slots `x,y` and another for `x,z`. Intersecting them leaves only `x`. Now bind `y` and `z` to the same witness. **Both alternatives supply that witness.** Intersecting before substitution loses the reason why.

[Anchors](../../Law/Anchors.lean) keeps the minimal sets of evidenced slots. Conjunction combines sets, alternatives supply separate sets, and the call maps formal slots to actual roles. A superset can be dropped because substitution, union and projection preserve inclusion. Iteration starts from no derivations. A clause with no positive evidence contributes an empty set, which differs from having no derivation. A hidden witness must occur on every path or have a singleton domain.

[The independent check](Anchors.lean) varies both bases, the step and all maps of three slots, including repeated roles. It follows each base through the possible evidence sets until a set recurs. The former checker lost guarantees in 84 of 13,824 shapes. The revised analysis agrees on every shape and all 41,472 single-slot projections. This finite comparison covers syntactic evidence paths. It makes no claim about the feasibility of every path under arbitrary comparisons. The number of incomparable sets can grow exponentially with arity.

## Evidence and remaining work

Run `lake test` for the live suite. For these checks alone use the following commands from the project root.

```sh
lake build lawbook Law.Coverage.Keys
lake env lean --run experiments/engine/Anchors.lean
lake env lean --run experiments/engine/Check.lean
lake env python3 -B experiments/engine/cli.py "$(lake env which lean)"
```

| Check | What it establishes |
|---|---|
| [Coverage key theorem](../../Law/Coverage/Keys.lean) | For any successfully grounded call, instantiating its guard before grounding agrees with instantiating the guard on the target tuple. This includes repeated and permuted arguments. |
| [Binding theorems](../../Law/Relations/Bindings.lean) | With checked roles, arities and scope, restricting a product gives the same ordered list as filtering ground results. A row passes the repeated-role check exactly when some binding can produce it before domain checks. |
| [Ordered candidates](Check.lean) | All 512 subsets of nine compatible rows in both call orders agree with direct grounding. Cases include a repeated role, an incompatible row, duplicate input facts and a free column. Separate checks cover empty domains, duplicate bindings, invalid values and positions beyond 64 bits. |
| [Signed triples](Check.lean) | All five ways to share roles across three slots, all 256 subsets of eight tuples and both uniform signs give 2,560 tables. Coverage agrees with exhaustive grounding. For covered calls, positive and negative clause traces agree with the reference. |
| [Guard safety](Check.lean) | Two choices for an enabling fact across all 256 assignments of eight payment cells give 512 ordered trace comparisons. Twelve failure controls remove signed cells, clocks or count coverage, introduce a malformed number or omit a required literal. The first error agrees even when the enabling table is empty. |
| [Partial records](Check.lean) | Five programs on all 81 assignments of Yes, No and missing to four cells. Every success uses the index with identical hits. Each failure preserves the first reference error. |
| [Raw lookup and scheduling](Check.lean) | Eighteen lookups include undeclared names and malformed arguments. All 3,125 length-five lists of two seeds and three recursive steps agree with the reference scan. Additional controls exercise the empty queue and refusal of a two-premise ground. |
| [Partial requests](Check.lean) | All 32 selections of five cells across 16 graphs exercise positive, negative and counted reads across a split plan. The 224 closed requests preserve ordered grounds. The 288 requests missing a dependency fail explicitly. |
| [Focused routes](Check.lean) | A single endpoint pair on 80 places needs 80 witness assignments out of 512,000. Both ordered witnesses survive. Removing one required negative cell still fails. |
| [Staged relay](Check.lean) | The eight-station version agrees with exhaustive checks at each stage. At 132 stations the same final grounds survive joins around a named count, the register and reading summaries. An added late missing finding reports the actual cell. |
| [Graphs](Check.lean) | All 512 directed graphs on three vertices agree on ordered hits, including cyclic support and multiple grounds. After execution, every edge, path, cycle and branching lookup agrees with the input or reference hits. Removing one explicit cell in each graph forces fallback and a missing-finding error. |
| [Ring](Check.lean) | A cycle on 96 stations yields 9,216 reachable pairs, 192 extra direct grounds and every expected return. The full three-role product would contain 884,736 assignments. This check uses the known answer for the cycle. |
| [Relay](Check.lean) | Three accounts agree with the reference on initial hits. Short, expanded and article forms round-trip in two languages. Mutations check hidden events, coverage, merged witnesses and conflicts across stages. |
| [CLI](cli.py) | Native and interpreted check output agrees on this book. Physical locations survive separate evidence, CRLF and bilingual clause headings. |

For the broader regression, `python3 -B experiments/induction/regression.py corpus` compares the live reader with the [frozen trial 23 cases](../../trials/23/RESULTS.md). All 595 cases in 73 books and 1,088 cases in six generated sweeps agreed. Each run also checked the expanded Hebrew and compact English forms against the original source and trace. This exercises varied vocabulary and existing decisions. The graph and witness tests separately exercise the engine on many argument bindings.

## Next design decisions

1. Reduce peak candidate counts and avoid recomputing earliest selections. The 65,536 bound on intermediate joins remains. A sparse input can still produce a large set of deferred instances. Calculations retain their own enumeration limits. A genuinely incomplete read falls back within its layer, so a large product in that same layer can still prevent a precise missing-cell report.
2. Prove that the backward planner supplies every required dependency, and specify what a calculation may observe in a partial trace. Applicability has a separate [coverage key theorem](../../Law/Coverage/Keys.lean). Correctness of the full applicability analysis remains open.
3. Give resolved predicates and argument positions typed internal identities, and attach source spans to the syntax that produced them. Keep action status as structured data through resolution. Preserve the current printers as compatibility tests. This removes reliance on display strings for relation identity and diagnostics.
4. Evaluate richer rules against those contracts. Named counts, totals and roster decisions already supply useful computed values and bounded quantification. Inline disjunction must specify how overlapping branches affect grounds. Mutual positive recursion needs a shared least fixed point and a documented order for explanations. Domain concepts such as ferry direction, inspection policy and replacement eligibility belong in books or libraries.
