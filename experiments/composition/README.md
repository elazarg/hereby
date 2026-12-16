# Which parts of a rule can be reused?

> **Status.** The first two findings below describe earlier behavior. The live readers now agree on the count, reject circular counts and preserve coverage when adding an unused rule. [Direct quantity bounds and three follow-up experiments](../structure/README.md) address the constant operand case. The live language also supports [named imports](../instances/README.md), including independent recursive definitions. [Exact quantities and grouped totals](../quantities/README.md) now support sums, proportional tests and inspection of each contributor. The tables below record the original observations.

Language design review of `3edf611`, following the [semantic review](../../docs/semantics/gaps.md) and [applicability work](../applicability/README.md). The review covers the bilingual book language, its standard library and selected Lean clients. The examples test executable models. Their original interpretations and scope limits remain in force.

**Keep named relations as the main way to compose rules. Make dependencies explicit and give quantities a small expression language.** Extracting 470 clause bodies into named helpers preserved the original decisions, grounds and coverage policies. The two clearest defects came from consumers that see only some of the dependencies of a rule. Adding arithmetic to those consumers as they stand would multiply the sites for the same error.

| Priority | Finding | Effect |
|---|---|---|
| Fix first | [Register dependencies](#register-dependencies) | Two public Lean readers silently omit a rule after a count replaces a direct reference. The book reader passes. |
| Fix first | [Coverage across readings](#coverage-across-readings) | An unrelated rule changes a final query answer and CLI status. The underlying evidence and positive conclusions for that query stay fixed. |
| Design next | [Values and groups](#values-and-groups) | Authors simulate constants with roles, enumerate witnesses and supply intermediate arithmetic as findings. |
| Specify | [Scope of evaluation](#scope-of-evaluation) | Missing evidence and late errors can abort unrelated queries. Empty rosters can satisfy unanimity. |
| Improve reuse | [Module instances and views](#module-instances-and-views) | Authors can rebind roles, but cannot independently name two copies of the same exports or apply a view to an arbitrary result. |

The [meaning of a legal term](meaning.md) explores a separate question raised by the penal book. A pair of readings tests when a helper removes a distinction a later rule needs.

## Register dependencies

[Register.lean](Register.lean) feeds the same case to `Law.Register.study`, `Law.Handoff.study` and the book reader. Two periods open on day one, expire on days two and three, and receive no deliveries. The observation is complete through the day of the query. Both rules concern the absence established at expiry.

| Rule | Day 2, one open period | Day 3, both closed |
|---|---|---|
| A. For each period, report if exactly two periods are late | Wait | Report both |
| B. For a late period, report if exactly one period is late | Wait | Report neither |
| Book reader | Waits | A returns both, B returns neither |
| Register and Handoff readers | B returns one provisional result | Both return nothing |

**The strongest failure is the settled case.** The older readers intentionally permit provisional positives and mark the day-two row incomplete. Yet B's exact count depends on the absence of another late period. It can disappear as the register fills. On day three the older readers report a complete row while silently omitting A. A third probe lets the event producer count the very default that depends on it. Checking accepts the cycle and evaluation then fails on a missing finding.

[Register.depends](../../Law/Register.lean) matches only `.ask`. Both cycle detection and [selection of downstream rules](../../Law/Register.lean) use it. [Checked.canReport](../../Law/Register.lean) catches explicit negation alone. [Handoff](../../Law/Handoff.lean) uses the same checked rules. The [book pipeline](../../Law/BookRun.lean) has explicit stages and requires settlement before running downstream clauses.

**Repair test.** Collect relation reads for each guard in one exhaustive match. Record the actual arguments and whether the operation needs a completed extension. An exact count always needs completion, including when the requested number is positive. Consumers should use that information for dependency and cycle checks. Test all three entry points on both days, reject the cycle at compilation, and retain the old provisional behavior for direct positive consumers. A conservative interim option is to reject counts of register effects on the older APIs.

## Coverage across readings

Take the [mandate](../../examples/mandate.book). Both readings cover Tuesday and neither supports signing that day. Ask whether some reading supports signing. Then append a separate result which nobody uses.

```text
Across readings
  "possible authority" for "mandate", "decision"
    under "At least one" if some reading supports "may sign"
  "inspect coverage" for "mandate", "decision"
    under "Show status" if every reading supports "covered"
```

| Query for order 31 | First result alone | Both results declared |
|---|---|---|
| Monday | Supported | Supported |
| Tuesday | Outside scope, missing coverage key | Absent within scope |
| Thursday, beyond certification | Outside scope | Outside scope |

[The probe](Boundaries.lean) reproduces this Tuesday change for some, every and strict majority. The difference is visible to a client as exit status 2 versus 0. The checker still rejects an attempted negative premise without a matching guard in its own conjunction.

[summaries](../../Law/Book/Compile.lean) allocates links for explicitly mentioned summaries. [Coverage.summaries](../../Law/Coverage.lean) then looks for an every-reading link for the guard. An unrequested link and a key genuinely lost by projection both become `none`. This loses a coverage fact the evaluator can compute, even when all its coordinates survive.

**Repair test.** Include the required guard summaries in the dependency closure of each selected result, or evaluate them privately against the settled reports. Preserve the distinction between a missing coordinate and a guard that fails for a known coordinate. Adding or deleting an unused declaration should leave the answer, named missing conditions and exit status unchanged. Keep actual key loss unresolved and continue requiring explicit positive guards in negative clauses.

## Values and groups

The book language has [a guard that compares two quantities](../../Law/Relations.lean), an exact-count guard, literal matches and clock comparisons. Each operation returns a Boolean. An author cannot bind the computed count as the input to a comparison. Quoted names need no arithmetic interpretation.

**Constant thresholds are the common case.** Of 30 less-than tests in the compiled trial books, 23 in 13 books pin an operand to a literal in the same clause. [Flight cancellation](../../trials/23/emea/eu-cancellation.book) needs five extra roles for thresholds. [Sponsor eligibility](../../trials/23/traditions/sponsor.book) uses separate clauses for equality and strict order. A threshold can also come from a finding, so a special phrase for each comparison would leave some cases untouched.

In the [price probe](Boundaries.lean), an offered price of 9 is compared to a role fixed at 10. Removing 10 from the case domain breaks the rule. An unused nonnumeric label previously passed source checking and failed during execution. The current compiler rejects it at load. With 257 possible prices, the two roles induce 66,049 assignments **before** the literal test, exceeding the [65,536 limit](../../Law/Relations.lean). The [indexed evaluator](../../Law/Indexed.lean) now seeds the price from the one actual offer, reducing the work to 257 bindings and preserving the original witness. The regression still checks the exhaustive limit.

**Counts also change what can be explained.** The [referendum](../../trials/23/oceania/referendum.book) identifies four different approving states using four occurrences of the same predicate and six inequalities. At six approvals, one decision has 360 ordered grounds. Replacing the body with three alternatives counting exactly four, five or six states preserves every result tuple in the six readings. It gives one successful count ground and loses the identities of the contributors from that binding. This equivalence depends on the six-state bound.

### Smallest useful expression layer

These are proposed mathematical tests for the existing models, **not executable book syntax**. The other premises in each example still matter.

| Model | Calculation to compose | Information that stays explicit |
|---|---|---|
| [Election](../../examples/applicability/election.book) | `3 × count(overlooked) > count(member)` | Same election, distinct electors, nonempty complete roster, separate test for an absent omitted member |
| [Recount](../../examples/applicability/recount.book) | `1000 × gap < votesCast` | Same district, unique comparison and turnout. A supplied margin still differs from a margin derived from tallies |
| [Lost goods](../../trials/23/pacific/finder.book) | `3 × charges = 2 × value` | Same item and monetary unit. The model currently supplies the equality as a finding |
| [Witnesses](../../trials/23/emea/ew-witnesses.book) | `count(qualified witnesses present at the act) ≥ 2` | Join on the same will and act before counting distinct people. Two different acts cannot pool witnesses |
| [Cancellation](../../trials/23/emea/eu-cancellation.book) | `early ≤ 120 minutes` | A duration has a unit. Calendar conversion and supplied time differences are separate questions |

Start with three distinctions in the checked representation.

1. **Value.** A typed literal, a quantity read from a role, a distinct count or a natural-number multiple of one of these. Permit a named expression parameterized by the roles it uses. Restrict comparisons to compatible measures. Compare fractions by exact cross multiplication with a positive denominator. Keep intermediate numbers outside the roster of named individuals.
2. **Group.** Describe a resolved relation call, fixed key arguments, and a locally bound column. Reuse ordinary predicates to restrict the rows. Count distinct values, independently of proof multiplicity. Distinguish an empty completed group from a missing group. An operation reading a single value needs evidence of uniqueness. A future sum must specify the identity of each contribution because two equal payments can both matter.
3. **Condition.** Compare values to obtain a guard. Lower the existing `exactly N distinct` and quantity comparisons through the same checked operations. Each expression must expose its free roles, relation reads, required coverage and evidence for the comparison. Print and recover these in the compact, expanded and article forms in both languages.

Begin with guards over finite inputs. A named expression can be reused without generating new domain members. Producing new keys inside recursion would need a separate termination argument. Subtraction also needs an explicit policy for negative results. These examples do not demand arbitrary division, rounding, unrestricted recursion or an optimizer.

## Scope of evaluation

The [boundary probes](Boundaries.lean) distinguish three policy choices from implementation errors.

* **Applicability and missing evidence.** Office A has one holder and an explicit negative filing answer. Office B fails the one-holder condition and has no filing answer. Asking about A fails because [evaluation is eager](../../Law/Relations.lean). A copied predicate with exactly the same extension as the gate also cannot authorize a negative premise. The checker looks for the declared guard at the exact key. Eagerness detects incomplete records, and matching by name avoids guessing logical equivalences. A useful extension would recognize transparent aliases with a checked key mapping.
* **Stage scope.** In the [market model](../../trials/12/market.ruleset), a query about a local fee succeeds. Changing a final deduction to exceed the fund makes the same query fail. [Certified.query](../../Law/Query.lean) has an early return for initial results before a register, but otherwise calls the full run. A stage-specific query could evaluate only its prerequisites while a full run continues to validate settlement. In a register book, also preserve the distinction between a cutoff on a particular observation and a cutoff on the whole record.
* **Universal quantification.** The [arbitration book](../../trials/23/emea/sa-arbitration.book) derives authorization when no required member is missing or no required party is missing. With no approvals and the stated rosters, it gives no permission. Removing either roster while keeping it complete creates permission through vacuous truth. This is outside the [declared scope](../../trials/23/emea/sa-arbitration.json). A reusable roster policy should distinguish “all”, “at least one and all”, “exactly the expected population and all” and “unknown population”. Empty people lists in a relation differ from an empty domain or an empty family of readings.

Quantifier order already works if the author chooses the right intermediate predicate. Two readings in the applicants probe each have exactly one applicant, with a different person in each. Counting locally and then requiring every reading succeeds. Taking the common relation first and counting afterwards fails. Both succeed if the person is the same. The two results survived all six surface presentations. Preserve this distinction in any shorter syntax.

## Module instances and views

[The control-chain book](../../examples/subsidiaries.book) imports a path definition and supplies its edges by rule. Renaming the intermediate role preserves all tuples. Adding a second instance with that fresh role but the same output names fails. A [Lean catalog](../../Law/Library/Paths.lean) giving the second instance fresh names works and the two closures agree. The problem is the exported names and labels, independent of the recursion algorithm.

A book-level instance name could qualify private relations, result names, coverage guards and labels together. Permit deliberate sharing through an explicit provider binding. Preserve one public meaning for each action used by the conflict checker. Test disjoint graphs, shared graphs and label collisions before allowing implicit merging.

The receipt probe exposes a different choice of input. A declaration with `with one` checks the raw column. An exact count in a rule reads the earliest view. The same two receipts on different days therefore fail the declaration and satisfy the count. With equal timestamps, the view keeps both distinct receipt IDs. Views are restricted to original inputs. A more general design would make an earliest selection a named derived relation with explicit keys, clock and tie policy. The original relation would remain available under its own name.

## Where composition works and where it stops

This inventory separates restrictions in the book language from existing library facilities. A direct spelling is useful when a required adapter changes meaning, hides a key or forces repeated modeling decisions.

| Area | What composes today | Boundary and recommended treatment |
|---|---|---|
| [Predicates and conditions](../../Law/Book/Syntax.lean) | Named relations, conjunction, alternative clauses, positive and negative references, projected witnesses and typed substitutions | Inline compound negation, a count of an arbitrary condition and universal quantification use helpers. Keep explicit witness scopes. Consider syntax that lowers to those helpers. |
| [Roles and identity](../../Law/Anchors.lean) | An argument may occur at several positions of a call. Witness origin survives an ordinary helper when every alternative supplies it | Sharing a domain proves neither equality nor difference. Repeated-person tests and swap tests are still needed. A count alone supplies no particular person. |
| [Value and group](../../Law/Relations.lean) | A guard can compare quantities, test a literal or count one varying column | Give typed values, grouping and comparison separate representations. Preserve completed-input checks when the counted relation is derived. |
| [Closure and evidence](../../Law/Coverage.lean) | Guard keys follow positive calls and role changes. A negative call needs its matching guard | Projection can permanently erase a required key. Keep that conservative result distinct from a missing summary import. Missing raw observations, an explicit denial and lack of a derivation have different meanings. |
| [Time and selection](../../Law/Relations.lean) | Different time labels can share an instant. Strict order, inclusive deadlines and earliest ties work | The numeric clock has no declared calendar or scale. Time comparisons can cross domains. Distinguish label identity, instant equality, duration and a supplied business calendar. |
| [Actions and fulfillment](../../Law/Actions.lean) | A typed action can be a premise and a conclusion. Explicit routes can fulfill a duty | Exact counts require a named adapter for an action. [Auditing](../../Law/Audit.lean) compares derived norms, while planning needs an exhaustive performance interpretation. Keep that contract when adding syntax. |
| [Induction](../../Law/Induction.lean) | A positive local step can consume earlier completed relations. Later rules can use the closure | No mutual steps, negative cycles or self-counts. Preserve termination and completed-input requirements. Do not generalize recursion to solve a missing arithmetic operation. |
| [Imports and calculations](../../Law/Book/Compile.lean) | Role binding, typed providers, trusted registered calculations and ordinary downstream consumers | Input replacement is restricted to unconstrained varying inputs. One calculation stage, one register and one final block impose a fixed order. Make stage inputs and guarantees visible before allowing more combinations. |
| [Alternatives and votes](../../Law/Across.lean) | Listed readings preserve correlations. Each casts at most one vote per tuple | A [product of fields](../../Law/Fields.lean) is a different source of alternatives. Majority requires listed readings. Preserve explicit voter identity and the placement of quantifiers. |
| [Settlement](../../Law/Balance.lean) | Final tuples trigger fixed one-time charges. [Shares](../../Law/Library/Shares.lean) separately computes balances over batches | Returned funds are terminal. Variable charges, grouped sums and another use of the balance need units, item identities, sequencing and a failure policy. |
| [Explanation and certification](../../Law/BookSupport.lean) | Hits keep the last label and binding. Grounded positive programs have optional support certificates | Aggregate contributors, evidence of completeness and across-reading support are absent from a bare hit. Add a way to inspect them before replacing detailed rules with shorter expressions. |
| [Observation and strategy](../../docs/semantics/operators.md) | Lean operators compose knowledge and controlled moves relative to supplied observations | Ordinary reading quantifiers supply no observation policy, actor control or transition model. Keep these explicit in clients. There is no evidence here for additional modal keywords. |
| [Surface language](../../Law/Hebrew.lean) | Compact, expanded and article forms share a decoder and checker | New binders and operators must preserve scope, precedence and quoted names through both languages. Test recovery by comparing source and trace, including malformed edits. |

## Survey and limits

[Survey.lean](Survey.lean) replaces each non-self-referencing clause in a local definition with a call to a fresh helper holding its original body. Every original result role and every witness become helper arguments. The helper copies the applicability gate. The original clause keeps its label and performs the projection. All helpers for one book are introduced together. The reader reparses and recompiles the transformed source. The test compares the readings, original coverage requirements and the multiset of original hits including bindings, ignoring only binding order and the extra helper hits.

| Checked population | Books | Readings | Compiled clauses | Extracted bodies | Original hits preserved |
|---|---:|---:|---:|---:|---:|
| [Trial 23 originals](../../trials/23/CATALOG.md) on the live reader | 73 | 549 | 396 | 388 | 2,416 |
| [Live examples](../../examples/) in single-file books | 16 | 93 | 109 | 82 | 839 |
| Total | 89 | 642 | 505 | 470 | 3,255 |

The trial group contains 216 clauses with projected roles across 66 books, 137 negative relation tests across 58 books, and 62 action clauses across 35 books. The survey counts compiled operations, including imported clauses. Zero count guards in the original group reflects the date of that syntax. Eleven occur in the four revised applicability examples.

In the CSV, `actions` and `witnesses` count clauses with an action head or at least one projected role, respectively. `grounds` counts original hits across all readings. `less` counts strict quantity comparisons and `literalBounds` counts the subset with a literal term or a role pinned to a literal. `totals` counts grouped sums. `dates` counts order tests and `durations` counts period bounds. `gates` counts definitions with an explicit applicability condition, `counts` counts exact-count tests and `single` counts findings declared with a single-valued column.

**Limits.** These are regression checks on known examples, including overlapping models. They are neither independent source interpretation nor a proof for arbitrary rewrites. Extraction leaves imports, fulfillment routes and self-referencing steps in place. The survey excludes split rulesets, registers and final stages. The separate probes exercise selected cases in those categories. The counts exclude reviewer challenges and generated grids. No edition, trial answer key or production evaluator changed in this review.

## Replay

Run from the repository root. The live checks include the repaired register and coverage invariants and the controls for the older two-role idiom. The separate command also runs the extraction survey and awareness example.

```sh
bash experiments/composition/check.sh
python3 -B experiments/composition/survey.py --detail > /tmp/law-composition.csv
```

[Register.lean](Register.lean) checks register consumers and cycles. [Boundaries.lean](Boundaries.lean) checks coverage, values, applicability, empty groups, witness counting, settlement, quantifier order, time and repeated imports. [The survey driver](survey.py) verifies the trial corpus hashes and reports counts by book.
