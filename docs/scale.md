# Beyond sixteen Boolean parameters

**Keep one meaning for a book and let the requested result determine the computation.** Use checked satisfiability search for examples and counterexamples. Retain shared circuits for conditions. Keep enumeration as a reference and for clients that ask for every record. Preserve alternatives as scoped operations until a backend can evaluate them.

The [standard CLI](books.md#choosing-a-backend-for-checks) offers three backends for `verify`, `forget` and `preserve`. The default enumerates. SAT searches for witnesses or checked refutations. Decision diagrams support both searches and nested scopes. The [experimental runner](../experiments/scale/README.md) additionally exports conditions as portable diagrams. Other commands retain their original bounds. The reader and Lean evaluator also use signed bounds to avoid unnecessary work.

## What we should be able to ask

[Who handed the owner the watch?](../experiments/scale/handover.law) In the existing lost-property example there are three people and three items. Leaving the facts open gives 27 possible handovers by item, sender and recipient, plus nine title and nine possession-right facts. One question across all three items reaches **45 Boolean inputs**.

Consider two records in which Levi found the watch and Reuven holds title. In the first, Shimon hands it to Reuven. In the second, Levi does. All rows of `owner_received` agree, while `finder_returned_to` changes. The experiment replays this pair. It also finds an example of a third-party return from the open book using 88 solver clauses. The two tests establish different things. Finding a third-party return only needs one record. Showing that a proposed summary loses information requires two.

That is the modeling goal. Authors should be able to keep the sender, the recipient, the institution and the item even when most questions mention only some of them. Closing the evidence table to cut down the search would assert something about the evidence.

### What changes with the question?

The [bulletin](../experiments/scale/register.law) has seven topics and six years. The board selects at most one topic each year. The duty to report a topic requires its selection and publication in the same year. With both input relations open there are 84 Boolean parameters. The assumptions alone mention 42.

```sh
law=.lake/build/bin/law
book=experiments/scale/register.parts
"$law" --backend sat verify "$book"
"$law" --backend sat forget "$book" required published.topic
"$law" --backend diagram forget "$book" bulletin published.topic
"$law" --backend diagram preserve "$book" required --from bulletin
```

In one pair the board selects water in year six. Water is published in one record and schools in the other. The publication year and every selection agree. The duty changes. Testing the existence of a bulletin instead gives agreement. Testing what the bulletin alone reveals gives the observer less information again. The [independent CLI test](../checks/test-backends.py) checks the two selections, the two projections and the changed duty directly from the returned settings. It accepts other valid examples.

## Where the work occurs

The [original evaluator](https://github.com/formal-law/hereby/blob/e626387/Law/Decision.lean) already had this guard. [Decision.maxParameters](../Law/Decision.lean) now gives it a name. Sixteen bounds one complete Boolean product at 65,536 settings. The next bit doubles it. The choice of 16 is an engineering budget. It says nothing about how many people, clauses or relations a book can describe.

| Stage | What grows | Why the parameter count alone is insufficient |
| --- | --- | --- |
| Grounding and scheduling | Products of typed roles and witnesses, recursive rounds | Even a fully settled book can be expensive. `buildFor` leaves out only definitions that it never reads and that grounding could not fault. |
| [Admission](../Law/Book.lean) | All distinct variables in the grounded assumptions, before selecting a question | Exactly one of 100 signatures allows 100 records, yet the input product has 2¹⁰⁰ settings. The builder also tests whether the constraint is always true. |
| [Linking](../Law/Link.lean) | `Gate.emit` copies the needed earlier instructions for every hidden setting | Several individually permitted scopes can multiply the program size. |
| [Querying](../Law/Decision.lean) | Reachable varying parameters plus the domain's parameters | A parameter shared by many cells counts once. Named findings hidden by `--all` or `--some` still cost work. Equal branches are reduced after evaluation. |
| Returning the answer | Records, report subsets, grounds, distinct summaries or a printed decision tree | A small circuit may have a huge tree or many distinct outputs. Changing the search cannot shorten a requested list. |

The [board fixture](../experiments/scale/board.law) isolates three failures in the reference evaluator. Its five exclusions use ten variables. Restating them over all 15 voters brings ten additional support bits into the assumptions, even though their corresponding objections are fixed false. Admission fails. With the five exclusions alone, admission succeeds and the ordinary question reaches 20 bits. Put the question inside `across some record` and expansion fails first. The [combined test](../experiments/scale/board.parts) keeps the general assumption and both quantifiers. It runs via the diagram backend.

`value` selects dependencies from the grounded quantity. A full `review` can exceed the limit on individual answers even when the domains are already known to be disjoint. Focusing a quantity preserves its result. [`domains`](amendments.md#comparing-admission-alone) compares the same admission predicates and roster while omitting all outcomes and grounds.

### A wide claim and a concrete vote

The board asks whether any vote separates two rules. The following checks use the standard CLI. First verify the existential claim. Then ask the solver for a concrete vote by testing its contrary.

```sh
law=.lake/build/bin/law
book=experiments/scale/board.parts
work=$(mktemp -d)
cat > "$work/possible.contract" <<'END'
define possible()
define difference_exists()
  under "One separating vote" if possible()
END
cat > "$work/agreement.contract" <<'END'
define separate()
define agree()
  under "All decisions coincide" if not separate()
END
"$law" --backend diagram verify "$book" "$work/possible.contract"
"$law" --backend sat --scopes diagram verify "$book" "$work/possible.contract"
"$law" --backend diagram verify "$book" "$work/agreement.contract" || test "$?" = 2
"$law" --backend sat verify "$book" "$work/agreement.contract" || test "$?" = 2
```

The first two commands verify `possible()`, which uses `across some record`. The last two return a replayed vote with at least nine supporters, no permanent objection and at least one permanent member who did not vote in favour. The two solvers may select different votes. Direct reference `ask` on this example still reaches the 16-parameter limit.

### Before grounding

`law estimate BOOK` counts the work implied by the typed declarations before building any product of rows. Supply an extra quantity to include it. The command prints counts even for a book above the grounding budget and exits 1 in that case. It then names up to three clauses that each use the largest part of some limit, if that is at least one percent. A successful estimate says nothing about admissibility, dependencies or outcomes. Use `check` to build the book.

```sh
lake build law
.lake/build/bin/law estimate books/market.law 'count g:Ground (incurred(g))'
```

The market has 17 input tuples, eight heads and 13 clause positions. Witness choices turn those positions into 30 applications with 38 witness bindings. Nine applications of the shortfall clause concern the wrong ground. Each keeps its label and witnesses with a single false literal. The other 21 bodies expand normally. The extra quantity contributes two aggregate terms. Even the cells of a closed or required input count, since the completion step visits them. A checked input with 70 binary roles would need 2⁷⁰ rows, which the estimator can count without constructing one row.

[Grounding limits](../Law/Estimate.lean) apply cumulatively to a request. Products of sums contribute one term per pair in addition to the original operands. On the original survey of example books and source scenarios the largest counts observed were 1,520 inputs, 506 heads, 3,361 applications, 4,720 witness bindings, 54,374 quantified branches, 49,759 terms, 108 private questions and 204,494 expression nodes. Two outside examples needed larger witness products. The defaults below are engineering choices. Each counter describes structural work and makes no promise about elapsed time or memory.

| Counter | Inclusive default |
| --- | ---: |
| Potential input tuples | 65,536 |
| Defined heads | 32,768 |
| Expanded clause bodies | 131,072 |
| Ground addresses, including constant-false bodies | 262,144 |
| Witness bindings | 262,144 |
| Quantifier branches | 524,288 |
| Aggregate terms | 524,288 |
| Private questions | 4,096 |
| Expression nodes | 2,097,152 |

The [tests](../Tests/Estimate.lean) compare counts against grounded programs and exercise each boundary. `CheckedBook.estimate` gives counts. `CheckedBook.preflight` checks them with a configurable `Estimate.Budget`. Both accept an optional quantity after `CheckedBook.measure` checks it. A focused request counts the definitions that it has to ground, so it can fit when `estimate` says that the book does not. An evidence audit only needs the products of the selected input tables.

### A request that is still too large

A clause with witnesses `a` and `b` and conditions `p(a) and q(b)` has one application for each pair. They matter if somebody asks for the grounds of that definition. If the request only reads its answer, each witness can be bound around the conditions that mention it, which grounds two short lists in place of their product.

A focused request has three separate duties. It must report a fault anywhere in the book, compute the answers it reads, and list the grounds of those it explains. `why` explains its result. `ask`, `contrast` and `value` only compute theirs. A snapshot keeps the grounds for replay. [Estimate.Demand](../Law/Estimate.lean) lists what is read and what is explained.

If a focused request is over one of the limits above, [Estimate.factor](../Law/Estimate.lean) rebinds the witnesses of clauses that it reads and need not explain. It first tries to keep the grounds of every result that is read, so `ask` fits whenever `why` does. Each step rebinds the clause that brings the whole request closest to its limits, and the search stops when the request fits. It is not exhaustive, so it can miss a combination that would fit. The new book is checked from the start. If no such choice fits, the request reports the first count.

The same truth value is not enough to keep a fault. In `bad() if live(x) or not bad()` with a witness `x`, one live person makes the rebound condition true, and the reference that makes the book invalid disappears. So these clauses stay as they are:

- a clause of a definition that reads itself, directly or through others
- a clause that asks a private question
- a clause that reads an incomplete required input

Every dependency between tuples follows a reference between their definitions, so a loop never leaves the first group.

| | Preserved? |
| --- | --- |
| A request within the limits | Never rewritten |
| Faults in the book | Yes, the clauses above are left alone |
| Grounds of the explained results | Yes, each with its witnesses |
| Provision switches | Yes, a rewritten clause keeps its label |
| Answers | Yes |
| The list of open inputs that an answer could depend on | It can be shorter. If one witness makes a supporting condition true in every record, the inputs of the others are no longer listed. |

[clause_correct](../Law/Factor.lean) proves that a rewritten clause holds exactly when some application of the original does. It assumes a reading of formulas in which domains are nonempty, `and` and `some` have their usual meaning, and only the roles named in a formula matter. It says nothing about faults. That the grounder is such a reading, and that faults survive, is [tested](../Tests/Rebinding.lean) by comparing refusals and complete explanations of both forms on the example books and on generated ones.

### Which bodies can be skipped?

The [dated amendments test](../checks/test-backends.py) has 14 sections, 18 date labels and two years. A table maps a section, old date, replacement and year to a decision. Each of its 22 clauses fixes three arguments, for example `effective(y) and s = @S0 and x = @D0 and z = @D1`. Of 199,584 applications in that table, only 44 require expanding the body. The test checks both years in one book and inspects all 22 grounds of one decision.

The [plan](../Law/Estimate.lean) collects role-to-constant equalities required by a conjunction, including numeric equalities in either order. After unit and canonical numeral checks, `y = 2` and `2:Year = y` give the same filter. It stops at disjunctions, negations and binders. A matching assignment must still satisfy the entire original body.

[Book.rejected_body_false](../Law/Book.lean) proves that if ordinary grounding succeeds and a required constant fails to match, the resulting expression is false under every assignment of its calls. The theorem assumes success. Clauses containing private questions or references to an incomplete required input stay dense so that an impossible branch cannot hide a missing cell or an invalid question.

A fully supplied required input gets the same optimization as a closed table. Once the types of the recorded tuples have been checked, the estimator compares the number of distinct keys with the size of the product. An explicit negative or a named finding supplies a key. Duplicating a row cannot supply another key. The evidence policy remains in force if a later record omits a row.

The [grounder](../Law/Book.lean) keeps every head, witness binding, provision switch and addressable ground. An impossible application can still be named by `applies`, inspected with `why` and matched across amendments. The address budget uses the ordinary write limit as its ceiling. The linker separately charges the writes and expression nodes of the selected schedule, including repeated rounds in recursive components. Tables with too many addresses can still exceed the grounding budget even if most bodies are impossible.

### Why count applications separately?

Two outside books combine several roles even when most facts are fixed. A priority clause tries two numbers for each ordered pair of rules at each turn. A kinship clause tries a common ancestor and two path lengths. The totals below include all other clauses in each book. The kinship test annotates the two lengths and the resulting degree with the same unit.

| Book | Heads | Applications | Witness bindings | Expression nodes |
| --- | ---: | ---: | ---: | ---: |
| Priority | 2,870 | 116,617 | 192,036 | 1,715,487 |
| Kinship | 1,694 | 89,056 | 243,694 | 864,182 |
| [Districts regression](../checks/test-backends.py) | 32 | 131,072 | 262,144 | 786,432 |

The last book checks 32 districts with two witnesses chosen from 64 electors. A reported fact and an objection must come from different electors. One disputed fact is open. The checker retains all 4,096 possible grounds for a district but only one can support the decision in the first district. The second has the same elector on both sides and fails. A separate example uses four witnesses on each application and reaches the binding limit in half as many applications.

The first limits of 65,536 applications and 131,072 bindings rejected both outside books. The defaults now cover the two products and still reject the next expanded body, the next binding and an oversized expression tree separately. A larger witness product gives no additional room for input tuples, output cells, expression nodes, replay work or Boolean enumeration.

### From a schedule to an answer

The signature experiment measures **linked writes before any final query**. A filing exists if someone signed. The single scope asks whether any record contains a filing. The nested scopes ask whether, in every record, varying just the first half of the signatures can produce one.

| Signatures | Filing alone | One scope | Two nested scopes |
| ---: | ---: | ---: | ---: |
| 4 | 9 | 156 | 197 |
| 8 | 17 | 4,372 | 4,661 |
| 12 | 25 | 102,428 | 104,093 |

Run `lake env lean --run experiments/scale/Estimate.lean` after `lake build law` to reproduce the [measurements](../experiments/scale/Estimate.lean). They include a settled 64-person relation, a product of sums, the filing examples and the inquiry search.

[Inquiry](../Law/Choice.lean) charges one visit per search state, including unsuccessful branches, cache hits and earlier depth attempts. The default limit is 100,000 visits. The preliminary test of whether the entire menu suffices is separate. On [the office question](../books/inquiry.law) the district-first ordering costs 13 visits, the district-last ordering costs 20, and both yield a replayed tree of depth two. Omitting the western office makes the task infeasible before search. `Choice.Problem.inquireWith` lets a caller supply a smaller budget and inspect visits. Exhaustion is a search failure, distinct from infeasibility.

The 12-signature book asks a question with a one-bit answer. One scope visits 4,096 settings and emits 102,400 private copies. The two nested scopes visit only 128 settings altogether but emit 104,064 copies because the outer replay includes the inner program. The experiment also checks 270,337 and 275,010 scope expression nodes against the actual circuit. Raising the ceiling from 16 to 20 would multiply the maximum number of settings per scope by 16.

The [linker](../Law/Link.lean) first charges clause references during whole-book validation. For a selected recursive component it counts the initial empty heads, one simultaneous pass per head, and the final applications. It checks that work before expanding the component. A reference scope pays for the earlier writes that it reads, directly or not. An [index](../Law/Trace.lean) of the latest write to each register finds them without scanning the rest, so the cost does not depend on where unrelated definitions were placed. [slice_eq](../Law/Trace.lean) proves that the result is the slice of a full backwards scan. After slicing, it checks the product of the slice size and the number of settings before allocating private registers. Nested questions spend a common budget.

| [Expansion limit](../Law/Expansion.lean) | Inclusive default |
| --- | ---: |
| Nodes in `applies` disjunctions | 2,097,152 |
| Ordinary writes, including input rows | 262,144 |
| Nodes in ordinary writes | 4,194,304 |
| Earlier writes read by scopes | 16,777,216 |
| Alternative settings across scopes | 131,072 |
| Private replay copies | 524,288 |
| Nodes in copies and question results | 4,194,304 |

The [15-voter test](../checks/test-backends.py) needs 31 × 32,768 = 1,015,808 copies. Reference and SAT with expanded scopes report the copy limit. Diagram scopes avoid this expansion and verify the same claim. A small unrelated question remains available. The [diagram builder](../LawSearch/Diagram.lean) separately limits allocated nodes to 100,000 and cached operations to four times the node budget. No backend switches automatically.

The [boundary tests](../Tests/Expansion.lean) use small `Expansion.Limits` values with `scheduleTablesChecked` for ordinary components and `Schedule.expandWith` for scoped replay. The latter returns the model together with cumulative replay counts. A supplied low-level schedule already contains its ordinary writes. To apply their construction limits, start at the linker.

### Exporting a result

The standard CLI [checks compact JSON](../Law/Serialization.lean) against 16 MiB per successful payload, excluding the final newline. Every accepted payload uses Lean’s normal printer. A failure reports the first lower bound known to exceed the allowance. A completed verification with counterexamples also needs space to show its evidence. If the report cannot be delivered, `verify --json` exits 1 with a [failure envelope](amendments.md#failure-reports). The same rule applies to snapshots.

The portable program first checks a lower bound from its instruction count and repeated labels and bindings. The final byte check walks the JSON tree before building its compact string. This still requires constructing the tree. It does not bound all memory use or the size of ordinary prose output. The [serialization tests](../Tests/Serialization.lean) include non-ASCII text, escaped control characters, exact byte boundaries, earlier snapshots and an oversized counterexample.

## Cheap deductions before search

A partial record can yield a sound bound on a signed sum. For an undecided term with coefficient `k`, add the interval from `min(0,k)` to `max(0,k)`. For a settled term, add its exact contribution. If the comparison is constant on the entire interval the answer is settled for every completion. Otherwise continue solving. For example, equality can fail at both endpoints and hold in the interior.

Two distinctions matter.

- **Imprecision and dependence.** Both values remaining possible in an approximation is inconclusive. To establish dependence, exhibit admitted settings giving each result. To establish a constant answer, also establish that its domain is inhabited.
- **Identity and a hint.** In the reader `x` and `x ∧ y` can both suggest splitting on `x`. Group contributions only when the same register is read, possibly through copies and negations. This settles the [watch roster](../books/watch.law) without splitting. The Lean interval pass conservatively treats repeated unsettled operands separately.

[Program.analyze_correct](../Law/Program.lean) applies after any prefix, including overwrites. The linker checks references and strict dependencies before using the new arithmetic simplification in residual programs. This keeps a decisive count from masking a missing input or a cycle.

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

For search, compile a focused goal into an AND-inverter graph, with Boolean inputs for the original parameters and internal gates for computations. The [SAT compiler](../LawSearch/Search.lean) uses integer thresholds and Lean's [verified conversion to clauses](https://lean-lang.org/doc/api/Std/Sat/AIG/CNF.html#Std.Sat.AIG.toCNF_equisat). By default it invokes CaDiCaL once per goal. A [solver adapter](../LawSearch/Solver.lean) can supply a model or proof for those same clauses. Positive witnesses are checked against the clauses and replayed with `Model.run` on the same linked model. Rebuilding with evidence settled could change the alternatives. Negative answers use [LRAT proof checking](https://lean-lang.org/doc/api/Std/Tactic/BVDecide/LRAT/Checker.html#Std.Tactic.BVDecide.LRAT.check_sound).

**What a successful check establishes.** The [arithmetic proof](../LawSearch/Arithmetic.lean) covers the unary recurrence, binary adder, negative offsets and all five comparisons, then expression lowering and register writes. The [graph proof](../LawSearch/ArithmeticAIG.lean) instantiates those laws on the actual graph builder. A graph extension preserves all earlier gate values. For a successful translation the following results hold.

| Result | Meaning |
| --- | --- |
| `Search.checked_domain` | A checked refutation excludes every setting of the supplied assumptions. Positive admission still requires a witness checked directly against those assumptions. |
| `Search.goal_iff`, `Search.checked_goal` | A satisfying assignment exists exactly when an admitted setting of the focused parameters produces the requested value in `Model.run`. A checked refutation rules out that value. |
| `Search.checked_pair` | If the two-record search is refuted, some function of the named reports gives the promised answers on all admitted settings of the supplied [task](../LawSearch/Observations.lean). An accepted separating pair rules out every such function. |

The proof begins at a linked model or task. The [common verification path](../Law/Contract.lean) prepares properties and signatures for each backend. [Column projection](../Law/Projection.lean) selects inputs and provider answers, and the [search layer](../LawSearch/Challenges.lean) builds one disjunction per projected row. Every proposed pair is checked again on the original input rows. Constructing these tasks, building the model, invoking the solver and presenting results remain outside the proofs. The diagram algorithms are tested. When `--scopes diagram` is selected, the SAT theorem applies to the model **after** scope reduction.

## Treat alternatives as a binding operation

Keep the scheduler's dependency and stratification checks. At the point where the linker currently calls `Gate.emit`, retain a reference to the earlier slice together with the quantifier, the hidden identities, the left and right report ports and the body. The existing expansion remains an interpreter for small scopes. [Diagram.reduce](../LawSearch/Reduce.lean) instead evaluates the program through its last scope, then emits shared decision nodes as private Law registers. It retains all ordinary assignments in their original order. Each binding reads its compiled condition. Replaying a candidate uses this reduced program with the same provision pins, without reinterpreting the alternatives on newly settled facts. The [comparison tests](../experiments/scale/DiagramTest.lean) check every output and ground of the reduced program against explicit expansion on small records.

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

A free-input projection must eliminate the hidden inputs or preserve their binder in an explicitly supported format. Do not move a quantifier past a choice, negation or another scope without proving the transformation. Selecting one action for a report shared by many records is stronger than finding some action in each record.

## Why several evaluation methods

[Darwiche and Marquis](https://arxiv.org/abs/1106.1819) compare representations by the queries and transformations they support. Three tradeoffs matter here.

- The [packed evaluator](../experiments/bitsets/README.md) batches complete assignments. It gives a useful independent comparison for moderately wide products. SAT is attractive when a single counterexample suffices. Its worst case can still be exponential.
- [Reduced ordered decision diagrams](https://people.eecs.berkeley.edu/~russell/classes/cs289/f04/readings/Bryant%3A1986.pdf) share identical branches and support projection by combining cofactors. Trial them for repeated interactive restrictions and small projected answers, with a node budget. Try grouping related cells, particularly paired records in a summary test. Ordering matters, and [some weighted thresholds](https://arxiv.org/abs/1401.5860) are large under every order. A diagram need not become the storage format for every book.
- Counting distinct observable summaries requires [projected counting](https://arxiv.org/abs/1507.07648). Count each summary once regardless of how many records realize it. Count records over their original roster, never over auxiliary solver variables. Neither count supplies weights or votes. Plans, adaptive inquiries and weighted evidence keep their separate contracts.

## What runs and what remains

| Layer | Implemented | Open work |
| --- | --- | --- |
| Admission | [Book.Request](../Law/Book.lean) checks a proposed witness directly on the domain. The SAT path uses reference admission up to 16 bits. Both symbolic methods admit the open 100-signature book. | Handle tautologies and disconnected factors efficiently, preserving the chosen counting roster. Witness admission conservatively retains the original domain expression. |
| Witness search | Explicit and inherited contracts, projected inputs and [whole-table preservation](../experiments/observations/README.md) use SAT or diagrams. The graph translation and checked refutations are proved at the linked model. | Prove the construction of projection tasks and support independent, versioned replay of submitted evidence. |
| Scoped execution | [Schedule](../Law/Link.lean) records each binding once. [ScopeLaw](../LawSearch/ScopeLaw.lean) proves the semantic elimination law. A [diagram interpreter](../LawSearch/Diagram.lean) handles nested scopes with shared nodes. Two scopes over 100 signatures take five stages and 5,050 allocated diagram nodes. | Prove that the concrete implementation realizes the elimination law. Characterize order sensitivity and enforce budgets across the whole request. |
| Portable answers | [Diagram export](../experiments/scale/Portable.lean) stores the domain, answer and grounds in a single DAG. A [Python reader](../experiments/scale/check-diagram.py) compares every retained setting in four cases. | The export carries conditions, not the original program. Keep [snapshot v1](../checks/snapshot.cjs) for independent replay. |

Separate resource exhaustion by phase. A timeout, invalid certificate, unsupported operation or oversized representation must never become a legal answer, an awaiting input, or a successful verification. The reference limit remains 16 bits per enumeration.

## Diagnostics at the search boundary

[Failure reports](amendments.md#failure-reports) keep the phase in which work stopped, including admission, scope expansion, diagram construction, search and replay. The reference evaluator counts parameters per enumeration. A limit on admission can occur before any property is evaluated. The SAT adapter uses a ten-second allowance per solver call. It recognizes exit 124 from the timeout wrapper. A kill alone leaves the search incomplete. A purported solution with invalid evidence is rejected.

Lean callers can use `Evaluation α` (pure) and `Execution α` (effectful) with the `*Checked` operations to retain [structured reasons](../Law/Failure.lean). Existing text-returning operations render at the boundary. An in-process solver now implements `proposeChecked`. A custom engine supplies `linkChecked` and `refuteChecked`. The external DIMACS and LRAT interfaces are unchanged.
