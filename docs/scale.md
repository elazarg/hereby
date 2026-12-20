# Beyond sixteen Boolean parameters

**Proposal. Keep one meaning for a book and let the requested result determine the computation.** Use checked satisfiability search for examples and counterexamples. Retain shared circuits for conditions. Keep enumeration as a reference and for clients that ask for every record. Preserve alternatives as scoped operations until a backend can evaluate them.

The [Lean experiment](../experiments/scale/README.md) tests the search part. No public command, limit, language feature or proof about Law has changed.

## What we should be able to ask

[Who handed the owner the watch?](../experiments/scale/handover.law) In the existing lost-property example there are three people and three items. Leaving the facts open gives 27 possible handovers by item, sender and recipient, plus nine title and nine possession-right facts. One question across all three items reaches **45 Boolean inputs**.

Consider two records in which Levi found the watch and Reuven holds title. In the first, Shimon hands it to Reuven. In the second, Levi does. All rows of `owner_received` agree, while `finder_returned_to` changes. The experiment replays this pair. It also finds an example of a third-party return from the open book using 88 solver clauses. The two tests establish different things. Finding a third-party return only needs one record. Showing that a proposed summary loses information requires two.

That is the modeling goal. Authors should be able to keep the sender, the recipient, the institution and the item even when most questions mention only some of them. Closing the evidence table to cut down the search would assert something about the evidence.

## Where the work occurs

