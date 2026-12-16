# Inside the rule language

[Book.lean](../Book.lean) is the command-line client. Run `lake build` to compile the native executable. The `./lawbook` wrapper checks for changes before running it. For repeated runs of one build, use `.lake/build/bin/lawbook` directly. For a Lean client, choose the entry point that covers the work you need.

| Import | What it provides |
|---|---|
| [`Law.AuditReport`](AuditReport.lean) | The bilingual interface plus query, conflict and plan reports |
| [`Law.Hebrew`](Hebrew.lean) | English and Hebrew readers, printers and explanations |
| [`Law.BookRun`](BookRun.lean) | Book certification and execution with a caller-supplied catalog |
| [`Law.Relations`](Relations.lean) | The underlying rule evaluator, including [syntax](Relations/Syntax.lean) and [validation](Relations/Validation.lean) |

The original [`Law`](../Law.lean) import covers the first prototype. The [live checks](../checks/README.md) list the tests for each generation of the language.

## Portable books

Import `Law.BookRun` to use the checker and evaluator without any locale or jurisdiction. `Law.Book.loadWith catalog text` reads the core format and returns a `Certified catalog` on success. The proof of recovery and injectivity fixes the catalog. You can pass an empty list for a standalone book or add your own interfaces without editing the project. See the [executable client](../trials/19/Portable.lean).

The [standard catalog](Library.lean) contains reusable contracts and optional policies. [Edition](Edition.lean) installs language adapters and regional declarations for the CLI. A vocabulary can give an action distinct forms for a duty and a completed act. Each imported form binds participant roles, takes the shared topic and maps to one action. Two different actions cannot claim the same sentence in one language. Use the explicit spelling for dated actions or other matters. These are controlled forms with a limited lexicon. They do not implement general inflection.

[Orders](Library/Orders.lean) takes a record of names for its roles, domains and predicates. The [Hebrew adapter](Locale/HE.lean) supplies names only. [Regional definitions](Library/IL.lean) identify institutions. A statute lists which ones count for its own purposes. Importing a literal identity requires the corresponding individual in the case domain.

## Follow a decision

Start with [the market rules](../trials/12/market.ruleset) and [two readings](../trials/12/market.evidence). The reservation transfers because each reading supports a ground. No particular ground survives both readings, so the deposit remains intact.

| Step | Implementation | What to look for |
|---|---|---|
| Read | [Surface](Hebrew.lean), [Projection](Projection.lean), [Source](Book/Source.lean) | `Surface.read` detects the language. The English reader validates short or expanded calls. Quoted identifiers survive translation. |
| Bind | [Clause syntax](Book/Syntax.lean), [Lowering](Clauses.lean) | `Call.bind` applies explicit substitutions. `Clause.lower` checks that the author names exactly the witnesses omitted from the result. |
| Check | [Certification](BookCore.lean), [Compilation](Book/Compile.lean), [Layers](Layers.lean), [Anchors](Anchors.lean) | `Source.check` constructs a checked plan. Definitions can refer to earlier results and extend their own positive cases. A helper only supplies a witness if every route supplies that role. |
| Assemble evidence | [Alternatives](Alternatives.lean), [Fields](Fields.lean), [Columns](Columns.lean) | Fixed facts are shared. Named readings or field choices provide alternatives. Missing findings can be treated as false only under an explicit completeness declaration. |
| Evaluate | [BookRun](BookRun.lean), [Relations](Relations.lean) | `Certified.run` keeps each matching clause and its bindings. A single result can have several supporting matches. |
| Check a register | [Handoff](Handoff.lean), [Window](Window.lean), [Register](Register.lean) | The optional register separates observed events, certified absence and unsettled questions. See the [watch example](../trials/12/quay.ruleset). |
| Compare and settle | [Across](Across.lean), [Balance](Balance.lean) | A reading casts at most one vote per tuple. A deduction is taken once per listed trigger. |
| Present | [Hebrew](Hebrew.lean), [BookRun](BookRun.lean) | `Surface.print` produces a re-readable document. `Surface.explain` renders the decision trace for a person. Only the document has a checked inverse. |

