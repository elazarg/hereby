# Meaning and verification

## A world and a condition

A world gives a Boolean value to every parameter. The following identities determine which occurrences must agree.

| Parameter | Identity | Typical query |
| --- | --- | --- |
| Finding | Name shared across input cells | What must we learn? |
| Pending finding | Unlisted tuple of an explicitly open input | Which assessment is missing? |
| Adjustable settled input (explorer) | Cell and starting value | What if the record supplied a different fact? |
| Provision | Clause label shared across all its applications | What would repeal change? |
| Provider | Coverage key and subject tuple | Which uncovered answer matters? |

A condition is an expression in parameters. Substituting a condition for a parameter can correlate several cells or link two previously separate questions. The executable notation supplies fixed values, shared names and their complements. The Lean API accepts arbitrary input expressions. By default distinct unfixed parameters vary independently. An assumption restricts the record to assignments satisfying its condition on inputs. Every condition in the circuit continues to have an evaluation at any assignment. Queries and choices use only admissible assignments.

In a given world, a ground application holds if its provision is on, its body holds, and its coverage key, if present, holds. A defined tuple holds if any of its applications holds. For an uncovered tuple, the provider answer supplies its value instead. If `g` is the guard, `q` the disjunction of enabled bodies, and `u` the provider answer, the condition is

```text
(g ∧ q) ∨ (¬g ∧ u)
```

Negation, counting and summation interpret the entire expression in the same world. This matters when the same finding appears more than once. For example, exactly one of `p` and `¬p` holds even if neither entry has a settled value on its own.

### Which alternatives are in scope?

A list of input cells selects the distinct finding parameters in their evidence. The keyword `record` selects findings, pending findings and provider answers. Provisions and edits to settled inputs stay fixed. Write `w[v]` for the world obtained by replacing the selected parameters by assignment `v`. Each occurrence of a replaced parameter sees the same value. Let `A` be the admissibility test and `Q` the question. Write `L` and `R` for the vectors of answers to the left and right calls after `matching`. Ordinary reports repeat the same call on both sides. The empty vectors agree everywhere.

```text
across every    ∀ v, A(w[v]) → R(w[v]) = L(w) → Q(w[v])
across some     ∃ v, A(w[v]) ∧ R(w[v]) = L(w) ∧ Q(w[v])
```

The unchanged assignment is admissible. It matches when `L` and `R` are identical. Different questions may leave no matching alternative even when the underlying record is fully settled. Then the universal is true and the existential false. Only the right reports are recomputed in the alternative. The scheduler checks both sides. Nested scopes apply the same operation to the world chosen by the enclosing scope. Two independently named findings constrained to agree can move together even when changing either alone is impossible.