The [original evaluator](https://github.com/elazarg/law/blob/e626387/Law/Decision.lean) already had this guard. [Decision.maxParameters](../Law/Decision.lean) now gives it a name. Sixteen bounds one complete Boolean product at 65,536 settings. The next bit doubles it. The choice of 16 is an engineering budget. It says nothing about how many people, clauses or relations a book can describe.

| Stage | What grows | What the current guard misses |
| --- | --- | --- |
| Grounding and scheduling | Products of typed roles and witnesses, recursive rounds | Even a fully settled book can be expensive. `buildFor` still grounds and validates the book. |
| [Admission](../Law/Book.lean) | All distinct variables in the grounded assumptions, before selecting a question | Exactly one of 100 signatures allows 100 records, yet the input product has 2¹⁰⁰ settings. The builder also tests whether the constraint is always true. |
| [Linking](../Law/Link.lean) | `Gate.emit` copies the needed earlier instructions for every hidden setting | Several individually permitted scopes can multiply the program size. |
| [Querying](../Law/Decision.lean) | Reachable varying parameters plus the domain's parameters | A parameter shared by many cells counts once. Named findings hidden by `--all` or `--some` still cost work. Equal branches are reduced after evaluation. |
| Returning the answer | Records, report subsets, grounds, distinct summaries or a printed decision tree | A small circuit may have a huge tree or many distinct outputs. Changing the search cannot shorten a requested list. |

The [board fixture](../experiments/scale/board.law) isolates three failures. Its five exclusions use ten variables. Restating them over all 15 voters brings ten additional support bits into the assumptions, even though their corresponding objections are fixed false. Admission fails. With the five exclusions alone, admission succeeds and the ordinary question reaches 20 bits. Put the question inside `across some record` and linking fails first.

The signature experiment measures **linked writes before any final query**. A filing exists if someone signed. The single scope asks whether any record contains a filing. The nested scopes ask whether, in every record, varying just the first half of the signatures can produce one.

| Signatures | Filing alone | One scope | Two nested scopes |
| ---: | ---: | ---: | ---: |
| 4 | 9 | 156 | 197 |
| 8 | 17 | 4,372 | 4,661 |
| 12 | 25 | 102,428 | 104,093 |

The 12-signature book fits the current limit, yet the linker spends over 100,000 writes on a question with a one-bit answer. Raising the ceiling from 16 to 20 would multiply the maximum number of settings per scope by 16.

## Keep the condition as the interface

A focused query already contains most of the representation we need. Use the [scheduled program](../Law/Program.lean) with a stable register for each write, as in [Explore](../Law/Explore.lean). A read sees the latest preceding write. A recursive component may write the same cell many times. Preserve the schedule and the [component checks](kernel.md#what-lean-establishes).

Carry four things together.

1. **Parameter identities and pins.** Retain the original focused roster before simplification. Distinguish a pending cell from a named finding, a provision and a provider answer keyed by both coverage and subject. A pin fixes the same parameter everywhere. A shared finding and its complement still have one bit.
2. **The domain** `D` of admissible records, independently accessible even if the requested answer simplifies to a constant.
3. **Named outputs** for the answer `Q` and each ground, including label, head and witness bindings. Two identical Boolean functions can have different origins. Share internal nodes while retaining both output names. This is related to [provenance circuits for Datalog](https://openproceedings.org/2014/conf/icdt/DeutchMRT14.pdf).
4. **Scoped operations** for alternatives, described below. Keep them explicit wherever they have yet to be evaluated.

In the unquantified case a client that can evaluate the program under supplied settings already has an exact conditional answer. Rendering that as a small explanation is another request. In particular, a free variable can be irrelevant to the result and still belong to the records being counted.

### Ask for the smallest result that meets the request

Split the API by result. Use `seek(goal)` for one validated record or a checked refutation, `project(outputs, hidden, quantifier)` for a condition on the remaining inputs, and `enumerate(outputs)` for an explicit table. Each accepts the same focused program. A caller that requested projection must opt in to any fallback that returns less information.

| Request | Computation | Evidence owed |
| --- | --- | --- |
| Is this record space inhabited? | Find a model of `D` | A replayable assignment, or checked refutation leading to the existing empty-domain error |
| Can the answer be true or false? | Search `D ∧ Q` and `D ∧ ¬Q` | An example for each possible side and a refutation for each impossible side |
| Does a contract hold? | Search `D ∧ ¬property(tuple)` per tuple | One failing tuple and record, or all refutations |
| Do two formulations ever disagree? | Align as today, then search `D₁ ∧ D₂ ∧ (Q₁ ⊕ Q₂)` | A common witness or checked agreement on a separately established nonempty overlap |
| Does summary S determine Q? | Use two fresh records with shared pins. Search `D(x) ∧ D(y) ∧ S(x) = S(y) ∧ Q(x) ≠ Q(y)` | A pair as in the watch example, or a refutation establishing [sufficiency](../Law/Projection.lean) |
| Under what conditions? | Return the domain and answer circuit, projecting only requested variables | An evaluable representation over the advertised free inputs |
| List or count records, summaries or plans | Use an implementation specific to that output | Exact rows or an exact count over a declared universe |

Contract checks retain [the existing ban](../Law/Contract.lean) on supplying facts or assumptions in a contract. For [amendment review](../Law/Review.lean), keep separate questions for lost and gained domains, changed answers and changed grounds. A single example cannot replace a full disagreement condition. A difference in a ground can survive agreement on every outcome.

### Admission and trust

Separate construction of a **candidate** from its admission. Keep type, omission, coverage, reference and cycle checks in every path. A pure stage produces obligations and an external solver can propose evidence in IO. A pure checker tied to the original obligation decides whether that evidence suffices. Keep the existing bounded pure API. Never return an admitted model on an unchecked solver response.

For admission, first substitute settled literals. Splitting a conjunction into components with disjoint parameter sets lets us cache one witness per component. Every component still needs a witness, even outside the question. A disconnected contradiction invalidates the whole record space. Preserve the full domain in the answer. If a component is omitted during search, restore its validated witness before replay. To preserve today's roster when the whole domain is tautological, also check whether `¬D` has a witness before replacing `D` by true. Invalidate cached evidence when its definitions or pins change.

For search, compile a focused goal into an AND-inverter graph, with Boolean inputs for the original parameters and internal gates for computations. The [prototype](../experiments/scale/Search.lean) uses exact signed thresholds and Lean's [verified conversion to clauses](https://lean-lang.org/doc/api/Std/Sat/AIG/CNF.html#Std.Sat.AIG.toCNF_equisat). It invokes CaDiCaL once per goal. Positive witnesses are checked against the clauses and replayed with `Model.run` on the same linked model. Rebuilding with evidence settled could change the alternatives. Negative answers use [LRAT proof checking](https://lean-lang.org/doc/api/Std/Tactic/BVDecide/LRAT/Checker.html#Std.Tactic.BVDecide.LRAT.check_sound).

**The outstanding proof** is that a graph for either polarity is satisfiable exactly when some selectable setting is admitted and the original port has that value. Prove the signed adder invariant, then expression lowering, then the correspondence between registers and the latest write. Compose this with `Model.focus_correct`. Replay already protects positive findings against a bad translation. A missing branch in the translation could still cause a false negative even with a valid LRAT certificate. Production verification waits for this proof.

## Treat alternatives as a binding operation

Keep the scheduler's dependency and stratification checks. At the point where the linker currently calls `Gate.emit`, retain a reference to the earlier slice together with the quantifier, the hidden identities, the left and right report ports and the body. The existing expansion remains an interpreter for small scopes. The next interpreter can work directly on scoped expressions.

For current record `x`, let `y` be `x` with fresh variables substituted **only** for the hidden set `H`. Replace all aliases together. Whole-record variation includes provider answers and keeps settled edits and provision switches fixed. Left reports are read in `x`, right reports and the body in `y`. Use fresh bindings at each nesting level.

```text
match(x,y) = D(y) ∧ (leftReports(x) = rightReports(y))
some       = ∃ H. match(x,y) ∧ Q(y)
every      = ¬∃ H. match(x,y) ∧ ¬Q(y)
```

An empty match gives false for some and true for every, as in [Alternatives.test](../Law/Alternatives.lean). A top-level projection has its own domain. For retained inputs `X` and hidden inputs `H`, compute

```text
D′(X) = ∃ H. D(X,H)
Y(X)  = ∃ H. D(X,H) ∧ Q(X,H)
N(X)  = ∃ H. D(X,H) ∧ ¬Q(X,H)
```

On `D′`, the existential answer is `Y` and the universal answer is `¬N`. Outside `D′` there is no answer. Apply this to the result and to each ground separately. The two routes on Wednesday in [mandate](../books/mandate.law) illustrate why a universal result may have no universal ground.

Start with closed existential questions and their universal duals. A free-input projection must eliminate the hidden inputs or preserve their binder in an explicitly supported format. Do not move a quantifier past a choice, negation or another scope without proving the transformation. Selecting one action for a report shared by many records is stronger than finding some action in each record.

## Why several evaluation methods

[Darwiche and Marquis](https://arxiv.org/abs/1106.1819) compare representations by the queries and transformations they support. Three tradeoffs matter here.

- The [packed evaluator](../experiments/bitsets/README.md) batches complete assignments. It gives a useful independent comparison for moderately wide products. SAT is attractive when a single counterexample suffices. Its worst case can still be exponential.
- [Reduced ordered decision diagrams](https://people.eecs.berkeley.edu/~russell/classes/cs289/f04/readings/Bryant%3A1986.pdf) share identical branches and support projection by combining cofactors. Trial them for repeated interactive restrictions and small projected answers, with a node budget. Try grouping related cells, particularly paired records in a summary test. Ordering matters, and [some weighted thresholds](https://arxiv.org/abs/1401.5860) are large under every order. A diagram need not become the storage format for every book.
- Counting distinct observable summaries requires [projected counting](https://arxiv.org/abs/1507.07648). Count each summary once regardless of how many records realize it. Count records over their original roster, never over auxiliary solver variables. Neither count supplies weights or votes. Plans, adaptive inquiries and weighted evidence keep their separate contracts.

## Implementation order and acceptance tests

1. **Admission and witness search.** Prove the lowering result above. Add an opt-in backend for admission and [contract verification](../Law/Contract.lean). Require agreement on small books, replay of every failure, rejection of corrupted certificates, disconnected contradictions, tautological domains and a genuine open 100-signer book. Run the 20-bit board with the general exclusion unchanged.
2. **Scoped execution.** Support a single scope without copying its slice per setting. Require the unchanged 20-bit outer question to succeed, differential checks for empty matches, aliases, asymmetric reports and provider keys, and structural measurements showing the replay copies have disappeared. Keep unsupported nesting on the bounded reference path until its semantics are tested and proved.
3. **Portable conditions.** Offer a versioned circuit result with typed identities, pins, domains, named grounds and an independent reader. Compare small answers extensionally on their domains. Keep [snapshot v1](../checks/snapshot.cjs) replayable. A solver transcript alone cannot replace a snapshot. Trial diagram projection only where a client needs it.

At each stage report the exhausted resource and the phase. Budget grounded instances, emitted writes, solver and proof resources, projection nodes and returned rows separately. A timeout, invalid certificate, unsupported operation or oversized rendering must never become a legal answer, an awaiting input, or a successful verification. Keep the original 16-bit limit for actual reference enumerations.