## Execution and the register

[Indexed](Indexed.lean) joins known positive tables and orders candidate bindings by domain rank. It also schedules grounded recursive clauses. [Layers](Layers.lean) retains the exhaustive evaluator as a fallback and a reference for [differential tests](../experiments/engine/README.md). Each call must have evidence for the cells it can read. For example, a call using the same role twice reads only the diagonal of a binary relation. An earliest view can additionally inspect dates outside that diagonal. If validation or indexing fails, just that layer falls back to exhaustive evaluation. The same engine runs on both sides of calculations and the register, then on the final reading summaries.

[Role restrictions](Relations/Bindings.lean) let a focused query generate only the bindings of requested heads. The `restrict_heads` theorem proves equality with filtering the reference product on ground tuples, including the order of every witness. `fits_iff_ground` characterizes which rows are compatible with repeated arguments.

The [hash join](Indexed/Join.lean) preserves every compatible binding in scan order, up to an explicit resource limit. The [planner](Indexed/Plan.lean) joins smaller tables first, ranges any remaining roles over their domains and [restores witness order](Indexed/Order.lean). For distinct role names, distinct values within each domain and calls in scope, `candidates_eq_filter` proves that every successful plan gives exactly the list obtained by filtering the exhaustive product by those positive calls.

For typed rows and distinct domain values, [`Footprint.covers_iff`](Indexed/Footprint.lean) proves when signed evidence covers every possible grounding. [`Store.covers_viewed`](Indexed/Store.lean) also accounts for extra reads by a view. [`evaluate_initial`](Indexed/Rule.lean) proves equality with the same [clause evaluator](Relations.lean) on the full product when the document admits the record, the rule belongs to it and ordinary selection succeeds. [Validation](Indexed/Validation.lean) establishes the typing of signed cells. [Guard safety](Indexed/Guards.lean) covers every guard form, including locally bound counts and totals.

