# Hereby development and verification

The reference implementation should let a reader inspect the assumptions behind an answer, change one rule and identify which cases change. The [design](design.md) describes the boundaries. The [amendment](amendments.md) and [verification](types.md#keep-a-reviewed-list-of-obligations) guides explain how to check evidence and obligations.

## 0 · Reproduce the baseline

The [CI guide](../checks/README.md) gives the corresponding jobs and tool versions. Run from the repository root with Bash, the pinned Lean toolchain and Python 3. Start with the default. Select additional groups according to the change.

```sh
bash checks/stability.sh
bash checks/stability.sh --all
```

The [default](../checks/stability.sh) builds the executable, runs Lean, [command](../checks/test-cli.py), backend and case-runner tests and replays all [source cases](../cases/README.md) in strict mode. It checks [decisions](../examples/decision/README.md), [calendars](../examples/calendar/README.md), [external references](../examples/environment/README.md), [issues](../examples/issues/README.md), [challenges](../examples/challenges/README.md) and [shared relations](../examples/relations/README.md). Strict mode fails on empty selections, unexecuted expectations and known gaps. Use the ordinary case runner while developing a new example. CI follows the default suite with [plain Node replay](../checks/interchange.sh) of saved results. Run `bash checks/interchange.sh` after the build to repeat this step locally.

| Option | Adds | Requirements |
| --- | --- | --- |
| `--legacy` | [Relational comparison](kernel.md#what-we-compare) | The archived Lake project in this checkout |
| `--reader` | Components, independent snapshot and [source replay](../checks/README.md#replay-the-source-questions), [overtime edition](../examples/edition/README.md), local [reader](../views/README.md), exploration and interviews | Node, Playwright and Chromium. Use `CHROMIUM` to select a compatible executable. |
| `--external` | Independent calendar comparison | Python with SQLite date modifiers `floor` and `ceiling` |
| `--research` | SAT backend tests, bilingual drafting, judgments, populations, access, interaction, invariance, bitsets, observations, scale, diagrams and confidence | Python 3.10 or newer, GNU `timeout`, CaDiCaL from the pinned toolchain and `flock` for incremental builds |
| `--all` | All four groups above | Their combined requirements |
| `--israel PATH` | [Pinned civil and gift law clients](../examples/issues/README.md) | Separate local Git repository at `PATH`. Add explicitly even with `--all`. |

These commands do not publish a site or fetch the source websites. The interaction tests run inside `--research`. The optional [GDL-III comparison](../experiments/interaction/README.md#compare-with-an-independent-gdl-engine) needs a separate interpreter. Three further checks remain outside `--all`. The last uses a [separate Lake project](../experiments/realization/README.md) with additional dependencies including Mathlib.

```sh
bash experiments/preservation/run.sh --check
python3 -B experiments/symmetry/check.py
bash experiments/realization/check.sh
```

The suite includes 839 expectations in 22 sources, seven [amendment reviews](../examples/decision/README.md), the relational comparison on 121 archived books and 42 reader editions across 29 examples. Record changes in coverage alongside changes to the examples. A count can stay constant when a valuable test disappears.

### A complete example to try

Start with [filing for someone else](../examples/relations/README.md#who-acted-and-whose-duty-was-met).
The [reader](https://elazarg.github.io/hereby/#filing?ask=credit.personal(Ada,licence)&ask=duty.met(Ada,licence)&ask=duty.met(Bo,licence))
can take you from an ordinary sentence through its actors to the cases
that distinguish three answers. These are the checks to repeat when
extending the system.

| Question | Working evidence | What to test next |
| --- | --- | --- |
| Which distinctions matter? | [Joint answers](formalization.md#which-answers-can-hold-together) show one admissible record per possible answer vector. | Find cases where the result agrees but the ground, responsible party or evidence needed changes. |
| Who fills each role in the text? | [Subject bindings](naturalization.md#3-compose-the-whole-provision) recover a shared examiner and two independently chosen examiners. | Exercise new combinations of negation, relatives and competing participants on unseen rules. |
| Can readers apply the rule? | The [reading sheets](../examples/reading/README.md) compare explicit and shorter wording. Each answer is checked against the book. | Run the blind comparison with independent human readers and record which words led to wrong or uncertain answers. |
| Can another book reuse the computation? | The [attribution library](../library/relations/attribution.law) works with different policies, field names and orders. A local contract catches an intentional reversal. | Try a second review time or a chain of representatives. Keep the scope and source of authority explicit. |
| What is assured at scale? | [Grounding](scale.md#which-bodies-can-be-skipped) skips bodies ruled out by mandatory equalities while retaining each ground. [Joint replay and completeness](../Law/Contrast.lean) cover successful enumeration. | Address products with few relevant rows but no constant guards. Keep original keys, diagnostics and grounds in the comparison. |

Keep the reader, library, grounding and proof work separable. A fluent
sentence can convey the wrong reading. A fully verified library can be
connected to the wrong local roles. Each milestone needs a small unseen
book and an independent review that could reveal such a mistake.

## 1 · Review the books before expanding them

Work through the [source inventory](definitions.md#where-to-look-next) in order of risk. For each book record the question it answers, the reading and its source, the unit of observation, who supplies each judgment, which lists are complete and what a result promises. Keep this beside the book in ordinary prose. Use an executable scenario for each consequential distinction.

| Start here | Probe | Required evidence |
| --- | --- | --- |
| Time and proof | Remove a date, supply a conflicting assessment, move the event one step across a boundary | The answer follows the declared source of the judgment. Show which input remains unsettled and a case where it no longer matters. |
| Notices, transfers and hearings | Change only the person, object or proceeding. File two transfers at the same time in the [title example](../books/title.law). | Identify the intended key. Expose multiple successors or justify an exclusion. Test that an unrelated record cannot discharge the obligation. |
| Amounts and thresholds | Remove a candidate result, repeat one ground, force a tie | Check existence, uniqueness or conservation where promised. The [ledger](../books/ledger.law) counts the rent once even with two grounds. |
| Readings, observation and power | Keep the act fixed and change only the reading, a report or the actor's authority | Separate the act, its effect, a possible breach and what the actor can establish. Retain indistinguishable records requiring different actions. |

Use `audit` and `reopen` to find consequential defaults. A complete table is appropriate for a stipulated roll of votes. An incomplete history of notices needs a different justification. Any assumption excluding a difficult case needs a reason independent of the property being tested. Put client requirements in a [contract](types.md) and show that a plausible wrong binding or missing value fails it.

**First completed pair.** [Nullity and amendment periods](../cases/README.md#period-assessments-and-dates) accept either a supplied judgment or an assessment derived from dates. Source scenarios test the dates and the chosen endpoint. Separately, [the projection test](../Tests/Composition.lean) feeds the computed assessment to the simpler book. It checks every original conclusion and direct application over 48 settings of three assemblies after separately checking their calendar coverage. This establishes agreement on the selected downstream questions. It cannot validate the calendar convention.

**Exit.** Each primary case has a review entry, an explicit evidence boundary and a pair of records exposing its most consequential distinction. Every discovered error has a regression. Record an intentional simplification with an example of a question it cannot answer. Check that the generated reading exposes the same boundary in every published language.

## 2 · Preserve the meaning of an answer

The [amendment examples](../examples/decision/README.md) exercise changes to answers, reasons and admitted records.

1. Specify a small versioned result format for a question and for a comparison. Preserve the assembly and record revision, target and units, assumptions, parameter identities, quantifiers and switches, admissible domain and condition. Make validation errors, inconsistent evidence, uncovered cells and resource limits distinguishable.
2. Compare rosters and admitted records first. Retain examples for each nonempty difference, including a disjoint comparison. For a lost record show the original outcome and the rejection on the other side. An added tuple needs its identity and roster change. It has no prior verdict.
3. Replay changed direct grounds even when the answer stays fixed. Keep clause label, target and witnesses distinct from the editorial identity of a provision across versions. Test a label rename, a changed witness and a changed premise behind an unchanged direct ground. Require explicit correspondence when names change meaning.
4. Re-evaluate examples on the original models. Replacing a varying input with a constant can change what a rule over alternatives sees. Keep the fixed record and the chosen setting separate.

**Exit.** A small independent reader can reconstruct each distinction from saved results. It rejects a corrupted example, an incompatible version and a comparison with a missing or mismatched alignment file. The reviewer judges whether the correspondence makes sense. [Shared evidence checks](amendments.md#when-a-finding-moves) reject incompatible declarations and require a choice when a finding moves. A no-overlap result cannot be mistaken for universal agreement. The CLI and the reader agree on the same fixtures.

Treat unversioned JSON as revision-specific. The [verification report](types.md#keep-a-reviewed-list-of-obligations) has its own version. Document incompatible changes with a before/after fixture and migration instructions. Once versioned, keep fixtures for each supported version and announce changes of meaning with a new version. Wording, layout and internal circuit shape stay free to evolve.

## 3 · Share calculations where the conventions agree

Start with one pair of reviewed books. For time, distinguish order, elapsed days, civil anniversaries and business calendars. A book selects the triggering event, endpoint and exceptions. A calendar supplies the dated operations and states its coverage. Test an exact boundary, a leap day, a closed day and an exhausted calendar. For quantities, start from the [allocation checks](../cases/de-appropriation/allocation.contract). Make precision, rounding stage and remainder explicit before considering new numeric primitives.

The two calculations expose different gaps. An uncertified endpoint leaves the period test awaiting an answer. An exact fraction may have no representative on an integer roster. The latter has a positive amount due and a failed representability check. Filling that gap by rounding or treating it as zero would change the allocation.

**Exit per library.** Two independent clients can bind it with checked units and explicit conventions. A change of convention affects only the intended scenarios. A missing entry or unrepresentable result stays visible. Keep bespoke judgments in their books until these conditions hold.

## 4 · Compare one outside implementation

Use one agreed calculation with a finite input range. Map records in both directions, specify the observations and report uncovered inputs on either side. Compare results on the overlap, replay a mismatch, then deliberately introduce a boundary error and a missing input. A client that produces only an amount can agree on amounts while supplying no evidence about grounds.

**Exit.** Someone else can reproduce the comparison, see exactly what it excludes and obtain the same counterexample. Decide on wider integration from that trial. Licensing and distribution are separate decisions for the repository owner. No client language is a dependency of the kernel.

## Parallel research

- **Reading.** The [five stages for readable law](naturalization.md#the-next-stages) apply to all books. The two readers now share occurrence identities. The [proposed design](reading-design.md) starts by having each declaration say what it asserts and who is involved, as in the [assertions trial](../experiments/assertions/README.md). It continues with the same handover in both readers, then tests local bindings, grouping in plain text and transfer to unfamiliar books. Retain the rule tree, vocabulary and explicit wording so a future editor could address the same occurrences. The [drafting experiment](../experiments/drafting/README.md) stays separate.
- **Word senses, longer term.** Aim for a [traceable interpretation of every word](naturalization.md#disambiguating-every-word), including words inside a phrase. A dictionary sense is one possible anchor. Keep open whether a definition in the law suffices by itself. Record residual ambiguity explicitly.
- **Assurance.** Target the gap between the generated schedule and the hypotheses of the [stratum theorem](kernel.md#what-lean-establishes). Track parsing, grounding, alignment and rendering separately. Keep [metatheory correspondences](realization.md) conditional on their interpretations.
- **Scale.** The [design and search experiment](scale.md) separate admission, scoped execution and portable conditions. Measure grounding, nested alternatives and enumeration separately on fixed questions. Compare any [faster search](../experiments/bitsets/README.md) with enumeration on overlapping sizes and replay its examples. Preserve domain and grounds wherever claimed. The reference limit remains 16 reachable Boolean parameters per enumeration.
- **Other questions.** Keep weights, interaction, symmetry and preservation in [experiments](../experiments). Promote a result when a real book needs it, the required assumptions can be stated at the boundary and a small independent check can catch an incorrect answer.

### Could Hereby specify parts of its own tooling?

This is an open research question with no implementation scheduled. A finite
rule tree, its bindings and the words a reader displays can be represented
as relations. Could an ordinary Hereby book independently specify which
transformations are admissible? Similar questions arise for name resolution,
library imports and the evidence required to publish a verification result.

Consider [shortening a reference](naturalization.md#4-shorten-only-where-a-reader-can-follow).
Suppose two nouns have different subject pronouns but the same pronoun in
the case required by a verb. A policy that compares subject forms might
allow a shortening that a policy comparing the actual forms would reject.
Can Hereby find a separating example and replay it against the reader?
Which facts about scope and grammar does the distinction require?

The challenge is independence. If the reader supplies an “unambiguous”
flag, the specification inherits the very judgment it should check. A useful
trial would start from bindings, mention order and vocabulary entries, then
see whether the specification catches a deliberately mistaken reference.
Agreement would cover the declared examples and grammatical assumptions.
Whether people understand the sentence still needs a reading test.