Fix a menu of actions. Suppose that for every record there is an action that works in all records sharing its reports. Then an action can be chosen as a function of those reports alone. With a further request, the first observation determines the request. The first observation and the reply together determine the action. The request itself need not be a separate input to that final function because the initial observation determines it. See the [worked example](books.md#what-may-a-decision-depend-on).

A labelled application reads the disjunction of its matching witness bodies, including the switch and coverage test. It never includes another clause's contribution or an uncovered provider answer. This lets a weaker ground depend on the absence of a stronger ground for the same relation without consulting the entire conclusion.

## Where Lean fits

A rule has the same meaning whether a parser or a Lean definition built it. The important choice is what the rule exposes. A function from worlds to Booleans suffices to run a rule in a given world. It can also be enumerated over a supplied finite set of worlds. The function type alone does not identify its input cells, separate clause applications, or tell the scheduler which recursive references occur under negation.

[Quorum](../Law/Examples/Quorum.lean) demonstrates three ways to work. The proposition `enough present seats` uses ordinary Lean arithmetic. The definition `byThreshold` uses Lean division to compute a fixed minimum from the roster, then builds a condition over attendance. The definition `byWeights` represents the inequality directly. Lean proves that all three agree for every roster and assignment. [The book](../books/quorum.law) uses the weighted form. A test compares the parsed book with the Lean threshold definition for every assignment to its five seats.

This division of work lets a Lean library calculate constants, construct rules and prove properties about them. Authors of books can inspect the resulting rules in a controlled vocabulary. Running the text reader never requires evaluating user-supplied Lean code.

The [publication experiment](../views/README.md) chooses `Book` as the object that survives editing. Its roles and clauses are still available there. Grounding discards some of this structure. A reduced answer can discard even the distinction between two arithmetic comparisons. Publication checks the recovered source object, including its assumptions. The correspondence between a predicate and the words chosen for it requires human review.

## How a book becomes executable

[Composition](../Law/Compose.lean) can assemble several source fragments into one `Book` before grounding. It checks the signatures at each explicit `supply` and keeps file origins separately for inspection. A supplied relation goes through the ordinary scheduler, including checks for recursion across fragments. The [examples](definitions.md) test this interface by comparing conclusions and grounds with the original books supplied with the derived facts.

1. [Text](../Law/Text.lean) reads a book and records grammar positions for transcription. The [type checker](../Law/Types.lean) checks bindings, role identities and dimensions on the [source tree](../Law/Syntax.lean). A `CheckedBook` keeps the source and its signatures. [Grounding](../Law/Book.lean) assigns values from the finite domains and erases unit annotations. These checks are executable. The circuit proofs below begin after this step. The resulting clauses have ground heads, named witnesses and bodies over ground atoms.
2. [Link](../Law/Link.lean) checks every reference before simplifying any condition. It substitutes literal inputs, including the omitted cells of closed relations, and simplifies decisive conjunctions and disjunctions. It then builds a graph on ground tuples. Each strongly connected component runs after its prerequisites. An edge through negation, coverage, an aggregate, a labelled application or an alternative question must cross a component boundary. A shared unknown remains open even if one of its values would break a cycle.
   The graph algorithm proposes lists of keys and a recursion flag for each component. [`Schedule.check`](../Law/Link.lean) looks up those keys in the settled tables. It checks unique producers, ownership of applications, availability of reads and delivery of every requested root. Both sides of a report must be available before a private question runs. A plan may reorder independent components.
   `Book.buildFor` and `Book.buildRelations` start with the requested tuples and collect prerequisite components in reverse schedule order. They type the entire book, check references and cycles throughout, and enforce every assumption. A definition that the request never reads is not grounded if grounding could find no fault in it: it reads no incomplete required input, asks no private question, has clauses and no coverage key, and is not in a loop. [Estimate.focus](../Law/Estimate.lean) decides this from the source. So a mistake elsewhere in the book is still reported, whatever is asked. They emit code for the selected components and retain the inputs and provision names. If the rest is still too large, some witnesses of definitions that the request need not explain are [bound separately](scale.md#a-request-that-is-still-too-large), which removes their own grounds and no others. Definitions in a loop are never rewritten, since that could hide the loop. Thus an unrelated large definition or expensive replay can exceed a limit under `check` while a narrow `ask` succeeds. `Book.build` emits the whole schedule.
3. [Model](../Law/Model.lean) gives each tuple and each application a separate wire. A positive recursive component begins with all its tuples false. If an iteration changes the extension, it adds at least one tuple. There are at most as many additions as possible tuples. One final pass records the applications supported at convergence. These can include circular grounds. They are local explanations of the fixed point, and do not constitute independent proofs from the inputs.
   The linker gives each scoped question a private node. For `across` it traces the needed assignments backwards, then replays them in order with private registers for each setting. Nested questions are already assignments. Original rule hits stay available to `why`. Only public heads and grounds appear in query results.
4. [Program](../Law/Program.lean) can execute these assignments in a world or compile them into [expressions](../Law/Logic.lean) by substitution. Queries and alternative replays share a backwards pass that retains just the assignments needed for the requested outputs. When tracing a write it removes the destination from the live set before adding the reads. This preserves updates that depend on a previous value of the same cell.
5. [Decision](../Law/Decision.lean) traces the reachable parameters backwards, eliminates selected findings, and tabulates the others in a fixed order. Removing equal branches can erase a dependency while preserving distinct grounds. An unconditional result can have no unconditional application.
   When assumptions are present, omit free settings with no admissible extension. Each remaining setting receives the conjunction over its admissible extensions for `--all`. The dual `--some` complements both the test and the universal answer. A subtree may stand for both branches when it still fits every retained row. The output can be arbitrary outside this domain. For a distinguishing witness we instead require the conjunction of both domains and the disagreement, so an example path can always be completed.
6. [Choice](../Law/Choice.lean) groups admissible worlds by their visible tuples. The actions safe in a group are the intersection of its acceptable action sets. A group with no common action can be reduced to an inclusion-minimal obstruction. The report query repeats this test over subsets of a supplied menu.
7. For `inquire`, failure with all reports proves that no sequence will suffice. Otherwise the fixed menu bounds the worst-case depth. Try increasing depths, stopping at a common action whenever one exists. At each split a report succeeds if every realized reply leads to a solution with one fewer request available. A report constant on the remaining records cannot help. The search caches failed sets of cases at a given budget. A separate interpreter replays the tree on every admissible case, with access only to requested reports, and checks the depth and every action offered.

## Reading several events together

[Model.enumerate](../Law/Decision.lean) underlies planning, totals and projection. Supply the union of the required ports and a function that extracts one row. For example, with `m` built from the filing book,

```lean
let action := Wire.cell ⟨"feasible",["Di"]⟩
let report := Wire.cell ⟨"visible",["Cy"]⟩
let (parameters,rows) ← m.enumerate [action,report] fun on state =>
  (on,state action,state report)
```

Only read the selected ports in the callback. These can be input or output cells, grounds, or explicit parameters. The header lists the varying dimensions. Each `on` is the true subset of that list in one admissible assignment. A shared finding or its complement introduces a single dimension. A finding used only in an external judgment must still be requested, for example with `.param (.finding "report")`. Enumerating the original model preserves the alternatives that a rule can consider. Settling the evidence and rebuilding for each assignment could change them.

The caller can vary or repeal provisions explicitly. The traversal rejects hidden query parameters, unknown ports and more than 16 combined dimensions. It gives no probabilities. A legal reading and an actor’s choice can both be encoded as named findings. An external evidence model must specify which events carry judgments, what supports conditioning and which dependencies it assumes. A provider answer or an additional representation of the same event gets no automatic share of any mass. The [archived confidence experiment](../archive/v1/experiments/confidence/README.md) is independent of this kernel. Its [successor](../experiments/confidence/README.md) builds such a model on these records and proves that its rows are the admitted assignments.

## What Lean establishes

| Theorem | Statement in brief |
| --- | --- |
| `Expr.eval_linear` | A signed comparison adds exactly the weights of the true entries before testing the threshold. |
| `Expr.eval_subst` | Evaluation commutes with substitution for every condition, including counts and totals. |
| `Expr.eval_specialize` | Simplification preserves evaluation in every world agreeing with the fixed inputs. |
| [`Stratum.correct`](../Law/Stratum.lean) | A component with distinct heads, distinct application targets and the stated edge restriction computes the least solution of its rule equations. Every application wire reports exactly whether its clause holds at that solution. |
| [`Stratum.checked_correct`](../Law/Stratum.lean) | Whenever the scheduler's [component compiler](../Law/Link.lean) returns code, it satisfies those least-solution and ground equations for every initial environment. |
| [`Schedule.check_correct`](../Law/Schedule.lean), `Schedule.Chain.covers`, `Schedule.Chain.unique` | For an empty question index, an accepted plan expands to the specified program. Its components come from the supplied index in dependency order. Every requested key has a producer. In every world each component remains a least solution in the final state, including its supported applications. |
| [`Alternatives.replay_correct`](../Law/Alternatives.lean) | Reading a private register after replay agrees with running the same steps on the replaced inputs, provided the steps leave parameter ports alone. |
| [`Alternatives.batch_correct`, `Alternatives.reduce_correct`](../Law/Replay.lean) | With the freshness and read conditions below, all settings coexist in private registers. Each demanded port agrees with a separate full run. The resulting test quantifies over exactly the admitted alternatives that match the current reports. |
| `Alternatives.record_complete` | Replacing only reachable record parameters, including those in the assumptions, preserves the admissibility, observation and answer of a full replacement with the same provision switches and settled inputs. |
| `Alternatives.eval_agreement`, `Alternatives.universal`, `Alternatives.existential` | Agreement tests equality of report vectors. Given correct answers and observations at the replay ports, the final gates quantify over admissible matching replacements. |
| `Program.slice_correct`, `Model.focus_correct` | The selected assignments give the same result at every requested port. The two initial states need only agree on the inputs of the slice. |
| `Program.residual_correct`, `Model.prepare_correct`, `Model.prepare_parameters` | Propagating fixed values and slicing again preserves each requested result when inputs outside the query’s parameter list keep their declared defaults or interventions. The parameter list stays unchanged. |
| [`Model.enumerate_ok`](../Law/Decision.lean) | A successful enumeration returns the prepared parameters and exactly the projected rows of their admitted settings in enumeration order. |
| `Program.run_correct`, `Program.compile_correct` | The sparse evaluator and compiled expressions both agree with the functional assignment semantics. |
| `Model.correct`, `Model.grounds_correct` | In every world each wire and the list of supported applications agree between compilation and execution. |
| `Decision.tabulate_correct` | The reduced decision gives the original function with the listed parameters set by the reader and all others fixed at the base. |
| `Model.residual_correct` | For given free and hidden parameters, the residual holds exactly when the compiled condition holds for every hidden assignment. |
| `Decision.fit_correct`, `Decision.within_correct` | Reduction preserves each row of a consistent partial truth table. At every realizable setting the constrained answer holds exactly when every admissible extension passes. |
| `Decision.project_correct` | With given free and hidden parameters the projected domain holds exactly when an admissible completion exists. |
| `Decision.separate_correct` | On the supplied parameters, the disagreement tree is true precisely where the given domain holds and the two functions disagree. |
| [`Projection.factors_iff`](../Law/Projection.lean) | An answer factors through a summary on the admitted worlds exactly when any two admitted worlds with the same summary give the same answer. This is the abstract criterion. Expansion and the grouping algorithm are tested separately. |
| `Projection.common_rule_iff` | A single decision function of a declared profile works for all subjects exactly when no two admitted record and subject pairs agree on that profile and differ in outcome. |
| `Choice.eval_policy` | Given an accurate test of observation equality, the policy expression means one acceptable response per realized observation. |
| `Choice.uniform_iff`, `Choice.inquiry_iff` | The local safety tests are equivalent to a response function of the reports, or a request function and a response function with the specified information at each step. |

The separate [LawSearch](../LawSearch.lean) library builds on these results. For a successfully compiled SAT query, [`Search.goal_iff`](../LawSearch/ArithmeticAIG.lean) equates satisfiability with an admissible assignment to the focused roster that gives the requested value in `Model.run`. The proofs include the actual [signed threshold gates](../LawSearch/Arithmetic.lean) and repeated writes. A checked LRAT refutation rules out every assignment to a domain (`checked_domain`), every witness to one polarity (`checked_goal`), or every pair of records that agree on the declared reports and differ on the promised answers (`checked_pair`). The last theorem gives existence of a decoder. [`Task.replay_sound`](../LawSearch/Observations.lean) gives the converse evidence from an accepted pair.

These statements start at the supplied domain, linked model or observation task. Building the task for a column projection, interpreting a contract, solver I/O and concrete decision diagrams remain tested. A SAT check with diagram scopes proves a claim about the [program after scope reduction](../LawSearch/Reduce.lean). See [admission and trust](scale.md#admission-and-trust).

### What a successful schedule certifies

Suppose `final` reads `first` and `second`. Either order for the first two components works. A plan that computes `final` too soon, forgets `second` or overwrites `first` must fail, even if a particular record would give the same answer. The [schedule tests](../Tests/Schedule.lean) submit damaged plans directly and compare the accepted orders across input edits and provision switches.

For ordinary rules the [proof](../Law/Schedule.lean) starts with the specialized definition index, supplied inputs and requested keys. It derives each call to `Stratum.checked_correct` from success of the emitter. Later writes preserve earlier answers and grounds. Leastness is local to each component with the other cells held at their final values. This allows a later rule to negate an earlier conclusion. The statement is pointwise in the world, including edits retained as parameters. It leaves the choice of admitted worlds to the caller.

The [replay proof](../Law/Replay.lean) treats one expanded question over a given program prefix. Its parameter ports must be read-only, its scope number fresh, its hidden keys distinct and its left reports outside the new copy space. Under those assumptions the proof derives the replay observations used by the quantifier, including the empty-match cases. The tests exercise these obligations with sibling and nested scopes and with and without an admission constraint. Deriving the obligations for every emitted prefix, validating the choice of hidden keys and covering the direct path without replay remain open for mixed schedules.

The checker can verify a proposed dependency order without proving the graph algorithm always finds one. Parsing, assembly, grounding, selection of literal inputs for specialization, construction of the index, assumptions, requested roots and exported metadata still need independent checks. So do query parameter ordering, [amendment alignment](amendments.md), grouping, obstruction and optimal tree search.

To inspect the axioms used by these theorems, import `Law` in a Lean file and run the following commands with `lake env lean`.

```lean
#print axioms Law.Schedule.check_correct
#print axioms Law.Schedule.Chain.covers
#print axioms Law.Schedule.Chain.unique
#print axioms Law.Alternatives.batch_correct
#print axioms Law.Alternatives.reduce_correct
```

The engine has no dependency on the metatheory. The [realization package](../experiments/realization/README.md) imports both projects and proves links for specified readings of a book. [What does a book represent?](realization.md) explains the mathematical questions.

## What we compare

`node checks/components.cjs` computes reachability by graph traversal on all 512 directed graphs of three vertices. It checks the editable program on each admissible seed set, including grounds that become true only after another route has already succeeded. It compares negation, a count and a question varying the seeds within one observation. Six graphs are also compiled as fixed source and queried tuple by tuple. This experiment crosses the parser, grounder and scheduler boundary for one family of programs.


The [interactive reader](../views/README.md#explore-any-book) retains settled facts as adjustable parameters when the unspecialized book can be linked. Both the original and editable model must pass the scheduler. The original record must pass the ordinary validation checks too. Run `python3 -B views/audit.py` and then `node views/check-explore.cjs` to compare the exported computation with ordinary specialized evaluation.

The [source cases](../cases/README.md) exercise the CLI against independent expected answers. Run `python3 -B cases/check.py` for that suite.

`lake test` checks the new examples, including agreement at all their application and result wires, invalid inputs, both vocabulary round trips, and the policy expression against grouping for every subset of two report menus. It compares both quantifiers in rules with the intersections and unions of acceptable actions for every subset of three report menus. On all 256 Boolean decisions over three input bits it compares tree depth against an independent test of the possible first and second requests.

`bash checks/compare.sh` builds two processes so that the old and new libraries can keep the same namespace. [Export](../checks/Export.lean) reads the archived books. It sends roles, domains, clauses and readings through the [exchange format](../checks/Exchange.lean). [Compare](../checks/Compare.lean) builds a typed book, grounds it once, and executes it in each recorded reading. Reference hits enter only the comparison. The test checks the result, label, head and hidden bindings, ignoring hit order.

- The corpus includes 121 successfully evaluated books, including all 73 from trial 23. It covers 791 readings, 49,068 tuples and 469,822 applications, of which 4,681 hold. The remaining book is a deliberate missing-input failure. The native tests reproduce that omission separately.
- This checks the local relational stage. Static guards such as calendar and arithmetic comparisons are supplied as finite tables. The old engine supplies earliest views and external calculation results. Coverage at this boundary is compared as posted support. Later register stages, cross-reading summaries and settlements are outside the general comparison.
- Separate comparisons use the new source books for four market notices, four mandate readings with grounds and missing keys, and 48 filing policy decisions including 384 bundle checks. The old filing reference applies a budget filter. The new book defines its own budget rule.

## Limits and next experiments

A focused query stores its selected instructions. Lean callers use `query.run world` to obtain one state and then read as many ports as needed. On a settled record, `why` uses one state for all direct applications of the tuple. If the applications depend on open parameters it still decides them separately, so unrelated witnesses need no joint enumeration.

[Program.analyze_correct](../Law/Program.lean) proves that every constant reported after any sequence of writes holds under all completions of the specified inputs. [Signed comparison bounds](../Law/Logic.lean) can settle an expression even when some contributions are still open. An inconclusive analysis makes no claim that both outcomes occur.

For repeated evaluations, `Model.prepare` starts from `Model.focus`. It substitutes the fixed inputs, including provision switches, in instruction order. An instruction becomes known if its simplified expression has no remaining inputs. A later write can make the same cell unknown again. A second backwards pass removes work that can no longer affect the requested results. In the [ratification example](../cases/us-amendment/ratifications.parts), this avoids recounting the same votes for each possible outside answer from the calendar.

Preparation keeps the original input list for enumeration, reporting and comparison. For example, a calendar with every requested date still has fallback answers in the record. The calculation can skip reading them when the calendar supplies those dates. A change to the calendar or its enabled provisions requires a fresh preparation. Saved programs retain the original instructions for independent replay.

Exact enumeration is the reference backend. Queries allow up to 16 reachable Boolean parameters, including the parameters of the assumptions and the report menu in a disclosure search. Checking satisfiability of the assumptions at build time uses the same bound. Each nested alternative query can replay its dependencies up to once per assignment of its own selected findings, also limited to 16. Several levels multiply the work. A product of weighted sums can require one conjunction per pair of contributions. These are resource considerations. Grounding and recursion can become large before enumeration. Use small explicit domains. The [opt-in checks](scale.md) search for examples on wider programs and can interpret scopes without expanding each setting.

The planner makes one final choice. The caller supplies the permitted reports. Adaptive inquiries count one unit per report and assume a stable record. Search can be exponential in the menu size even with few findings. Unequal costs, requests that alter the record and authority to request a report that depends on earlier replies require further modelling. The [registry](../books/registry.law) already represents state at explicitly named times. A general strategy for several turns would require an additional account of permitted decisions and transitions.