[Record lookup](Indexed/Lookup.lean), [recursive scheduling](Indexed/Queue.lean) and [layer composition](Indexed/Execution.lean) connect this clause result to the [production runner](Indexed.lean). For a checked relational plan and a validated, undisputed input, `context_exhaustive` proves that a successful unfocused run preserves all ordered grounds and the final lookup of exhaustive evaluation, even beyond the reference assignment budget. When every reference clause fits, `context_eq` also covers failures, including the exact error. See the [theorem guide and tests](../experiments/engine/README.md#from-signed-records-to-recursive-layers) for the assumptions and scope.

Lean callers of `Indexed.candidates` supply `Indexed.Tables` as a hash map from relation names to hash sets of tuples. The [orders check](../experiments/limits/Check.lean) constructs one directly. Book syntax and evidence files are unchanged.

Once the register settles, [the plan](Book/Compile.lean) carries earlier results into the later block and reading summaries. It excludes the register event relation and every result depending on that relation, including dependencies through coverage guards. A pending register still withholds the settled report. The cutoff applies to the register scan alone. An explicit read of an original finding can still see future data.

The [coverage key theorem](Coverage/Keys.lean) connects the guard required on a call to the guard requested for its ground tuple. [Witness checking](Anchors.lean) retains alternative sets of positively supplied slots, so that two positions bound to the same role can justify a witness together. For clients inspecting compiled plans, `Window.carried` replaces `Window.certificates` and each entry in `Layers.Anchors` holds a list of minimal slot sets.

## Compatibility

[Audit](Audit.lean) adds two independent queries to a certified book. `Certified.conflicts` groups direct oppositions by reading and typed action. `Planning.search` checks a product of hypothetical performance fields. [Compatibility](Compatibility.lean) certifies the finite explanations without depending on any legal vocabulary. See the [query contract and examples](../trials/21/RESULTS.md). A conflict is reported at the first stage where both actions are in scope.

The [occurrence](Library/Occurrences.lean) and [priority](Library/Priority.lean) interfaces use ordinary rules. They preserve identity and select maximal candidates respectively. Neither assumes what counts as a legal conflict.

[Planning.strategy](Strategy.lean) adds an optional Lean query over a family of planning books. It compares feasible bundles with strategies that can depend only on the information available before acting. The [filing experiment](../experiments/filing/README.md) tests report timing, deadlines, releases and the cost of asking.

## Reasoning across observations and moves

Import [Law.Modal](Modal.lean) for tests, composition and knowledge relative to a supplied observation. [Law.Modal.Intervention](Modal/Intervention.lean) adds rounds in which one actor chooses a move per observation and passes every possible outcome to the next stage. Use [Law.Modal.Strategy](Modal/Strategy.lean) and [Law.Modal.Procedure](Modal/Procedure.lean) for the reductions to the existing solvers. The [operator guide](../docs/semantics/operators.md) explains the laws, how to define an operator in a client and when to use a plain test. The [handoff](../experiments/handoff/README.md) combines these queries with a checked book.

## Actions and articles

[Actions](Actions.lean) encode status and the presence of a target and time in a relational key. Arguments are actor, optional target, matter and optional time in that order. Names like `[may] appeal` are internal to the interpreter. The reader reserves all five status headers with all four target and time shapes, including in fulfillment names and register effects. Use the structured action spelling in findings, clauses and evidence. [Clauses](Clauses.lean) resolves the action arguments and lowers prior performance to an event test plus a time comparison.

The `articles` command prints the per-reading block with one condition per line. [Articles](Book/Articles.lean) removes quotation marks only when the same boundaries can be recovered. The printer checks the inverse on the entire document. `expand` shows the bindings and `shorten` restores compact clauses. See the [worked example and limitations](../trials/16/RESULTS.md).

## Quantity bounds

A value supplied by evidence can be compared directly with a natural number. For example, the condition `"months" exceeds 6 "months of imprisonment"` checks that the role belongs to the named domain. Use `is below` for a strict comparison against one literal and `is less than` against another expression. The other operators are `is at most`, `exceeds`, `is at least` and `=`. Numeric equality requires natural quantities. The existing `equals` compares identities in any one domain. See the [two alternatives](../experiments/structure/limits.book) in one book.

A literal bound costs no binding and need not appear in the evidence. Its role still needs an independent source if it is a hidden witness. Each domain used in arithmetic must contain only canonical decimal natural numbers. The book compiler checks even unused entries. The domain name supplies the unit, so an amount in months cannot be tested against a bound in years. The author chooses the units and supplies any conversions. Role substitutions leave the unit unchanged.

### Exact expressions and grouped totals

```text
3 × "fee" = 2 × "value"
1000 × "gap" is less than "total"
"cost" + 1 "energy" is at most total "charge" over "cell" in "available"
```

Write sums on either side. Each term is a role, a positive integer multiple of a role, or a natural number followed by a quoted unit. Omit a multiplier of one. All terms must have the same unit. The comparison needs at least one numeric role. Intermediate results have arbitrary precision and stay outside the domain. Write exact proportions by cross multiplication and check any required denominator conditions separately.

The right side can also be a grouped total. The last example ranges over the charge and cell columns of `available`, keeping every other argument fixed, including the pilot. Each distinct supported tuple contributes once. Use an input key to reject conflicting amounts for the same cell, or `with one` to require exactly one. Filtering and exceptions belong in the relation being totaled. The empty complete group sums to zero. As with an exact count, the grouping arguments can be renamed with `using`, the local columns cannot be rebound, and the relation must have unconditional coverage. See [worked examples and limits](../experiments/quantities/README.md).

Lean clients can keep constructing `Guard.bound`, `Guard.less`, `Guard.exactly` and `Condition.exactly`. Exhaustive matches should use `.numeric` and `.aggregate` on guards, `.aggregate` on conditions and the corresponding `ReadMode.aggregate`. The [quantity syntax](Relations/Quantities.lean) distinguishes measured roles from constants and local columns. Books using the old role comparison now reject nonnumeric entries during checking even when an earlier premise would fail.

[Guard.read?](Relations/Syntax.lean) records direct reads, negative reads and aggregates. Aggregates and negatives over register effects require settlement. Across readings the compiler retains every-reading coverage for a requested relation whenever the guard key survives. A projected-away key still gives an uncovered answer. This does not authorize a negative premise without its explicit guard.

## Inspecting a result

Use `inspect` for one input or result with all arguments supplied in declaration order.

```sh
./lawbook inspect experiments/reports/choices.book '"sealed" for "chosen"'
./lawbook inspect experiments/reports/passage.book '"available" for "East"'
./lawbook inspect examples/shares.ruleset '"executed" for "gift"' examples/shares.evidence
```

[Certified.inspect](Evidence.lean) returns one `Law.Book.Origin` per reading or one across readings. Input inspection reads the cell directly, even when an unrelated lookup would block execution. It distinguishes recorded values (shared, per-reading or generated by a named field), omissions under completeness, open cells, and positives filtered or blocked by a time selection. The two agreement theorems relate these values to raw and effective lookup on undisputed records. An unknown cell still blocks ordinary evaluation when needed. A result uses the existing query with its stage and cutoff, tagged with its calculation contract or identified as derived. Exit status 2 means an open input, unresolved selection, missing coverage or pending stage. Invalid requests and evaluation errors exit with 3.

Import [Law.Explanation](Explanation.lean) and call `Law.Book.Explanation.initial d` to inspect all bindings of the per-reading rules in a checked book. Each test records its Boolean result and any ground premise, numeric operands, observed column count or contributing tuples. An explicit no, an omission under completeness, a filtered input and missing coverage have distinct representations. Successful matches are checked against the evaluator. See the [HTML inspector](../experiments/instances/README.md#inspect-any-small-book) for a client. This diagnostic enumerates unsuccessful assignments too. It covers only the initial stage, and can cost much more memory than a normal run.

## Withdrawing findings and focusing a query

```sh
./lawbook impact --pairs experiments/impact/gate.book '"admit" for "Ada"'
./lawbook focus experiments/impact/office.book '"valid" for "A"'
```

[Law.Impact](Impact.lean) withdraws explicit signed findings at their source locations and recertifies the book. A study records each successful answer, failed evaluation or rejected source. `Impact.study` uses the original question and cutoff. `Impact.focusedStudy` uses the narrower contract below. The [worked examples](../experiments/impact/README.md) cover redundant support, negative blockers, alternative readings, loss of coverage and joint changes.

[Certified.focus](Focus.lean) accepts an initial ground result. It selects the required assignments and uses the ordinary guard evaluator. The normal `query` checks all assignments through the requested stage. Both check the complete source. For a certified book without computed outputs, `Certified.focus_eq_query` proves that whenever both calls succeed they return the same answers in every reading, including the ordered grounds and any missing coverage keys. See the [proof and its limits](../experiments/engine/README.md#when-can-a-focused-answer-be-trusted).

Lean clients can use `Layers.Selection.only cells` for a list of ground cells. The default `{}` still selects everything. The previous `includes` and `assignments` callback fields have been replaced by `whole`, a predicate on relation names, and `cells`, a list of additional tuples. A read of an unselected derived tuple fails with `outside selection`, even if another tuple in that relation was computed. Use `focus` to collect dependencies automatically and `run` for complete execution.

The low-level `Rel.bindColumns` helper takes a list of roles fixed by the selected head before the list of roles to enumerate. Pass `[]` for an unrestricted product. The usual `Rel.bind` and `Rel.bindRoles` interfaces keep their signatures.

## Shared findings

Put imports at the start of `Findings`, before local declarations. For example, the English rendering of the [Gift Law](../examples/il/gift/gift.ruleset#L14) contains

```text
Findings
  import "ישראל — היועץ המשפטי לממשלה" using "דורש" as "אדם"
```

The [Israeli interface](Library/IL.lean) declares two fixed findings about a person. The import binds that person to the local claimant. A different law can bind the same person role to a reviewer. By default each local role must belong to the domain declared by the interface. Omit the substitution when the names already agree.

An interface may list domain names in `Interface.parameters`. The resolver infers each from the client's role declarations after substitution. All occurrences of one parameter must agree, including units in numerical bounds. Distinct formal domains must remain distinct, even when only one is a parameter. The parameters must be unique and present among the declared role domains.

[Attributed reports and unopposed evidence](Library/Evidence.lean) separate who said what from how a book resolves disagreement. See [two policies for a single gate](../experiments/reports/README.md). An existing Lean client matching on `Explanation.Origin` should now match `Law.Book.Origin.input`, `.calculated` or `.derived`. The input case carries an `Entry` with the selection and record details.

The [promise and access interfaces](Library/Promises.lean) separate a prospective undertaking to deliver, actual delivery and access under a rule. Both work with a client's own people, item and time domains. Compare [an offer with a promise](../experiments/promises/README.md) and inspect the coverage of a refusal.

The [event library](Library/Events.lean) uses this facility in three imports. `Events — by review` orders the event, review and certification limit on one scale. `Messages — delivery` links dispatch and arrival by message and addressee. `Evidence — written declaration` joins content, form and attribution on one document. See the [same observation policy](../experiments/evidence/README.md) applied to performance of an undertaking and dispatch of acceptance for an offer.

[Resolution](Interfaces.lean) rejects unknown interfaces, incompatible roles and repeated bindings. [The source reader](Book/Source.lean) rejects collisions between imported and local finding names. The document retains the import in both print forms. Expanded calls show the local arguments. The checked inverse assumes the same [edition](Edition.lean) on reading and printing.

Use `named` after role substitutions and before `providing` to bind independent instances. The Hebrew keyword is `בשם`.

```text
  import "History — effect until ended" named "grant"
  import "History — effect until ended" named "office"
```

Use `"grant.begins"` and `"office.begins"` in evidence, and `"grant.effective"` and `"office.effective"` in rules. The qualifier cannot contain a dot or claim a reserved action header. The prefix applies to public predicates, action verbs and labels. Roles, units and literal values keep their names. A local provider must supply the qualified signature. Unnamed imports retain their existing vocabulary. See [two independent recursive definitions](../experiments/instances/groups.book).

To add an interface, declare its roles and exported findings in a library module, register it in the catalog and rebuild `Law.Hebrew`. Only explicitly imported findings enter scope. An interface can also supply per-reading rules. Evidence stays with the case. The office example assumes a single relevant time and capacity per case. Questions about changing officeholders or authority for a particular matter would require extra arguments.

## Executable imports

The [history module](Library/History.lean) stores ordinary clauses in `Interface.rules`. The loader validates them against their own declarations, binds role names and checks the composed program. The short and expanded documents retain the import. The trace includes the imported clauses that fired.

A client can supply an ordinary rule, a fulfillment result or another module’s derived definition for an unconstrained varying input. The [filing example](../examples/filing.book) uses

```text
  import "History — effect until ended" using "statement" as "record" using "filing" as "stop" providing "ends"
```

Here `ends` must be a result with the ordered roles `statement` and `filing`. The evidence cannot supply it directly. List multiple names separated by commas. The compiler inserts the imported clauses immediately after the last provider. Write consumers after that point. Imports without providers run before local definitions. Dependencies between different definitions must be acyclic. Imported results and labels share the document namespace, so a second instance using the same result names is currently rejected.

For a negative history status, use the library's `inactive` result. See [trial 14](../trials/14/RESULTS.md) for the difference between incomplete evidence and an established ending.

## Positive induction

A per-reading definition can use its own result once, positively, in a clause. Give it at least one clause without that call. Ordinary role substitutions specify how to step from a previous tuple to the next one.

```text
  "living issue" for "ancestor", "descendant"
    under "One generation" if "parent of" using "descendant" as "child" and "survives"
    under "Deeper branch" for some "child"
      if "parent of" and "living issue" using "child" as "ancestor"
```

This is the [original depth probe](../trials/23/limits/descent.attempt). Run it with `./lawbook run trials/23/limits/descent.attempt`. Only a chain ending in a surviving person can succeed. No depth is declared. A step can use negative facts about finished relations. It cannot negate itself, call ahead, depend on a conditionally covered relation or draw support from another reading. After the register and across readings the original ordering discipline still applies.

The [path library](Library/Paths.lean) supplies the common binary case. Import `"Kinship — lineal descent"` with roles `parent`, `child` and `intermediate` from `people`. Supply `parent of` or define it locally with `providing "parent of"`. The result `ancestor of` has the same ordered endpoints. Paths have at least one edge, so a path back to oneself indicates a cycle. The [kinship](../examples/impediments.book) and [company](../examples/subsidiaries.book) books attach different consequences to that fact. Lean clients can instantiate `Library.Paths.relation` for another vocabulary.

[Induction](Induction.lean) checks the step as a typed input under a fresh internal name. The ordinary evaluator checks every other guard and retains its bindings. Each candidate becomes a [ground rule](Support.lean) with zero or one pending premise. Finite support starts from the applicable base instances and fires each supported instance once. The [hit theorem](Induction.lean) characterizes membership for these grounded candidates. A downstream clause can observe absence only after the layer finishes. [Witness checking](Anchors.lean) follows which argument positions every base supplies and every step preserves. A bare comparison cannot become a positive source by circulating through a loop.

For Lean clients that inspect compiled plans, `Layers.Checked.stages` now contains `Stage.plain` or `Stage.inductiveRule`. Ordinary clients can keep calling `Certified.run`. The lower-level `Layers.compile` still accepts only the original ordered fragment.

## Applicability and counts

Use an ordinary result to say when a decision can be made. Put `only when` immediately below the result it protects. The [election example](../examples/applicability/election.book) uses a three-member interpretation of a threshold.

```text
  "three electors" for "election"
    under "Size of the college" if exactly 3 distinct "elector" in "member"
  "null by law" for "election"
    only when "three electors"
    under "At least two omitted and one of them absent" for some "elector", "other"
      if "overlooked" and not "present" and "overlooked" using "other" as "elector"
      and "elector" differs from "other"
```

The count comparison can be `fewer than`, `at most`, `exactly`, `at least` or `more than`. For example, `at least 4 distinct "state" in "state approves"` needs no upper limit on the number of states. Lean clients constructing or matching `Measure.count` directly now supply a `Bound` before the threshold. Use `.count .equal n k` for the old exact count. The `Guard.exactly` and `Condition.exactly` forms are unchanged.

The count varies a single declared column with **all other arguments fixed**. Here it counts electors separately for each election. Several grounds for the same tuple count once. Zero is a valid count. Write `exactly 1 distinct "person" in "holder" using "post" as "office"` to change a grouping key. The counted role itself stays fixed in the signature and is bound locally by the count. It supplies no witness to the enclosing clause.

Count a finding or an earlier named result with unconditional coverage. The [column lookup](Relations.lean) checks every value, including after the threshold is exceeded. A missing answer on an open input is an error. A count cannot refer to the result under construction. Use `with one` on an input when a missing or duplicate value should invalidate the entire record. Use an exact count inside an applicability condition when other decisions can still be made, as in the [age example](../examples/applicability/adoption.book).

A single `only when` call applies to every clause of the definition. It names an earlier unconditional result in the same block, possibly supplied by an import. All arguments of this call must be visible in the protected result after substitution. Build a helper to combine several conditions or to project other witnesses. The compiler checks the same key on negative use through aliases and across readings. A false gate suppresses its conclusion. The ordinary evaluator still checks the rest of the evidence eagerly.

### Ask about one result

```sh
./lawbook query examples/applicability/election.book '"null by law" for "small"'
./lawbook query examples/mandate.book '"may sign" for "order 31", "Thu"'
```

The [query](Query.lean) answers each reading separately, or once for a result across readings. It distinguishes support, absence within scope, missing coverage and an unsettled register. The second example identifies the missing certification for Thursday. The first command exits 0. The second exits 2 because a required condition is missing. Invalid queries exit 3. Use `import Law.Query` and `d.query target` for the Lean API. [More cases and limits](../experiments/applicability/README.md) include directed actions and decisions on either side of a register.

Lean clients that match on `Law.Book.Condition` or `Law.Rel.Guard` should handle the `.aggregate` case for counts and totals. If you construct a `Definition` directly, its new `gate` field defaults to `none` in record syntax. Compiled `Window` and `Final` values now carry their own `coverage` policies. To inspect all requirements, read the compiled policy for the relevant stage. The history library now declares its conditions in the rules themselves, so inspecting `Interface.coverage` alone would miss them.

### Ask about a group or a family of readings

```sh
./lawbook query experiments/quantification/crew.book 'at least 2 "ready" over "crew"'
./lawbook query experiments/quantification/watch.book 'every reading supports exactly 1 "on watch" over "roster"'
```

Import [Law.Quantification](Quantification.lean) and use `Question.parse` and `Certified.ask`. A roster question accepts `any`, `every`, `nonempty and every`, `majority` or one of the five count comparisons. Each distinct matching tuple counts once. Restrict the roster with `holding "role" = "value"`. The test and roster must have the same ordered roles in the same stage. The roster requires unconditional coverage. Uncovered tests widen the count bounds. A complete empty roster satisfies `every` and fails `nonempty and every`.

Prefix a ground or roster question with `some reading supports`, `every reading supports` or `more than half of the listed readings support`. A majority requires named readings. The outer verdict controls exit status when present. A pending register blocks the outer question. A decisive answer never changes a rule's permission to negate. See [examples and checks](../experiments/quantification/README.md).

Queries evaluate through the requested stage. Per-reading questions skip later rules. Even a final result can be queried without settling a fund. Use `run` to validate the entire execution including settlement. Compilation and dynamic checks within each evaluated stage remain strict.

## Contracts for negative premises

The checked signature gives each predicate its ordered roles and their domains. Its producer determines when a missing tuple can be used negatively.

| Producer | Scope | When absence can be used |
|---|---|---|
| Raw finding | Shared record or individual reading | An explicit No or a Complete declaration covers the tuple. Field choices also supply explicit answers. Missing queries otherwise raise an error. |
| Ordinary definition | Completed layer in one reading or the final block | The rule asks about derivability. All clauses producing that tuple have been evaluated. |
| Conditionally covered definition | Particular key in that layer | The clause must also require the positive guard at that key. |
| Register effect | Trigger or explicitly projected group | The register must settle every question. The cutoff bounds the register scan alone. Raw facts in downstream rules can include later events. |
| Across-reading summary | Whole nonempty family | All readings must settle. Negating a conditionally covered result additionally requires its guard in every reading. |
| Roster decision | Per group, in one reading | A negative premise requires the positive settlement relation at the identical key. |
| Numeric reduction | Per group, in one reading | The source must be unconditional and the computed natural number must fit the declared domain. |
| Registered calculation | One completed invocation per reading | The registered evaluator promises complete output. The interpreter validates emitted keys, arities and domain membership. |

[History](Library/History.lean) uses `only when "covered"` on its date-dependent results. In the mandate example, either use the positive result `"inactive"` or write a guarded condition.

```text
    under "guarded lapse" if "covered" and not "effective"
    under "guarded summary" if every reading supports "covered" and no reading supports "effective"
```

These lines belong in separate local and final clauses. The compiler rejects an unguarded negative reference to a protected predicate. This also applies to existing books. The underlying event log may be marked Complete even though its certification stops before the requested date.

[Coverage](Coverage.lean) follows formal arguments through imports, role substitutions, helpers and summaries. A provider can also declare pairs of derived predicates in `Interface.coverage` to restrict negative use alone. This form can still allow affirmative evidence outside the area where absence is licensed. The guard must be unconditional and its roles must be a subset of the result roles. Each negative use needs the corresponding positive guard in the same conjunction. A guard referring to a different day fails. The checker conservatively combines dependencies from every route, even where only one route fires. Projecting away a required key still permits positive use but prevents later negation.

Some consumers implicitly reason from absence without a place to supply the guard. Register event sources, providers to external calculations, deduction triggers, planned duties and prohibitions, their fulfillment results and strategy observations must have unconditional coverage. This can reject a query on a fully covered particular file. No coverage check proves that a provider's external assertions are true. The implementation checks contracts on compiled books, and low-level relation programs remain available separately.

## Calculations between clauses

Use the optional `Calculations` block for named counts, totals and decisions. [Flight and ledger](../experiments/calculations/README.md) show the syntax and boundary cases. Ordinary guard comparisons and named numbers share `Reduction.observe`. Both a roster query and a decision use [the same bounds and evidence classification](Book/Decisions.lean). A materialized decision supplies an unconditional settlement relation for its protected result. The checker carries that key through later clauses, register reports and summaries.

[Source](Book/Source.lean) holds the local declarations in `calculations`. [Compile](Book/Compile.lean) schedules local and registered producers in `Plan.boundaries`. Each boundary runs the preceding ordinary layers, then one producer. Its output becomes available only after validation. A rule cannot read an unscheduled result. Ordinary definitions keep their declared order. The final segment remains in `Plan.first`. Books without producers keep the indexed path.

The [share example](../examples/shares.ruleset) uses the same import and provider syntax. The [library catalog](Library.lean) pairs a contract with a Lean evaluator for calculations that need to carry quantities forward.

1. The compiler requires all declared inputs before scheduling a registered evaluator. This prevents circular eligibility tests.
2. At runtime each reading supplies a record and a lookup for prior results. The [share evaluator](Library/Shares.lean) reads the complete opening roster, issued quantities and instruction table. It queries eligibility by instruction ID. It returns hits for executed and overdrawn instructions and closing holdings.
3. [BookRun](BookRun.lean) makes those tuples available to the remaining clauses. The compiler excludes computed signatures when checking incoming evidence. The local rules can use settlement results without allowing a caller to write them directly.

The evaluator is trusted Lean code. The checker compares any imported calculation to its complete registered interface before binding local role names. An evaluator that omits a valid result cannot be detected by checking the tuples it actually emits. Adding a new external calculation requires registering its contract and testing its completeness. The [trial report](../trials/15/RESULTS.md) separates the conservation proof from the integration tests.

## Extending the language

For a change in wording, start with the phrase table and report vocabulary in [Translation.lean](Book/Translation.lean). For a new condition, check [parsing](Book/Syntax.lean), [role binding](Clauses.lean), [witness origins](Anchors.lean) and [evaluation](Relations.lean) together. Add a case that distinguishes the change from an existing rule, and test the printed forms with [Surface.lean](../trials/13/Surface.lean).

Before editing shared files, see [how to preserve a replay](../history/README.md).

## Experimental support semantics

[Support](Support.lean) checks finite derivations with explicit grounds. Its [testimony bridge](Support/Testimony.lean) compares competing procedures on the same reports. See the [worked comparison](../experiments/support/README.md) for replay and scope.

### Positive books and provenance

Import [Law.BookSupport](BookSupport.lean) and call `Law.Book.Positive.certify d` on a checked book. The adapter accepts complete inputs and local positive calls, including induction and ordinary imported clauses. It rejects comparisons, exact counts, negative guards, views, calculations, registers and final rules. This is an optional check that enumerates ground instances, best suited to small inputs.

Each successful certificate keeps the reading, raw positive tuples, grounded rules and the exact hit list from normal execution. The replay uses a forward pass when the prerequisites are ordered and finite support otherwise. [`forward_iff`](Support/Ordered.lean) proves that the single pass and the general derivation procedure retain the same applicable grounds when no premise can be supplied by the current or a later ground. [`Certificate.hit_iff`](BookSupport.lean) connects each certified hit to a ground with finitely supported premises. The certificate checks exact agreement with the ordinary trace. Use `Law.Support.ordered c.rules` to inspect ordering. The former `c.acyclic` field could only describe the ordered fragment. The translation from source text to ground rules remains outside that theorem.

[Compare.lean](../experiments/uniformity/Compare.lean) tests both scan orders on 128 panel readings and removes an independent source and a shared prerequisite in turn. Raw leaves identify input tuples. Two distinct witnesses to the same fact need separate identifiers if the client wants to withdraw one report.
