# Stabilizing Law

**First make an existing book safe to question, change and compare.** The near-term deliverable is a finite reference implementation with inspectable assumptions and reproducible answers. The [design](design.md) sets out the domains and boundaries. This plan orders work by what can invalidate a result.

**Current position.** The [implementation review](review.md) found that compatible outputs could hide incompatible evidence and an empty contract could pass. The [amendment](amendments.md#when-a-finding-moves) and [verification](types.md#keep-a-reviewed-list-of-obligations) guides show how to check these cases today. The [work plan](work-plan.md) records the completed reviews and the next proposed experiments.

| Milestone | Decision it enables | State |
| --- | --- | --- |
| 0. Reproduce the baseline | Can we tell whether a change broke a known example? | Checked and hardened |
| 1. Review the books | Are omissions, identities and result ranges intentional? | Reviewed all 22 primary books. [Decisions](milestones.md) |
| 2. Preserve the meaning of an answer | Can a second reader reproduce a reported change, including a change of scope or reason? | [Versioned snapshots and replay](amendments.md#saving-and-replaying-a-result) |
| 3. Share domain calculations | Can two books rely on one calculation while stating different rules? | [Civil periods](../examples/calendar/README.md) and [exact shares](../library/quantity/README.md), each used by two sources |
| 4. Compare independent implementations | Can we say precisely where another implementation agrees? | [SQLite pilot](../examples/calendar/README.md#an-independent-calculation) on 38 records |
| 5. Preserve meaning across interfaces | Do selectors, grounds, provider keys and units survive each handoff? | [Regression checks](milestones.md) |
| 6. Carry modeling obligations | Do clients inherit shared checks and expose consequential omissions? | [Inherited contracts and coverage tests](types.md#checks-inherited-through-composition) |
| 7. Check generated components | Do the components sent to the evaluator meet the theorem's hypotheses? | [Component check and proof](kernel.md#what-lean-establishes) |
| 8. Reproduce an edition | Can another reader rebuild and replay the same attributed answer? | [Offline pilot](../examples/edition/README.md) |
| 9. Challenge the transition between legal rules | Does a change of law, conflicting evidence or an unreported event change only the right answers? | [Calendar review](milestones.md#9--a-change-of-constitutional-calendar) |
| 10. Reconcile independent records | Does an individual objection, a mismatched total or a missing event affect the correct office and stage? | [Reconciliation review](milestones.md#10--reconcile-an-election) |
| 11. Isolate a modeling choice | Can a small record show which distinction is lost and which observations stay fixed? | [Four examples and one composition](../examples/challenges/README.md) |
| 12. Compare evidence and obligations | What correspondence and contract did a successful check use? | [Evidence and contract review](milestones.md#12--which-comparisons-and-obligations-ran) |
| 13. Check execution | Was the requested calculation selected, completed and checked within its limits? | [Execution and proof review](milestones.md#13--did-we-evaluate-the-requested-question) |
| 14. Replay the answer | Does the client preserve admission, support and the identity of the request? | [Independent reader review](milestones.md#14--can-a-second-reader-check-the-result) |
| 15. Retain the intended checks | Would a missing property or a misread finding name be detected? | [Inventory and comparison review](milestones.md#15--can-an-obligation-quietly-disappear) |
| 16. Combine client findings | Can a second reader explain a loss of choice and tell it from a loss of information? | [Amendment report](milestones.md#16--can-the-registrar-act-on-the-available-information) |
| 17. Compare different records | Can a supplied judgment and a date calculation agree on one question and differ on another? | [Review of the paired cases](milestones.md#17--which-records-describe-the-same-case) |
| 18. Calibrate structural limits | Can a large roster with few open questions still be evaluated? | [Grounding calibration](milestones.md#18--how-large-can-a-settled-question-be) |

Milestones 1 and 2 define the first stability target. The two shared calculations have explicit conventions and independent client checks. The outside comparison remains a bounded pilot. The [review log](milestones.md) records the tests, counterexamples, corrections and stopping decisions. A Python package and a proof of the whole compiler remain separate proposals. [Symbolic checks](scale.md) are opt-in.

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
| `--research` | SAT backend tests, judgments, populations, access, interaction, invariance, bitsets, observations, scale, diagrams and confidence | GNU `timeout`, CaDiCaL from the pinned toolchain and `flock` for incremental builds |
| `--all` | All four groups above | Their combined requirements |
| `--israel PATH` | [Pinned civil-law client](../examples/issues/README.md) | Separate local Git repository at `PATH`. Add explicitly even with `--all`. |

These commands do not publish a site or fetch the source websites. The interaction tests run inside `--research`. The optional [GDL-III comparison](../experiments/interaction/README.md#compare-with-an-independent-gdl-engine) needs a separate interpreter. Three further checks from the [implementation review](review.md#evidence-from-the-review) remain outside `--all`. The last uses a [separate Lake project](../experiments/realization/README.md) with additional dependencies including Mathlib.

```sh
bash experiments/preservation/run.sh --check
python3 -B experiments/symmetry/check.py
bash experiments/realization/check.sh
```

The first review increased coverage from 509 to 617 source expectations. The [omission audit](work-plan.md#w10) added 35 checks on withdrawal notices and a House ballot. Two [domain checks](work-plan.md#w06) cover a disputed storm and an allocation. The current suite has 816 expectations in 22 sources, seven [amendment reviews](../examples/decision/README.md), the relational comparison on 121 archived books and 37 reader editions. Record changes in coverage alongside changes to the examples. A count can stay constant when a valuable test disappears.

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

The original [amendment review](amendments.md) replayed only changed answers. The [milestone review](milestones.md) covers the new examples for changed reasons and admitted records.

1. Specify a small versioned result format for a question and for a comparison. Preserve the assembly and record revision, target and units, assumptions, parameter identities, quantifiers and switches, admissible domain and condition. Make validation errors, inconsistent evidence, uncovered cells and resource limits distinguishable.
2. Compare rosters and admitted records first. Retain examples for each nonempty difference, including a disjoint comparison. For a lost record show the original outcome and the rejection on the other side. An added tuple needs its identity and roster change. It has no prior verdict.
3. Replay changed direct grounds even when the answer stays fixed. Keep clause label, target and witnesses distinct from the editorial identity of a provision across versions. Test a label rename, a changed witness and a changed premise behind an unchanged direct ground. Require explicit correspondence when names change meaning.
4. Re-evaluate examples on the original models. Replacing a varying input with a constant can change what a rule over alternatives sees. Keep the fixed record and the chosen setting separate.

**Exit.** A small independent reader can reconstruct each distinction from saved results. It rejects a corrupted example, an incompatible version and a comparison with a missing or mismatched alignment file. The reviewer judges whether the correspondence makes sense. [Shared evidence checks](amendments.md#when-a-finding-moves) reject incompatible declarations and require a choice when a finding moves. A no-overlap result cannot be mistaken for universal agreement. The CLI and the reader agree on the same fixtures.

Treat unversioned JSON as revision-specific. The [verification report](types.md#keep-a-reviewed-list-of-obligations) has its own version. Document incompatible changes with a before/after fixture and migration instructions. Once versioned, keep fixtures for each supported version and announce changes of meaning with a new version. Wording, layout and internal circuit shape stay free to evolve.

## 3 · Share calculations where the conventions agree

Start with one pair of reviewed books. For time, distinguish order, elapsed days, civil anniversaries and business calendars. A book selects the triggering event, endpoint and exceptions. A calendar supplies the dated operations and states its coverage. Test an exact boundary, a leap day, a closed day and an exhausted calendar. For quantities, start from the [allocation checks](../cases/de-appropriation/allocation.contract). Make precision, rounding stage and remainder explicit before considering new numeric primitives.

The [two calculations](milestones.md#3--shared-computations) expose different gaps. An uncertified endpoint leaves the period test awaiting an answer. An exact fraction may have no representative on an integer roster. The latter has a positive amount due and a failed representability check. Filling that gap by rounding or treating it as zero would change the allocation.

**Exit per library.** Two independent clients can bind it with checked units and explicit conventions. A change of convention affects only the intended scenarios. A missing entry or unrepresentable result stays visible. Keep bespoke judgments in their books until these conditions hold.

## 4 · Compare one outside implementation

Use one agreed calculation with a finite input range. Map records in both directions, specify the observations and report uncovered inputs on either side. Compare results on the overlap, replay a mismatch, then deliberately introduce a boundary error and a missing input. A client that produces only an amount can agree on amounts while supplying no evidence about grounds.

**Exit.** Someone else can reproduce the comparison, see exactly what it excludes and obtain the same counterexample. Decide on wider integration from that trial. Licensing and distribution are separate decisions for the repository owner. No client language is a dependency of the kernel.

## Parallel research

- **Assurance.** Target the gap between the generated schedule and the hypotheses of the [stratum theorem](kernel.md#what-lean-establishes). Track parsing, grounding, alignment and rendering separately. Keep [metatheory correspondences](realization.md) conditional on their interpretations.
- **Scale.** The [design and search experiment](scale.md) separate admission, scoped execution and portable conditions. Measure grounding, nested alternatives and enumeration separately on fixed questions. Compare any [faster search](../experiments/bitsets/README.md) with enumeration on overlapping sizes and replay its examples. Preserve domain and grounds wherever claimed. The reference limit remains 16 reachable Boolean parameters per enumeration.
- **Other questions.** Keep weights, interaction, symmetry and preservation in [experiments](../experiments). Promote a result when a real book needs it, the required assumptions can be stated at the boundary and a small independent check can catch an incorrect answer.
