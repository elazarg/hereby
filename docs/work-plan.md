# Work plan after the implementation review

**W01–W16 are complete.** Each milestone received an independent review and a test on previously unused books. A reviewer can compare two books, see which evidence was treated as shared, check which obligations ran and distinguish a negative answer from an excluded record or an unfinished computation.

The [implementation review](review.md) gives the starting behavior and runnable counterexamples at `4bcb610`. The [roadmap](roadmap.md#0--reproduce-the-baseline) gives the commands for the current version. The [milestones](milestones.md) record the independent tests, corrections and limits for each group.

The [completed report](../examples/decision/REPORT.md) follows an amendment through two clients. It uses the same findings throughout the trust comparisons. The [timing example](#same-case-different-evidence) shows what to compare when one record supplies an assessment and another gives dates.

## Queue

| ID | Deliverable | Needs | State | Owner |
| --- | --- | --- | --- | --- |
| [W01](#w01) | Check shared evidence before comparison | — | Done | Comparison |
| [W02](#w02) | Detect an empty contract and expose what ran | — | Done | Verification |
| [W03](#w03) | Carry typed failures to the command boundary | — | Done | Query interface |
| [W04](#w04) | Limit quantity evaluation to its dependencies | Root selection shared with W09 | Done | Linking |
| [W05](#w05) | Report domain differences without evaluating every outcome | W01, W03 | Done | Comparison |
| [W06](#w06) | Preserve the domain in consumer interfaces | W02, W03, W05 for integration | Done | Query interface |
| [W07](#w07) | Measure and bound work before large expansions | W03 for diagnostics | Done | Evaluation |
| [W08](#w08) | Automate a reproducible baseline | — | Done | Integration |
| [W09](#w09) | Validate the schedule consumed by the evaluator | — | Done | Proofs |
| [W10](#w10) | Test the consequences of omissions in the source books | — | Done | Source audit |
| [W11](#w11) | Split the command and test modules along existing boundaries | W03, W06 for final split | Done | Integration |
| [W12](#w12) | Pin source expectations to reviewed obligations | W02 | Done | Source audit |
| [W13](#w13) | Preserve option-shaped finding names | W01, W11 | Done | Query interface |
| [W14](#one-amendment-report) | Pilot one amendment report across clients | W05, W06, W12, W13 | Done | Comparison |
| [W15](#same-case-different-evidence) | Check an assessment against dated cases | W01 | Done | Comparison |
| [W16](#w16) | Calibrate the grounding limits on larger clients | W07 | Done | Evaluation |

### Review decisions

| Question | Changes | What the independent test changed |
| --- | --- | --- |
| [Which comparisons and obligations ran?](milestones.md#12--which-comparisons-and-obligations-ran) | W01, W02, W10 | Preserve identifiers exactly and require the precise failures of the disputed receipt and ballot checks. |
| [Did we evaluate the requested question?](milestones.md#13--did-we-evaluate-the-requested-question) | W03, W04, W07, W08, W09 | Validate a reading selector without expanding the other inputs. Keep the failure protocol when the book argument is missing. State what enumeration returns in the kernel. |
| [Can a second reader check the result?](milestones.md#14--can-a-second-reader-check-the-result) | W05, W06, W11 | Reject a report from another request, contradictory fields and impossible grounds. Keep provider answers distinct by subject. Run replay on every push. |
| [Can an obligation quietly disappear?](milestones.md#15--can-an-obligation-quietly-disappear) | W12, W13 | Compare with a separate inventory. Check requests for known gaps too. Treat a name in an option pair as data. |
| [Can an official act on the report?](milestones.md#16--can-the-registrar-act-on-the-available-information) | W14 | An exact report can reveal that no action works. A less informative one may suffice to choose safely. |
| [Do these records describe the same case?](milestones.md#17--which-records-describe-the-same-case) | W15 | Check which records match. A reassignment can preserve both coverage sets and the number of pairs. |
| [How much work does one settled question require?](milestones.md#18--how-large-can-a-settled-question-be) | W16 | Allow the larger witness products observed in two outside books. Keep the other structural limits and the enumeration bound. |

The [initial integration](milestones.md#integration-after-the-three-reviews) and [follow-up checks](milestones.md#integration-after-the-follow-ups) include source cases, independent program replay, the browser, the archived implementation and separate clients. The [proof inventory](kernel.md#what-a-successful-schedule-certifies) distinguishes guarantees on the ordinary schedule from assumptions still needed for nested alternatives.

Each group ends with a fresh review and a small set of previously unused books. A reproduced wrong answer, false assurance or unsupported claim blocks that group's sign-off. Fix it and replay the original examples, controls and new case. Record a new question separately if it needs another model or a broader proof. Further [pilots](#pilots) need a concrete client and a test that can detect a wrong answer.

**Shared files.** Integrate one change at a time in `Main.lean`, `Tests.lean`, `Law/Link.lean` and `checks/test-snapshot.cjs`. Keep each implementation and its own tests together. Rerun the combined checks after integration, even when each change passed alone.

## How to take a task

1. Set the owner and state to **Active** in the queue. Link the change or design note. Use **Waiting** with a concrete dependency when blocked. Mark dependent tasks **Ready** when their prerequisites land.
2. Capture the old behavior in a small fixture. State the intended result, a nearby case that must keep working and the observable behavior that may change. For a proof, name its input, conclusion and remaining hypotheses.
3. Move to **Review** with the handoff below. Follow the [milestone practice](milestones.md) of an independent check, including a case outside the implementation examples. A changed count alone cannot demonstrate that the right cases changed.
4. Mark **Done** with the revision and evidence. Update affected guides, record any unresolved limitation and give a new issue its own ID. Keep the dated review and historical fixtures intact.

```text
ID / change / reviewer
Before and after, including one positive control
Commands and outcomes, skipped checks and reason
Compatibility, proof boundary and residual risk
Decision and dependencies released
```

### Checks for a handoff

After `lake build law`, run the relevant checks below from the root. They cover the existing behavior. Each task also needs its new regression or proof. Compare the meaning of results on admitted settings. Only compare exact witness choice or printed form where the interface promises it.

| Change | Focused checks |
| --- | --- |
| Library semantics or proofs | `lake test` and the affected [theorem checks](review.md#evidence-from-the-review) |
| Comparison, status or saved result | `bash checks/interchange.sh` and `python3 -B examples/decision/check.py` |
| Complete answer or consumer | `python3 -B cases/replay.py` and `node views/check-answer.cjs` with the [reader prerequisites](roadmap.md#0--reproduce-the-baseline) |
| Verification or search | `python3 -B checks/test-backends.py --sat` |
| Linking or scheduling | `node checks/components.cjs` and `bash checks/compare.sh` |
| Case or interpretation | `python3 -B cases/check.py --no-build --strict` and `bash checks/stability.sh --reader` for published wording |

For integration run `bash checks/stability.sh`. Before closing a group of changes run the [combined baseline](roadmap.md#0--reproduce-the-baseline) with the relevant optional clients. Record any unavailable group explicitly.

## Acceptance checks

### W01

[Evidence correspondence](amendments.md#when-a-finding-moves) (`d1f0885`) applies to focused comparisons and saved reviews. [Tests](../checks/test-correspondence.cjs) include moving a signed alias, qualification of the second record and damage to declarations. The Overtime lock was reviewed again. Both source programs, selected readings, four projections, verification and both changed answers and grounds are unchanged.

**Check shared evidence.** Start with [days versus money](review.md#shared-names-can-hide-incompatible-evidence). In [Review](../Law/Review.lean), retain the typed declarations for the parameters that survive focusing, including inputs to assumptions and grounds. Check the ordered roles, sorts, carriers, units and categories of shared pending cells. Check the subject of a shared provider key and the sorts of shared witnesses. Make the assumption behind a repeated finding name visible even when types agree.

- Reject the incompatible shared cell for `distinguish`, `review` and saved review before claiming agreement. Identify both declarations. Exercise the same test through manifests and include a conflict used only in admission.
- Exchange the people behind `?report` while keeping the same type, answer formula and clause label. Expose the cells on each side and require a deliberate choice when their identity has changed. Include negative occurrences and aliases. Treat sharing a name and comparing two independent reports as different hypotheses.
- Preserve compatible cells, deliberate aliases, additions to a roster, one-sided evidence and unrelated declarations. Keep the council and trust comparisons working.
- Extend [snapshot tests](../checks/test-snapshot.cjs). Specify which checks can be repeated from a saved interface and which require the original assembly. Keep the [v1 fixtures](../checks/fixtures/v1) replayable. A reviewer still decides whether two compatible fields refer to the same event.

### W02

The [verification report](types.md#keep-a-reviewed-list-of-obligations) (`e65504c`) checks one inventory across reference, diagram and SAT. The [dispatch example](types.md#can-the-trigger-occur) separates safety from reachability. An accepted inventory fixes selected requirements, rosters and typed property heads. It leaves the proof obligations' bodies and the evidence open for revision.

**Make verification coverage observable.** Check for an obligation when loading each [contract](../Law/Contract.lean), including contracts inherited via [composition](../Law/Compose.lean). Use the same rule on the [backend paths](../LawSearch/CLI.lean). Count roster, unit, category and interface requirements as well as properties.

- A zero-byte file, the [comment-only file](review.md#a-contract-can-succeed-with-no-obligations) and an empty inherited file beside a valid one should give an input error with the source identified. Keep valid interface-only, unit-only and property-only checks.
- Test `verify BOOK` and `verify BOOK FILE` separately. Report the obligations selected, property names and tuple coverage. Give a client a way to require an expected list so deleting one property from a nonempty contract is detectable.
- Exercise the difference between truth and reachability. An implication can hold when its trigger is impossible. Require a separate `across some record` property when reachability matters, and show what happens when the trigger becomes possible. Keep the ordinary implication semantics.
- Extend [backend tests](../checks/test-backends.py) across reference, diagram and SAT. Check exit 0 on success, 1 on invalid input and 2 on a counterexample. Include the dispatch manifest and a wrong binding that passes a library check and fails a client property.

### W03

[Failure reports](amendments.md#failure-reports) now come from [typed reasons](../Law/Failure.lean) (`d21d5aa`). Checks include equal messages with distinct causes, invalid and misleading labels, file loading, contradictory assumptions, limits in four phases, timeouts and missing or rejected solver evidence. [Saved commands](../LawCLI/Snapshot.lean) and [verification](../LawSearch/Verify.lean) use the same fields.

**Classify failures where they arise.** Replace the old `Main.snapshotStatus` diagnostic matching with a typed reason carried through loading, building, querying and replay. Include the stage and relevant subject, requested size and bound where known. Render prose at the edge.

- Test malformed input, contradictory assumptions, query expansion, scoped replay and comparison limits. Change the diagnostic wording and use misleading text in a clause name. Existing snapshot statuses and documented exit codes must be stable.
- Exercise a solver timeout, missing evidence of a result and rejected replay. No incomplete search may report verification success. Keep counterexamples distinct from process failures and pending evidence distinct from missing required input.

### W04

[Quantity tests](../Tests/Quantity.lean) (`10ecb80`) compare every attainable amount with equality checks in a full book. The same expressions work alongside a wide scope. Direct inputs and private registers are valid internal dependencies and remain unavailable as public results.

**Focus quantity queries.** Find the cells and private scope keys needed by the typed expression in [Book.value](../Law/Book.lean) before [linking](../Law/Link.lean). Keep assumptions, switch handling, unit checks and whole-book validation, including illegal cycles.

- In the [17-input book](review.md#unrelated-work-can-exhaust-the-budget), `value ... '1'` should return only 1. The small proposition should stay true and the genuinely wide scope should still report its limit.
- Compare attainable values and conditions against the full build on small books with counts, negative weights, restrictions, varied clauses and nested alternatives. Include an unrelated invalid declaration to catch accidental weakening of validation.

### W05

[Domain comparisons](amendments.md#comparing-admission-alone) use the checked declarations and admission-only model (`79abc9e`). The [independent checker tests](../checks/test-domains.cjs) include the disjoint 17-input scoped verdict, opposing decisions on identical domains, changed carriers, typed findings, damaged reports and admission itself over budget.

**Separate domain comparison from complete review.** Use [Review.domains](../Law/Review.lean) for a request that needs only admission, roster differences and records demonstrating the differences. Expose a separate domain request. Select admission dependencies before linking the result tables and obtain the roster from the checked interface. Document the choice in [the interchange guide](amendments.md) and implement it in [Output](../Law/Output.lean) and the [checker](../checks/snapshot.cjs) together.

- For the [opposing assumptions](review.md#unrelated-work-can-exhaust-the-budget), report empty overlap and both differences without expanding the 17 unrelated inputs to the verdict. Replay each admission decision. Omitted outcomes must be distinguishable from false outcomes and exclusions.
- Put the expensive calculation inside a scoped clause, where building the result can already fail. Use `possible` as a control on each side. Retain whole-book validation and test conflicting evidence in admission.
- Test partial overlap, equal domains, no common tuple and an admission calculation that itself exceeds the limit. Keep the full v1 meaning, including each side's own conditions and the outcomes promised for scope witnesses.

### W06

The [answer reader](../views/README.md#reading-a-complete-answer) (`ba67f19`) checks typed settings for complete answers. [Chromium checks](../views/check-answer.cjs) compare 87 settings with the independently evaluated circuit. The [case runner](../cases/README.md) checks the projected domain of both `ask` and `why` against the case's own expectations, including two new explicit restrictions. Compact tree consumers remain supported. The [follow-up controls](milestones.md#14--can-a-second-reader-check-the-result) (`17d71c9`) cover stale verification, conflicting success and failure fields, and direct support.

**Give consumers a domain-preserving result.** Use the existing `Answer` and `--full-json` fields for target, free parameters, options, projected domain and condition. Keep direct applications selectable and identify their pre-projection setting. Carry W02's coverage and W03's failure distinctions into structured verification. Use [the existing formats](books.md#asking-questions) to describe migration before changing defaults.

- Round-trip [Dispatch](review.md#a-compact-answer-can-lose-its-domain) and a quantified question with excluded settings. Check both the projected domain and answers within it. Verify that a hidden finding is never required to interpret a projected result.
- Make the complete result the default in any new client interface. Keep compact output available explicitly, test existing v1 readers against historical files and provide before/after fixtures for any new version. Test the same example in the browser.

### W07

The [structural estimator](scale.md#before-grounding) (`6f1c82c`) runs ahead of grounding. The [growth experiment](../experiments/scale/Estimate.lean) distinguishes rows, terms, replay copies and search visits. The [emission checks](scale.md#from-a-schedule-to-an-answer) count recursive passes and copied instructions before expansion (`6428541`). The [export limit](scale.md#exporting-a-result) (`688546b`) covers each complete CLI JSON payload. An independent catalogue example caught a second path to the input product during loading. Reading selectors now look up individual validated cells. Missing book arguments also retain the verification protocol.

**Bound intermediate work.** Instrument the [costs by stage](scale.md#where-the-work-occurs). Estimate products of domains and witness lists before allocation. Track aggregate expansion, recursive writes, replay copies, search states, diagram nodes and serialized size separately. Start with measured growth for one scope and two.

- Include a large settled book, a small focused query beside a wide one, nested alternatives and a branching inquiry. Record sizes and the first limit reached. Test just below and above each new bound with small configurable budgets.
- Refuse excessive work with stage and size information. Compare accepted small results to enumeration and replay witnesses on the original program. Keep the reference bound while evaluating symbolic alternatives.

### W08

The [plain Node checks](../checks/interchange.sh) now run as a separate step on every push and pull request (`3270568`). The [first hosted baseline](https://github.com/elazarg/law/actions/runs/50624119624) passed at `83c7971`. The [stability jobs](../checks/README.md) use the local runner. In a fresh source export, removing the 11-check tie file made strict replay fail while every executed test remained green. The negative test was local. The external client stays separate.

**Automate regression checks.** Start a CI job with the pinned toolchain and `bash checks/stability.sh` on a fresh checkout. Separate browser, legacy, SQLite, research and optional external client runs so their requirements and results are visible. Use the [baseline matrix](roadmap.md#0--reproduce-the-baseline).

- Demonstrate a clean run and a failing run for a removed case or damaged snapshot. Show the exact job and fixture responsible. Preserve runner negative tests and published v1 fixtures.
- Record tool versions and suite counts. Distinguish skipped optional work from a pass. Keep local work, unpublished client data and private machine paths out of artifacts. No publication step is needed.

### W09

The [emitter and proofs](kernel.md#what-a-successful-schedule-certifies) (`bfba7e3`) cover ordinary component sequences. Private copies, admission and report matching have separate conditional lemmas. The full mixed-schedule proof remains open. The [negative tests](../Tests/Schedule.lean) include damaged dependencies and missing roots. The component and legacy comparisons passed.

**Prove what the scheduler must supply.** Define a validator for the emitted component sequence relative to the required grounded rules and selected outputs. Start with ordinary components. Derive the inputs needed by [Stratum.checked_correct](kernel.md#what-lean-establishes) at each step and compose the results. State explicitly which checks still rely on the grounder.

- Verify coverage, uniqueness and dependency order. Reject a missing prerequisite, a duplicated producer, a strict edge inside a component and an invalid reordering. Allow independent components to commute. Exercise focused and editable builds with [component tests](../checks/components.cjs).
- Add separate tests and proof obligations for private replay registers, scope isolation and admission. Inspect theorem assumptions. Track grounding, query selection, observation-task construction and concrete diagrams as separate remaining links.

### W10

In `c0fe31c` the [receipt log](../cases/il-contracts/REVIEW.md) admits four of eight settings for three disputed times. The [House roll](../cases/us-contingent-election/REVIEW.md) admits six of eight for two selections and one absence. Both client checks detect a misplaced row. The receipt example also exposed a binder that read as withdrawal time when it meant acceptance. Both languages now distinguish giving and receipt. The House case has no published projection.

**Audit completeness claims.** Start with [withdrawal notices](../cases/il-contracts/REVIEW.md) and the [House roll](../cases/us-contingent-election/REVIEW.md). Use the notice at the time of receipt in [the withdrawal cases](../cases/il-contracts/contracts.cases) and the deciding New York ballot in [the election cases](../cases/us-contingent-election/house.cases). Record the source, responsible party, key, period and reason omissions count as negative. Follow [the author procedure](formalization.md#challenge-a-completeness-claim).

- Test an absent row, a positive row and a genuinely unknown row. Reopen interacting omissions together. Record changes to admission, conclusions, direct grounds and permitted actions where applicable.
- Put each consequential pair in the case suite. Show a plausible wrong mapping that fails the client check. Retain a negative control where silence really is conclusive. Review both published languages before repeating across books.

### W11

The [native entry point](../Tests.lean) now calls behavior modules under [Tests](../Tests). The first split (`69de31a`) retained all 35 calls in order and the same 34 output lines. The [command matrix](../checks/test-cli.py) (`4dddd56`) grew from 39 to 83 invocations including malformed input, verification counterexamples and both output styles. [The entry point](../Main.lean) selects the protocol and backend. The [option parser](../LawCLI/Args.lean), [loader](../LawCLI/Load.lean), [commands](../LawCLI/Commands.lean), [focused queries](../LawCLI/Query.lean), [rendering](../LawCLI/Render.lean), [documents](../LawCLI/Documents.lean) and [snapshots](../LawCLI/Snapshot.lean) have separate responsibilities.

**Make responsibilities easier to change.** Isolate argument parsing, assembly loading, command execution and presentation in [Main](../Main.lean). Group [tests](../Tests.lean) by the same public behaviors. Keep a single normal test entry point.

- Capture the command and exit-code matrix before moving code. Compare ordinary output, structured output and snapshot replay after each move.
- Keep the browser interpreter independent. Share fixtures and compare evaluated answers, grounds and edited records. Avoid making the new implementation its own only oracle.

### W12

Each [verification in the case suite](../cases/README.md#what-a-verification-must-check) now has an inventory selected independently of the answer (`50b410c`). Keep all 18 results. Require rejection for every request affected by deleting any one of the 16 properties. Also exercise two credits to one debt that conserve the sum. A weaker body can pass the inventory and fail this behavioral test. The proposal tool checks all users of an inventory, including executable gaps (`3e18db9`).

### W13

The [comparison tests](../checks/test-correspondence.cjs) exercise `--json` as a name after both alignment choices for all three comparisons (`296c26c`). Require agreement between text, JSON and the available snapshot operations. A final format switch still works after a complete pair.

### W16

The first grounding limits were based on the in-tree books. Two older outside clients exceeded them before the evaluator could answer. The [revised defaults](scale.md#why-count-applications-separately) (`5e7a147`) allow 131,072 applications and 262,144 witness bindings. The limits on input cardinality, expression size and Boolean enumeration remain fixed.

The [public check](../checks/test-backends.py) fits the revised bounds exactly, checks a particular pair of witnesses and rejects the next application and the next binding independently. The [outside trial](milestones.md#18--how-large-can-a-settled-question-be) reports results on the original fixtures and on migrated copies separately.

## Pilots

A common question ties these experiments together. Group admitted records by what a person can observe. A verdict is recoverable if it is constant in each group. A safe choice exists if the acceptable actions in each group have a common member. Three records can defeat that test even when every pair admits a common action. A follow-up question splits a group. A change of law can alter the groups, the answers or the available actions independently.

| Direction | Status or prerequisite | Smallest useful demonstration |
| --- | --- | --- |
| Amendment impact across clients | Done in W14 | [One amendment report](#one-amendment-report) using existing commands and three controls on the trust. |
| Different descriptions of one case | Done in W15 | [A correspondence between records](#same-case-different-evidence) compares a supplied assessment with dates. Check unmatched cases on both sides and keep one disagreeing pair. |
| Explanation and editing | W06, W10 | In the [reader](../views/README.md), link an application to the source and its bindings. Distinguish direct support, a sufficient set of premises and a change that reverses the answer. Include [recursive support](review.md#a-direct-ground-can-depend-on-the-answer) and an edited sentence in both languages. |
| Larger queries | W07 | Keep shared decision diagrams for one wide condition. Reproduce all smaller answers and domains, compare [symbolic search](scale.md) with enumeration and check an exported witness separately. Measure memory and output size. |
| Information and power | W06 | Use [observations](../experiments/observations/README.md), [preservation](../experiments/preservation/README.md) and [access](../experiments/access/README.md) to separate what a sender can publish, a recipient can infer and an actor can secure. Retain a pair for lost knowledge and a three-record obstruction for lost choice. |
| Changes to the model | W10 | Use [population](../experiments/populations/README.md), [recoding](../experiments/invariance/README.md) and [judgment](../experiments/judgments/README.md) tests on one reviewed source. Show which inference survives a new participant, a changed scale or a different rule for combining judgments. |
| Time and knowledge | [GDL pilot](gdl.md) tested on two procedures | A receipt changes guaranteed compliance and [what the state must retain](gdl.md#when-can-the-current-record-stand-in-for-a-history). Hearing notices distinguish the end of proceedings from the outcome. Next test handover to a new officeholder. |
| Grounding with sparse evidence | [Candidate experiment](gdl.md#grounding-with-sparse-evidence) | Identify impossible witness bodies early. Preserve evidence checks, editable inputs, coverage and the complete list of named grounds. Use the closed and open handover cases as controls. |
| Uncertainty and weights | Separate [confidence experiment](../experiments/confidence/README.md) | Test which answer survives every allowed weighting. State the added assumptions and compare with the unweighted, single-record model. |

Promote a pilot when an actual client needs the distinction and a small independent test can expose a wrong result. Keep the reference evaluator usable on its own. For a proposed correspondence with a wider theory, state the interpretation and its hypotheses as in [the realization work](realization.md).

### One amendment report

The [report](../examples/decision/REPORT.md) and [replay instructions](../examples/decision/impact/README.md) meet the following acceptance cases.

Start with a list of clients, revisions, questions and obligations that a reviewer has accepted. Keep the original assemblies and the accepted correspondence for each comparison. Name the report the official can use. A list of true decisions in each record does not say what the official can observe.

| Test | Evidence the reader must recover |
| --- | --- |
| [Accept a tie in the council](../examples/decision/README.md#change-one-line-of-the-council-manifest) | The school motion changes verdict. The bridge passes on a different ground. |
| [Apply the same change at the trust](../examples/decision/README.md#check-the-same-amendment-at-the-trust) | A split vote authorizes both plans. One record suffices to show that even perfect information cannot help. |
| [Exclude split votes](../examples/decision/README.md#can-a-contract-pass-because-records-disappeared) | The same obligation passes because the six blocked records disappear. All entries and grounds on the remaining 21 agree. |
| [Change the notice alone](../examples/decision/README.md#can-a-longer-list-leave-the-registrar-less-informed) | All 27 records and their permitted entries remain. Two records give the same notice but require different entries. |
| [Allow referral](../examples/decision/README.md#can-the-registrar-choose-safely-without-knowing-every-option) | The same notice now suffices to choose a safe response. It still hides a difference between the available responses. |

The last three rows are separate controls. For each claim, keep a replayable record or group of records. `snapshot review` and `snapshot domains` support independent replay. For `verify`, `plan` and `preserve`, keep the original requests and repeat them on the retained assemblies. Record which conclusions require rerunning Law.

Reject a report missing a required client, using a witness from another revision, or presenting a change in the admitted records as a repair. Stop when an independent reviewer can reproduce the distinctions. Use a new example to justify a wider format or a new operator.

### Same case, different evidence

Use the [nullity books](../cases/uk-nullity/REVIEW.md) and their existing choice about the anniversary. The [worked example](../examples/calendar/records/README.md) uses an explicit relation between the two records in Law. Keep the decision being tested out of that relation. Show a record on each side without a partner, two dates represented by the same assessment, a changed decision at the boundary and restored agreement on the original pairs. Give an empty relation its own test. Preserve an unanswered date as such.

Stop at a reproducible example with an independent check of the pairings. The test concerns the supplied records and readings. No general correspondence syntax or change to `review` is proposed.
